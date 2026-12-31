part of 'simulation.dart';

const _labels = {
  'divine': 'Esencia divina',
  'void': 'Fragmento del Vacío',
  'gold': 'Oro',
  'wood': 'Madera',
  'stone': 'Piedra',
  'herb': 'Hierbas',
  'crystal': 'Cristales',
  'iron': 'Hierro',
};
const _yields = {'wood': 8, 'stone': 6, 'herb': 2, 'crystal': 1, 'iron': 3};
// Salvage never rolls mining bonuses or XP. A cleared site stays empty
// in the same regional ledger as a resolved roadside memorial.
const salvageStone = {'ruin': 2, 'stela': 2, 'portico': 3};
const _remains = <Cell, String>{
  (-5, 0): 'ruin',
  (4, 4): 'ruin',
  (2, -6): 'stela',
};
const _renew = {
  'wood': 3,
  'stone': 5,
  'herb': 2,
  'crystal': 9,
  'iron': 7,
  'chest': 6,
  'shrine': 4,
  'dungeon': 2,
  'rift': 2,
};

enum OutingStep { walk, wood, done }

enum PrepStep { stone, defense, herbs, nectar, done }

/// A suggestion for the first morning. Its destination is fixed at dawn, so
/// visiting it never makes the guide silently swap in a second expedition.
enum DawnTrip { shrine, village }

/// Progress belongs to the campaign even when a hint is hidden. A sawmill,
/// purchase or gift can add wood but only chopping a tree counts here.
extension FirstOuting on Simulation {
  OutingStep get outingStep {
    if (_count('gather:wood') > 0) return OutingStep.done;
    return extra['outingWalked'] == true ? OutingStep.wood : OutingStep.walk;
  }

  // Pre-guide saves keep their HUD clear until the player opts in.
  bool get outingHidden => extra['outingHidden'] != false;
  static const _hiddenNotice = 'Pistas ocultas · Menú → Diario → Guía';
  void setOutingHidden(bool hidden, {bool announce = false}) {
    extra['outingHidden'] = hidden;
    if (hidden && announce && message.isEmpty) message = _hiddenNotice;
    if (!hidden && message == _hiddenNotice) dismissNotice();
  }

  int get outingWood => _count('outingWood');
  bool get _canShowGuide =>
      !outingHidden &&
      !_locked &&
      !showingBoss &&
      !gathering &&
      message.isEmpty &&
      !threatened;
  bool get showOuting => outingStep != OutingStep.done && _canShowGuide;
  bool get showPreparation =>
      outingStep == OutingStep.done &&
      prepStep != PrepStep.done &&
      _canShowGuide;

  void _planDawnTrip() {
    // Pathfinding runs once at dawn and once when the player chooses to go.
    // The settlement may have changed in between, or the hero may have moved.
    for (final trip in DawnTrip.values) {
      if (!_visited(trip) && canVisit(trip.name)) {
        extra['dawnTrip'] = trip.name;
        return;
      }
    }
  }

  bool _visited(DawnTrip trip) => switch (trip) {
    DawnTrip.shrine => canRide,
    DawnTrip.village => _count('village') > 0,
  };

  DawnTrip? get dawnTrip => switch (extra['dawnTrip']) {
    'shrine' => DawnTrip.shrine,
    'village' => DawnTrip.village,
    _ => null,
  };

  bool get tripComplete => dawnTrip != null && _visited(dawnTrip!);

  bool get canStartTrip =>
      dawnTrip != null &&
      !tripComplete &&
      !_locked &&
      !threatened &&
      !showingBoss &&
      !gathering &&
      !moving;

  bool startTrip() {
    if (!canStartTrip) return false;
    if (visit(dawnTrip!.name)) return true;
    message = 'Sin ruta libre. Explora el mapa o abre un paso.';
    return false;
  }

  bool get prepStone => _count('gather:stone') > 0;
  bool get prepDefense => extra['prepDefense'] == true;
  bool get prepNectar => extra['prepNectar'] == true;

  PrepStep get prepStep {
    if (!prepStone) return PrepStep.stone;
    if (!prepDefense) return PrepStep.defense;
    if (prepNectar) return PrepStep.done;
    return canMake(brews[nectarSlot]) ? PrepStep.nectar : PrepStep.herbs;
  }

  String get prepPlan {
    for (final type in const [
      'archer',
      'wall',
      'spikes',
      'bomb',
      'gas',
      'frost',
    ]) {
      if (cost(type).entries.every((e) => stock(e.key) >= e.value)) return type;
    }
    return 'wall';
  }

  Map<String, int> get prepNeeds {
    final price = switch (prepStep) {
      PrepStep.defense => cost(prepPlan),
      PrepStep.herbs || PrepStep.nectar => brews[nectarSlot].price,
      _ => const <String, int>{},
    };
    return {
      for (final e in price.entries)
        if (stock(e.key) < e.value) e.key: e.value - stock(e.key),
    };
  }
}

extension Exploration on Simulation {
  String terrain(int tx, int ty) {
    if (inDungeon) {
      if (tx.abs() > 5 || ty.abs() > 5) return 'rock';
      if (tx.abs() == 2 && ty.abs() == 2 && hashCell(tx, ty, _layout) % 2 == 0)
        return 'rock';
      return 'dungeon';
    }
    final land = _world.tile(tx, ty).land;
    return land == 'water' && _bridge(tx, ty) ? 'road' : land;
  }

  String feature(int tx, int ty) {
    final c = (tx, ty);
    if (inDungeon) {
      if (c == (0, 4)) return 'exit';
      if (ty == -4 && tx.abs() == 3 && _room < 3) return 'rift';
      if (_cleared && !_looted.contains(c) && c == (0, -3)) return 'chest';
      return '';
    }
    final edit = _used[c] ?? 0;
    if (edit > day || _buildings.containsKey(c)) return '';
    if (edit == _archiveLit) return 'beacon';
    final tile = _world.tile(tx, ty);
    if (tile.feature == 'wood' && day >= 6) return _treeStage(c, tile.land);
    if (tile.feature.isNotEmpty) return tile.feature;
    if (legendAt(tx, ty) != null) return 'legend';
    final wayside = _roadside(tx, ty, tile.land);
    if (wayside.isNotEmpty) return wayside;
    if (tx.abs() <= 14 && ty.abs() <= 14) return _remains[c] ?? '';
    if (_worldRevision >= 5 && tile.land == 'marble') {
      final roll = hashCell(tx, ty, seed + 1709);
      if (roll % 67 == 0) return roll.isEven ? 'ruin' : 'portico';
    }
    return '';
  }

  bool revealed(int tx, int ty) => inDungeon || _known.contains((tx, ty));
  void _reveal() {
    if (inDungeon) return;
    final cx = x.round(), cy = y.round();
    if (_lastSeen == (cx, cy)) return;
    _lastSeen = (cx, cy);
    final before = _known.length;
    final radius = 11 + scoutBonus;
    for (var i = -radius; i <= radius; i++) {
      for (var j = -radius; j <= radius; j++) {
        if (i * i + j * j <= radius * radius) _known.add((cx + i, cy + j));
      }
    }
    // Ignore the initial reveal and a restored view of the same tile.
    if (before > 0 && _known.length > before && outingStep == OutingStep.walk) {
      extra['outingWalked'] = true;
    }
    if (_path.isNotEmpty) {
      final lookAhead = _path[math.min(11, _path.length - 1)];
      _world.prefetch(cx, cy, lookAhead.$1 - x, lookAhead.$2 - y);
    } else if (_dx != 0 || _dy != 0) {
      _world.prefetch(cx, cy, _dx, _dy);
    }
  }

  void _halt() {
    extra.remove('following');
    _harvest = 0;
    _dx = 0;
    _dy = 0;
    targetX = null;
    targetY = null;
    _path = [];
  }

  bool _blocked(Cell c) {
    final land = terrain(c.$1, c.$2);
    if (land == 'water' || land == 'rock') return true;
    final b = _buildings[c];
    return b != null && !b.trap && b.type != 'gate';
  }

  /// A menu shortcut is an ordinary cancellable journey, never a reveal or
  /// teleport. Avoid hidden terrain, walls and already consumed shrines.
  List<Cell> _routeToLandmark(String kind) {
    if (_locked || inDungeon || showingBoss) return [];
    if (kind != 'shrine' && kind != 'village') return [];
    return nearestPath(
      (x.round(), y.round()),
      (c) =>
          _known.contains(c) &&
          !_blocked(c) &&
          dist2(x, y, c.$1, c.$2) <= 80 * 80,
      (c) => _known.contains(c) && feature(c.$1, c.$2) == kind,
    );
  }

  bool canVisit(String kind) => _routeToLandmark(kind).isNotEmpty;

  bool visit(String kind) {
    final route = _routeToLandmark(kind);
    if (route.isEmpty) return false;
    _halt();
    _path = route;
    targetX = route.last.$1.toDouble();
    targetY = route.last.$2.toDouble();
    return true;
  }

  void move(double dx, double dy) {
    if (dx == 0 && dy == 0) {
      _dx = 0;
      _dy = 0;
      return;
    }
    if (_locked || !dx.isFinite || !dy.isFinite) return;
    _halt();
    final d = math.max(1.0, math.sqrt(dx * dx + dy * dy));
    _dx = dx / d;
    _dy = dy / d;
    _face(_dx, _dy);
  }

  void target(double tx, double ty) {
    if (_locked || !tx.isFinite || !ty.isFinite) return;
    final goal = (tx.round(), ty.round());
    if (dist2(x, y, tx, ty) > 80 * 80 || _blocked(goal)) {
      message = 'No se puede llegar a ese punto.';
      return;
    }
    _halt();
    final from = (x.round(), y.round());
    _path = findPath(from, goal, _blocked);
    if (from != goal && _path.isEmpty) {
      message = 'Camino bloqueado.';
      return;
    }
    targetX = goal.$1.toDouble();
    targetY = goal.$2.toDouble();
    if (_path.isEmpty) _path.add(goal);
  }

  void _walk(double dt) {
    if (!moving) return;
    if (gathering) {
      _harvest -= dt;
      if (_harvest <= 0) {
        final c = (x.round(), y.round());
        _halt();
        _interact(c);
      }
      return;
    }
    final onRoad =
        !inDungeon &&
        (x.abs() > 14 || y.abs() > 14) &&
        terrain(x.round(), y.round()) == 'road';
    final speed =
        (mounted ? 5.5 : 3.25) *
        (onRoad ? 1.18 : 1) *
        (1 + _mod('haste') * .006 + math.min(.65, _power('Galope') * .10));
    final step = dt * speed;
    if (_path.isNotEmpty) {
      final c = _path.first;
      if (_blocked(c)) {
        _halt();
        message = 'Camino bloqueado.';
        return;
      }
      final d = distance(x, y, c.$1, c.$2);
      _face(c.$1 - x, c.$2 - y);
      if (d <= step) {
        x = c.$1.toDouble();
        y = c.$2.toDouble();
        _path.removeAt(0);
        _reveal();
        if (_path.isEmpty) {
          final lead = legends[extra['following']];
          if (lead != null && !inDungeon) {
            _halt();
            _legendNotice(lead);
            return;
          }
          final node = feature(c.$1, c.$2);
          final salvage = salvageStone[node];
          if (!inDungeon && (_yields.containsKey(node) || salvage != null)) {
            // Keep the destination until the action resolves. A new movement
            // cancels the action without consuming the deposit.
            final base = switch (node) {
              'herb' => .40,
              'wood' => .78,
              'stone' => .90,
              'ruin' || 'stela' || 'portico' => 1.25,
              _ => 1.08,
            };
            _harvest = math.max(.12, base / (1 + _mod('tools') * .35));
            shots.add(Shot.fromHero('hit', x, y, x, y, _harvest));
            message = salvage != null
                ? 'Despejando ruinas · Piedra +$salvage'
                : isQuarry(c.$1, c.$2)
                ? 'Extrayendo el Ojo de Mármol'
                : 'Recogiendo · ${_labels[node]}';
          } else {
            _halt();
            _interact(c);
          }
        }
        return;
      }
      x += (c.$1 - x) * step / d;
      y += (c.$2 - y) * step / d;
      _reveal();
    } else {
      final start = (x.round(), y.round());
      final nx = x + _dx * step, ny = y + _dy * step;
      _face(_dx, _dy);
      if (!_blocked((nx.round(), y.round()))) x = nx;
      if (!_blocked((x.round(), ny.round()))) y = ny;
      _reveal();
      // A joystick arrival should offer the same choices as a tapped trip.
      // Never start collecting resources or enter a dungeon on a walk-by.
      final here = (x.round(), y.round());
      if (!inDungeon && here != start) {
        final node = feature(here.$1, here.$2);
        if (node == 'village' || node == 'shrine' || node == 'legend')
          _interact(here);
      }
    }
  }

  void _interact(Cell c) {
    final kind = feature(c.$1, c.$2);
    if (kind.isEmpty) return;
    if (inDungeon) {
      if (kind == 'exit') {
        _leave();
        return;
      }
      if (!_cleared) {
        message = 'Derrota a los guardianes para avanzar.';
        return;
      }
      if (kind == 'rift') {
        _layout = hashCell(_room, c.$1, _layout);
        _insideRng = hashCell(_layout, c.$1, _insideRng);
        _room++;
        _loadRoom();
        return;
      }
      if (kind == 'chest' && _looted.add(c)) {
        final bonus = math.min(6, _depth ~/ 20);
        gain('crystal', _room + bonus);
        gain('gold', 4 * (_room + bonus));
        if (_room >= 2) gain(_interior == 'dungeon' ? 'divine' : 'void', 1);
        if (_room == 3) {
          extra['relics'] = (extra['relics'] ?? 0) + 1;
          message = 'Reliquia del santuario recuperada. Sal por el sur.';
        } else {
          message = 'Tesoro de la sala $_room. Elige tu ruta.';
        }
      }
      return;
    }
    if (kind == 'bridge') return;
    if (_inspectRegion(c, kind)) return;
    if (kind == 'ford' || kind == 'memorial') {
      _inspectField(kind);
      return;
    }
    if (kind == 'legend') {
      final site = legendAt(c.$1, c.$2)!;
      if (legendSolved(site.id)) {
        message = '${site.title} · Sello recuperado';
      } else {
        _legendNotice(site, arrived: true);
      }
      return;
    }
    if (kind == 'village') {
      _visitVillage(c);
      return;
    }
    if (kind == 'dungeon' || kind == 'rift') {
      _enter(c, kind);
      return;
    }
    if (salvageStone.containsKey(kind)) {
      _clearRuins(c);
      return;
    }
    _used[c] = day + (_renew[kind] ?? 1);
    if (kind == 'shrine') {
      canRide = true;
      extra['taming'] = (extra['taming'] ?? 0) + 1;
      notifyAction('Santuario descubierto', NoticeAction.companions);
      return;
    }
    if (kind == 'chest') {
      final depth = distance(0, 0, x, y);
      // The opening route supplies a few coins and a crystal. Equipment
      // and rare essences are earned by venturing beyond the safe area.
      if (depth < 18) {
        final coins = 4 + _roll(4);
        gain('gold', coins);
        gain('crystal', 1);
        message = 'Cofre de provisiones · Oro +$coins · Cristal +1';
        return;
      }
      gain('gold', 8 + _roll(9));
      gain('crystal', 1 + _roll(2));
      gain(_roll(2) == 1 ? 'divine' : 'void', 1);
      extra['chests'] = (extra['chests'] ?? 0) + 1;
      message = 'Cofre abierto · oro, cristales y esencia.';
      if (!night && !bossAlive && hashCell(c.$1, c.$2, seed) % 3 == 0) {
        final type = switch ((terrain(c.$1, c.$2), depth)) {
          ('hades', > 45) => 'hades',
          ('void', > 37) => 'medusa',
          ('ash', > 25) => 'hydra',
          (_, > 55) => 'medusa',
          (_, > 32) => 'hydra',
          _ => 'minotaur',
        };
        final boss = _spawn(type, x + 3, y, rank: day + depth ~/ 12, boss: true)
          ..guardian = true;
        _announceBoss(boss, 'Guardián del tesoro · ${boss.title}');
      }
      return;
    }
    if (_yields.containsKey(kind)) {
      final yieldMod =
          1 +
          math.min(1.0, _mod('tools') * .15) +
          math.min(.8, distance(0, 0, x, y) * .012);
      final supply = switch (difficulty) {
        'Aprendiz' => 1.35,
        'Pesadilla' => .85,
        _ => 1.0,
      };
      // The two starter seams are small but always provide enough iron
      // together, including on Pesadilla. Deeper veins keep normal yields.
      final seam = kind == 'iron' && _world.ashVeins.contains(c);
      final amount = seam
          ? 2 + math.min<int>(2, _mod('tools') ~/ 3)
          : (_yields[kind]! * yieldMod * supply).round();
      gain(kind, amount);
      final ingredient = _gatherReagent(kind);
      final bonus = _roll(100) < 5 + math.min(25, _mod('luck'));
      if (bonus) gain('crystal', 1);
      final gifts = <String>[
        '${_labels[kind]} +$amount',
        if (bonus) 'Cristal +1',
        if (ingredient != null) ingredient,
      ];
      if (kind == 'stone' && isQuarry(c.$1, c.$2)) {
        extra['marbleEye'] = true;
        gifts.insert(0, 'Ojo de Mármol · Llévalo al altar');
      }
      if (kind == 'iron' &&
          terrain(c.$1, c.$2) == 'ash' &&
          hasAshQuest &&
          !fulfilled(hephaestusVow) &&
          ashIron < vowTotal(hephaestusVow)) {
        extra['ashIron'] = math.min(vowTotal(hephaestusVow), ashIron + amount);
        gifts.add('Ceniza · $ashIron/${vowTotal(hephaestusVow)}');
      }
      if (kind == 'wood' && _count('gather:wood') == 1) {
        extra['outingWood'] = amount;
        gifts.add('Almacén central');
      }
      if (kind == 'herb' && weather.wet) {
        gain('herb', 1);
        gifts.add('Lluvia · hierbas +1');
      }
      final profile = specialties[terrain(c.$1, c.$2)];
      final depth = distance(0, 0, x, y);
      if (profile != null && profile.node == kind && depth > 18) {
        _regionalHarvest(c, gifts);
        final quantity = switch (profile.extra) {
          'gold' || 'wood' => 4 + math.min<int>(12, depth ~/ 18),
          'herb' => 2,
          _ => 1,
        };
        gain(profile.extra, quantity);
        gifts.add('${_labels[profile.extra]} +$quantity');
        // Guarded deposits are fixed per world, so reloading a save cannot
        // turn a risky expedition into a safe one.
        if (depth > 22 && hashCell(c.$1, c.$2, seed + 903) % 4 == 0) {
          final maxGroup = depth > 70
              ? 3
              : depth > 40
              ? 2
              : 1;
          if (!units.any((u) => u.guardian && u.hp > 0)) {
            final occupied = <Cell>{};
            for (int i = 0; i < maxGroup; i++) {
              _wildEncounter(profile.guardian, depth, i, occupied);
            }
            if (occupied.isNotEmpty) gifts.add('¡Emboscada!');
          }
        }
      }
      message = gifts.join(' · ');
      gainXp(3);
    }
  }

  bool _clearRuins(Cell c) {
    if (inDungeon || over) return false;
    final salvage = salvageStone[feature(c.$1, c.$2)];
    if (salvage == null) return false;
    _used[c] = 0x7fffffff;
    gain('stone', salvage);
    message = 'Terreno despejado · Piedra +$salvage';
    return true;
  }

  void _wildEncounter(
    String type,
    double depth,
    int index,
    Set<Cell> occupied,
  ) {
    final direction = hashCell(x.round(), y.round(), seed + index) % 8;
    for (int i = 0; i < 8; i++) {
      final angle = (i + direction) * math.pi / 4;
      final dx = (3 * math.cos(angle)).round();
      final dy = (3 * math.sin(angle)).round();
      final cell = (x.round() + dx, y.round() + dy);
      if (_blocked(cell) || !occupied.add(cell)) continue;
      _spawn(type, x + dx, y + dy, rank: day + depth ~/ 16)..guardian = true;
      return;
    }
  }

  void returnHome() {
    if (_locked) return;
    if (inDungeon) {
      _leave();
      return;
    }
    if (x * x + y * y <= 4) {
      message = 'Ya estás junto al altar.';
      return;
    }
    if (!_pay({'crystal': 5})) return;
    _returnToBase();
    message = 'Retorno al altar · −5 cristales.';
  }

  void _placeAtBase() {
    // A tower can occupy the original spawn tile later in a campaign.
    for (var radius = 1; radius <= 16; radius++) {
      for (var i = radius; i >= -radius; i--) {
        for (var j = radius; j >= -radius; j--) {
          if (i.abs() != radius && j.abs() != radius) continue;
          if (_blocked((i, j))) continue;
          x = i.toDouble();
          y = j.toDouble();
          _reveal();
          return;
        }
      }
    }
    x = 1;
    y = 1;
  }

  void _returnToBase() {
    _cancelCombatGestures();
    _halt();
    _placeAtBase();
    for (final u in pets.where((p) => p.active && p.order != 'Permanecer')) {
      u.x = x;
      u.y = y;
    }
    _reveal();
  }

  void ride() {
    if (_locked || inDungeon) return;
    if (!canRide) {
      message = 'Visita un santuario para obtener una montura.';
      return;
    }
    mounted = !mounted;
    message = mounted ? 'Montura · velocidad aumentada' : 'A pie';
  }

  bool recruit(String type) {
    if (_locked || inDungeon || !companionSpecies.contains(type)) return false;
    final active = escort(CompanionSlot.of(type)) == null;
    final life = switch (type) {
      'lion' => 160,
      'cerberus' => 185,
      'eagle' => 88,
      _ => 120,
    };
    final pet =
        Unit(
            type,
            active ? x : 1,
            active ? y : -1,
            life + level * 3.0,
            friendly: true,
          )
          ..active = active
          ..bond = (Bond()..id = _nextCompanionId())
          ..order = active ? 'Seguir' : 'Defender';
    units.add(pet);
    recordMilestone('${pet.title} se unió al refugio.');
    message = active
        ? '${pet.title} te acompaña · ${pet.slot.label}'
        : '${pet.title} se une a la guarnición.';
    return true;
  }

  void _enter(Cell p, String kind) {
    _halt();
    _homeX = x;
    _homeY = y;
    _depth = distance(x, y, 0, 0);
    _interior = kind;
    _room = 1;
    _layout = hashCell(p.$1, p.$2, _roll(999999));
    _used[p] = day + 2;
    _outside = units.where((u) => !u.friendly || !u.active).toList();
    units = units.where((u) => u.friendly && u.active).toList();
    _outsideShots = shots;
    _outsidePortals = portals;
    portals = [];
    inDungeon = true;
    mounted = false;
    _loadRoom();
  }

  void _loadRoom() {
    _cancelCombatGestures();
    _halt();
    _cleared = false;
    _hazardIn = 5 + _roll(4).toDouble();
    _hazardArmed = false;
    _looted.clear();
    shots = [];
    x = 0;
    y = 3;
    units.removeWhere((u) => !u.friendly);
    for (final p in units) {
      p.x = x;
      p.y = y;
    }
    final rank = _room + (_depth / 8).floor();
    const types = ['skeleton', 'runner', 'harpy', 'archer', 'golem', 'warlock'];
    final origin = _world.tile(_homeX.round(), _homeY.round()).land;
    final inhabitant = _depth > 18 ? specialties[origin]?.guardian : null;
    for (int i = 0; i < _room + 1; i++) {
      _spawn(
        i == 0 && inhabitant != null ? inhabitant : types[_roll(types.length)],
        _roll(9) - 4.0,
        -1.0 - _roll(4),
        rank: rank,
      );
    }
    if (_room == 3)
      _spawn(
        _interior == 'rift' ? 'hydra' : 'minotaur',
        0,
        -4,
        rank: rank,
        boss: true,
      );
    _reindex();
    message = 'Sala $_room de 3 · El mundo exterior está detenido.';
  }

  void _dungeonHazard(double dt) {
    if (_cleared || respawn > 0 || hp <= 0) return;
    _hazardIn -= dt;
    if (_hazardIn > 0) return;
    if (!_hazardArmed) {
      _hazardX = x;
      _hazardY = y;
      _hazardArmed = true;
      _hazardIn = 1.5;
      shots.add(Shot('warn', x, y, x, y, _hazardIn));
      message = 'Trampa ancestral · sal del círculo.';
      return;
    }
    _hazardArmed = false;
    _hazardIn = 6 + _roll(5).toDouble();
    shots.add(Shot('fire', _hazardX, _hazardY, _hazardX, _hazardY, .45));
    if (dist2(x, y, _hazardX, _hazardY) <= 4) {
      _harmHero(null, (10 + _room * 3 + _depth * .15) * _danger);
    }
  }

  void _leave() {
    _halt();
    if (!inDungeon) return;
    _cancelCombatGestures();
    inDungeon = false;
    x = _homeX;
    y = _homeY;
    _room = 0;
    final allies = pets;
    for (final p in allies) {
      p.x = x;
      p.y = y;
    }
    units = _outside..addAll(allies);
    _outside = [];
    shots = _outsideShots;
    _outsideShots = [];
    portals = _outsidePortals;
    _outsidePortals = [];
    _reindex();
    _reveal();
    message = 'Has vuelto. El tiempo vuelve a correr.';
  }
}
