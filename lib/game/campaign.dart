part of 'simulation.dart';

const double _firstDaySeconds = 150;

const _branches = <String, String>{
  'Furia': 'Guerrero · +3 al daño directo',
  'Égida': 'Guerrero · reduce daño y mejora el bloqueo',
  'Centella': 'Hechicero · potencia el rayo',
  'Esencia': 'Hechicero · +2 de energía por segundo',
  'Bastión': 'Ingeniero · refuerza el daño de las torres',
  'Artesano': 'Ingeniero · reduce los costes',
  'Aurora': 'Divinidad · potencia el bálsamo',
  'Halo': 'Divinidad · protege el altar',
  'Drenaje': 'Corrupción · absorbe vida al golpear',
  'Abismo': 'Corrupción · el golpe maldito atraviesa a un enemigo',
  'Manada': 'Domador · aumenta el daño de los compañeros',
  'Galope': 'Domador · mejora la velocidad de movimiento',
};

const masteries = <String, (String, String, String)>{
  'Guerrero': ('Furia', 'Égida', 'Los golpes cargados ganan un 18 % de daño.'),
  'Hechicero': (
    'Centella',
    'Esencia',
    'Cada hechizo normal devuelve 4 de energía.',
  ),
  'Ingeniero': (
    'Bastión',
    'Artesano',
    'Los productores sufren un 25 % menos de desgaste.',
  ),
  'Divinidad': (
    'Aurora',
    'Halo',
    'El altar resiste un 12 % más mientras estés cerca.',
  ),
  'Corrupción': (
    'Drenaje',
    'Abismo',
    'Las bajas personales cargan 3 puntos extra de definitiva.',
  ),
  'Domador': (
    'Manada',
    'Galope',
    'Los compañeros vivos recuperan un 12 % al amanecer.',
  ),
};

extension Campaign on Simulation {
  bool mastered(String branch) {
    final p = masteries[branch];
    return p != null && _skills.contains(p.$1) && _skills.contains(p.$2);
  }

  void _recordCast(int slot) {
    _increment('casts');
    if (slot != 3 && mastered('Hechicero'))
      energy = math.min(maxEnergy, energy + 4);
  }

  Map<String, String> get skillsMetadata => _branches;
  bool get choosingSkill => _prompt == 'skill';
  bool get choosingDawn => _prompt == 'dawn';
  int skillRank(String name) => _power(name);
  List<String> get _skills => (extra['learned'] as List).cast<String>();
  int _power(String name) => _skills.where((n) => n == name).length;
  void gain(String resource, int amount) {
    if (amount <= 0) return;
    resources[resource] = (resources[resource] ?? 0) + amount;
    extra['loot'] = (extra['loot'] ?? 0) + amount;
  }

  bool _pay(Map<String, int> price) {
    if (!price.entries.every((e) => (resources[e.key] ?? 0) >= e.value)) {
      message = 'Faltan materiales para esta acción.';
      return false;
    }
    for (final e in price.entries) {
      resources[e.key] = resources[e.key]! - e.value;
    }
    return true;
  }

  void changeAffinity(int delta) {
    if (affinity.abs() < 100) affinity = (affinity + delta).clamp(-100, 100);
  }

  void gainXp(int value) {
    if (value <= 0 || over) return;
    xp += value;
    while (xp >= xpNext) {
      xp -= xpNext;
      level++;
      _pendingLevels++;
    }
    _offer();
  }

  void _offer() {
    if (_pendingLevels <= 0 || choices.isNotEmpty || over || respawn > 0)
      return;
    final pool = _branches.keys.where((s) {
      if ((s == 'Drenaje' || s == 'Abismo') && affinity > 0) return false;
      if ((s == 'Aurora' || s == 'Halo') && affinity < 0) return false;
      return true;
    }).toList();
    _pendingLevels--;
    _prompt = 'skill';
    choiceTitle = 'Elige una habilidad';
    choices = List.generate(3, (_) {
      final s = pool.removeAt(_roll(pool.length));
      return '$s · ${_branches[s]}';
    });
  }

  int get _dawnSupplies => 8 + math.min(22, day ~/ 3);
  int get _dawnIron => 3 + math.min(10, day ~/ 5);

  void choose(int index) {
    if (over || index < 0 || index >= choices.length) return;
    final label = choices[index];
    choices = [];
    switch (_prompt) {
      case 'memorial' || 'ford':
        _fieldDecision(_prompt, index);
      case 'wildfire' || 'archive' || 'raid' || 'pilgrim':
        _resolveRegion(_prompt, index);
      case 'skill':
        final name = label.split(' · ').first;
        final branch = _branches[name]!.split(' · ').first;
        final before = mastered(branch);
        _skills.add(name);
        // A challenge can also grant a level. Keep its button after choosing.
        if (noticeAction == null)
          message = !before && mastered(branch)
              ? 'Maestría · $branch · ${masteries[branch]!.$3}'
              : '$name · rango ${_power(name)}';
      case 'death':
        if (index == 0 && sacrificeSkill()) {
          extra.remove('heroFall');
          _invulnerable = 2;
          hp = maxHp * .4;
          message = 'Una habilidad por tu vida.';
        } else {
          _die();
          if (inDungeon) {
            _leave();
            _placeAtBase();
          }
        }
      case 'dawn':
        final amount = _dawnSupplies;
        if (label.startsWith('Provisiones')) {
          gain('wood', amount);
          gain('stone', amount);
        } else if (label.startsWith('Hierro')) {
          gain('iron', _dawnIron);
          gain('gold', amount);
        } else if (label.startsWith('Cristales')) {
          gain('crystal', 2);
          gain('herb', 3);
        } else if (label.startsWith('Llama')) {
          altarHp = math.min(altarMax, altarHp + altarMax * .15);
          gain('divine', 1);
        } else {
          gain('gold', amount * 2);
          gain('void', 1);
        }
        if (noticeAction != NoticeAction.settlement)
          message = 'Comienza el día $day.';
    }
    choiceTitle = '';
    _prompt = '';
    _offer();
  }

  bool sacrificeSkill() {
    if (_skills.isEmpty) return false;
    _skills.removeLast();
    return true;
  }

  void skipDay() {
    if (_locked || night || inDungeon) return;
    _sunset();
  }

  // Campaign days, not hero levels. Leveling up cannot move the sunset.
  double get dayLength => switch (day) {
    <= 5 => _workdaySeconds,
    <= 25 => 180.0 + ((day - 1) ~/ 5) * 60,
    < 125 => 420.0 + ((math.min(day, 105) - 25) ~/ 15) * 30,
    _ => 600,
  };

  // Before the longer preparation phase, these seconds also set the clock.
  double get _workdaySeconds =>
      day == 1 ? _firstDaySeconds : math.min(600.0, _firstDaySeconds + 6 * day);

  // Preview the ordinary invasion without rolling tonight's special event.
  int invasionSize({bool bloodMoon = false}) {
    final invasion = 10 + day * 3 + (day > 1 ? 4 : 0);
    return math.max(
      6,
      (invasion * _danger * flamePressure * (bloodMoon ? 1.38 : 1)).round(),
    );
  }

  void _sunset() {
    night = true;
    _nightKills = 0;
    _emergencyUsed = false;
    nightEvent = day % 50 == 0
        ? 'Eclipse'
        : day % 6 == 0
        ? forecast
        : (difficulty == 'Caos' || day % 4 == 0)
        ? const ['Luna de sangre', 'Niebla', 'Frenesí', 'Fractura'][_roll(4)]
        : '';
    phaseLeft = day <= 5 ? 50.0 + day * 3 : dayLength / 3;
    if (nightEvent == 'Eclipse') phaseLeft *= 1.6;
    _remaining = _totalWave = invasionSize(
      bloodMoon: nightEvent == 'Luna de sangre',
    );
    _spawnIn = .6;
    _spawnDuration = phaseLeft * .82;
    _bossPending = day % 5 == 0;
    _portals();
    final warning = nightEvent.isEmpty
        ? 'La noche cae.'
        : 'Noche especial · $nightEvent';
    message = day == 1
        ? '$warning Pulsa Atacar para defender el altar.'
        : nightEvent.isEmpty
        ? '$warning ¡Defiende el altar!'
        : warning;
  }

  void _portals() {
    portals = [];
    final count = math.min(
      5,
      2 + day ~/ 14 + (nightEvent == 'Fractura' ? 1 : 0),
    );
    final angle = _roll(360) * math.pi / 180;
    for (int i = 0; i < count; i++) {
      final theta = angle + i * 2 * math.pi / count;
      portals.add((
        (math.cos(theta) * 11).round(),
        (math.sin(theta) * 11).round(),
      ));
    }
  }

  void _advanceClock(double dt) {
    phaseLeft = math.max(0, phaseLeft - dt);
    if (!night) {
      if (phaseLeft <= 0) {
        _sunset();
      } else {
        _dayPatrol(dt);
      }
      return;
    }
    if (_bossPending && _remaining <= _totalWave ~/ 3) {
      summonBoss();
      _bossPending = false;
    }
    if (_remaining == 0) return;
    _spawnIn -= dt;
    if (_spawnIn > 0) return;
    // Limit the number issued in one frame. More attackers can still arrive
    // as the night progresses. A new path is chosen at each wave boundary.
    final period = math.max(1, _totalWave ~/ 3);
    final squad = day == 1 ? 1 : 2 + day ~/ 12 + (_remaining <= period ? 1 : 0);
    final burst = math.min(math.min(12, squad), _remaining);
    for (int i = 0; i < burst; i++) {
      if (_remaining != _totalWave && _remaining % period == 0) {
        _portals();
        if (nightEvent == 'Marea ósea') {
          for (final p in portals) {
            _spawn('skeleton', p.$1.toDouble(), p.$2.toDouble(), rank: day);
          }
        }
      }
      final wave = (_totalWave - _remaining) ~/ period;
      final p = portals[_roll(portals.length)];
      final available = [
        'skeleton',
        'skeleton',
        'runner',
        if (day >= 2) 'archer',
        if (day >= 3) 'harpy',
        if (day >= 4) 'golem',
        if (day >= 5) 'healer',
        if (day >= 6) 'ram',
        if (day >= 7) 'warlock',
        if (day >= 8) 'bomber',
        if (day >= 9) 'sapper',
        if (day >= 11) 'summoner',
        if (nightEvent == 'Asedio') ...['ram', 'sapper', 'ram', 'sapper'],
        if (nightEvent == 'Cacería') ...['harpy', 'harpy', 'archer'],
      ];
      if (day >= 4) {
        if (structures.where((s) => s.trap).length >= 3)
          available.add('sapper');
        if (structures.where((s) => s.type == 'wall').length >= 4)
          available.add('ram');
        if (structures.where((s) => s.type == 'poison').length >= 3)
          available.add('harpy');
      }
      _spawn(
        available[_roll(available.length)],
        p.$1 + .1 * _roll(5),
        p.$2 + .1 * _roll(5),
        rank: day,
        wave: wave,
      );
      _remaining--;
    }
    _spawnIn += _spawnDuration * burst / _totalWave;
  }

  void _dawn() {
    night = false;
    _flameDawn();
    day++;
    // Negative codes are lasting changes. Expired harvests need no storage.
    _used.removeWhere((_, expiry) => expiry > 0 && expiry <= day);
    if (nightsSurvived == 1 || nightsSurvived % 25 == 0) {
      recordMilestone(
        nightsSurvived == 1
            ? 'Sobreviviste a tu primera noche.'
            : 'Resististe $nightsSurvived noches.',
      );
    }
    _villageDawn();
    if (day == 2) _planDawnTrip();
    if (mastered('Domador')) {
      for (final p in pets) {
        p.hp = math.min(p.maxHp, p.hp + p.maxHp * .12);
      }
    }
    nightEvent = '';
    portals = [];
    phaseLeft = dayLength;
    if (respawn <= 0) hp = math.min(maxHp, hp + maxHp * .25);
    final restored = difficulty == 'Aprendiz' ? .10 : .06;
    altarHp = math.min(altarMax, altarHp + altarMax * restored);
    gain('gold', 2 + _nightKills ~/ 6);
    gain('stone', _nightKills ~/ 8);
    _prompt = 'dawn';
    choiceTitle = switch (day) {
      3 => 'Alba · Torres de nivel 2, fusiones y prisma',
      6 => 'Alba · Torres de nivel 3 y producción +15 %',
      11 => 'Alba · Torres de nivel 4 y desgaste −40 %',
      21 => 'Alba · Torres de nivel 5',
      31 => 'Alba · Forja mítica',
      _ => 'Recompensa del alba',
    };
    final options = [
      'Provisiones · $_dawnSupplies madera y $_dawnSupplies piedra',
      'Hierro · $_dawnIron hierro y $_dawnSupplies oro',
      'Cristales · 2 cristales y 3 hierbas',
      'Llama · +15 % al altar y 1 esencia',
      'Oro · ${_dawnSupplies * 2} oro y 1 fragmento',
    ];
    choices = List.generate(3, (_) => options.removeAt(_roll(options.length)));
  }

  Unit _spawn(
    String type,
    double px,
    double py, {
    required int rank,
    int wave = 0,
    bool boss = false,
  }) {
    final mult = switch (type) {
      'golem' => 2.15,
      'ram' => 1.65,
      'runner' => .66,
      'harpy' => .72,
      'summoner' => 1.24,
      'bomber' => .72,
      'healer' => .8,
      'minotaur' => 6.0,
      'hydra' => 7.5,
      'medusa' => 9.0,
      'hades' => 11.0,
      'poseidon' => 11.5,
      'zeus' => 13.0,
      'titan' => 14.0,
      'abyss' => 17.0,
      _ => 1.0,
    };
    final health =
        (31 + rank * 3.5) * mult * (1 + wave * .1) * (.6 + _danger * .4);
    final u = Unit(type, px, py, health, boss: boss, rank: rank);
    if (boss) _siegeBoss = u;
    units.add(u);
    final seen = extra['bestiary'] as List;
    if (!seen.contains(type)) seen.add(type);
    return u;
  }

  void summonVoid() {
    if (over || inDungeon || bossAlive) return;
    final u = _spawn('abyss', 9, 0, rank: day, boss: true);
    _announceBoss(u, 'Se manifiesta el ${u.title}');
  }

  void summonBoss() {
    if (over || bossAlive) return;
    final type = siegeBossFor(day);
    final Cell p = inDungeon
        ? (0, -3)
        : portals.isEmpty
        ? (9, 0)
        : portals.first;
    final u = _spawn(
      type,
      p.$1.toDouble(),
      p.$2.toDouble(),
      rank: day,
      boss: true,
    );
    _announceBoss(u, 'Se acerca ${u.title}');
  }
}
