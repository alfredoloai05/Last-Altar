part of 'simulation.dart';

enum GuardRole {
  archer('Arqueros', 'Arco · 5 casillas. Alcanza también a los voladores.'),
  infantry('Infantería', 'Lanza · Ataca cada segundo a enemigos terrestres.'),
  guardian('Guardianes', 'Escudo · Recibe un 40 % menos de daño. Solo tierra.');

  const GuardRole(this.label, this.description);
  final String label, description;
  double get reach => this == archer ? 5 : 1.65;
  double get interval => switch (this) {
    archer => 2,
    infantry => 1,
    guardian => 1.5,
  };
  double get health => switch (this) {
    archer => 70,
    infantry => 95,
    guardian => 120,
  };
}

enum GuardOrder {
  hold('Mantener posición', 'Cada guardia defiende su propio cuartel.'),
  patrol('Patrullar', 'Recorren la puerta elegida y sus inmediaciones.'),
  rally('Replegarse', 'Se reúnen cerca del altar para defender la llama.');

  const GuardOrder(this.label, this.description);
  final String label, description;
}

/// A guard belongs to one settler. The workplace is still the only source
/// of enlistment and supplies. No patrol is ever added to the pet roster.
class _Duty {
  GuardRole role = GuardRole.archer;
  int squad = 1;
  double damage = 0;
  int? wound;
  double? reserve;
  int? served;
  int strikes = 0;
  bool risk = false;
  double swing = 0;
  bool mirror = false, facing = false;
  double? x, y;
  bool moving = false;
  int side = 0;
  bool outbound = true;
  double wait = 0;
  bool blocked = false;
  List<Cell> path = [];
  Cell? destination;
  double get hp => math.max(0, role.health - damage);
  _Duty();
  void clearRoute() {
    path = [];
    destination = null;
    blocked = moving = false;
    wait = 0;
  }

  void standDown() {
    clearRoute();
    x = y = null;
    swing = 0;
    outbound = true;
    if (risk) {
      reserve = hp;
      damage = role.health;
    }
    risk = false;
  }

  void heal() {
    wound = null;
    reserve = null;
    damage = 0;
    risk = false;
  }

  Data toJson() => {
    'role': role.name,
    'squad': squad,
    'damage': damage,
    if (wound != null) 'wound': wound,
    if (reserve != null) 'reserve': reserve,
    if (served != null) 'served': served,
    if (strikes > 0) 'strikes': strikes,
    if (risk) 'risk': true,
    if (x != null) ...{
      'x': x, 'y': y, 'side': side, 'outbound': outbound, 'wait': wait,
      'mirror': mirror, 'moving': moving, 'blocked': blocked,
      // Only finish the current step. Recompute the rest against live terrain.
      if (path.isNotEmpty) 'step': _cells([path.first]).first,
    },
  };

  _Duty.fromJson(Data data) {
    role = GuardRole.values.byName(data['role']);
    squad = data['squad'];
    damage = (data['damage'] as num).toDouble();
    wound = data['wound'];
    reserve = (data['reserve'] as num?)?.toDouble();
    served = data['served'];
    strikes = data['strikes'] ?? 0;
    risk = wound != null && data['risk'] == true;
    if (data['x'] != null) {
      x = (data['x'] as num).toDouble();
      y = (data['y'] as num).toDouble();
      outbound = data['outbound'];
      side = data['side'] ?? 0;
      wait = (data['wait'] as num).toDouble();
      mirror = data['mirror'];
      moving = data['moving'];
      blocked = data['blocked'];
      if (data['step'] != null) path = _positions([data['step']]);
    }
  }
}

typedef _Defender = ({Settler who, Structure post, _Duty duty});

extension CitizenGuard on Simulation {
  bool get canCommandGuards => !_locked && !showingBoss && !inDungeon;
  GuardRole guardRole(Settler who) => _duties[who]?.role ?? GuardRole.archer;
  int guardSquad(Settler who) => _duties[who]?.squad ?? 1;
  GuardOrder squadOrder(int squad) => _orders[squad]?.order ?? GuardOrder.hold;
  Cell? squadGate(int squad) => _orders[squad]?.gate;
  List<Settler> squadMembers(int squad) => [
    for (final who in residents)
      if (mobilized(who) && guardSquad(who) == squad) who,
  ];
  List<Cell> get guardGates => [
    for (final s in structures)
      if (s.type == 'gate' && s.hp > 0) (s.x, s.y),
  ];
  bool guardWounded(Settler who) => _duties[who]?.wound != null;
  bool guardRisk(Settler who) => _duties[who]?.risk == true;
  double guardHealth(Settler who) => _entry(who)?['fallen'] == true
      ? 0
      : _duties[who]?.hp ?? guardMaxHealth(who);
  double guardMaxHealth(Settler who) => guardRole(who).health;
  ({double progress, bool mirror})? guardStrike(Settler who) {
    final d = _duties[who];
    return d == null || d.swing <= 0
        ? null
        : (progress: 1 - d.swing / .22, mirror: d.facing);
  }

  bool guardReady(Settler who) {
    final post = workplace(who);
    return post != null && post.type == 'barracks' && shift(post) > 0;
  }

  ({double x, double y, bool moving, bool mirror})? guardPosition(Settler who) {
    final d = _duties[who];
    if (!night || inDungeon || d == null || d.x == null || !guardReady(who))
      return null;
    return (x: d.x!, y: d.y!, moving: d.moving, mirror: d.mirror);
  }

  String guardStatus(Settler who) {
    if (guardRisk(who)) return 'En riesgo · Otra caída será definitiva';
    if (guardWounded(who))
      return 'Herida · Reposo hasta el día ${_duties[who]!.wound! + 2}';
    final issue = missingShiftNeed(who);
    if (issue != null) return issue;
    if (!guardReady(who)) return mobilized(who) ? 'Repara el cuartel' : 'Civil';
    if (!night) return 'De guardia al anochecer';
    if (_duties[who]?.blocked == true) return 'Sin paso · Revisa los muros';
    final health = guardHealth(who).ceil();
    return '${_duties[who]?.moving == true ? "En marcha" : "De guardia"} · $health de ${guardMaxHealth(who).toInt()} de vida';
  }

  bool organizeGuard(
    Settler who, {
    required GuardRole role,
    required int squad,
  }) {
    if (!canManageVillage ||
        !mobilized(who) ||
        guardWounded(who) ||
        squad < 1 ||
        squad > 3)
      return false;
    final duty = _duties.putIfAbsent(who, _Duty.new);
    duty
      ..role = role
      ..squad = squad;
    return true;
  }

  bool commandSquad(int squad, GuardOrder order, {Cell? gate}) {
    if (!canCommandGuards || squad < 1 || squad > 3) return false;
    final members = squadMembers(squad);
    if (members.isEmpty) return false;
    if (order == GuardOrder.patrol) {
      if (gate == null || !guardGates.contains(gate)) return false;
    } else {
      gate = null;
    }
    _orders[squad] = (order: order, gate: gate);
    for (final who in members) {
      final d = _duties[who];
      if (d == null) continue;
      d
        ..clearRoute()
        ..outbound = true;
    }
    return true;
  }

  List<String> get fallenGuards =>
      List<String>.unmodifiable(extra['fallenGuards'] as List? ?? const []);
  List<String> get lastWatch =>
      List<String>.unmodifiable(extra['watchReport'] as List? ?? const []);
  int? get lastWatchDay => extra['watchDay'];

  bool treatGuard(Settler who) {
    if (!canCommandGuards ||
        !rescued(who) ||
        !guardWounded(who) ||
        !_pay({'herb': 2}))
      return false;
    _duties[who]!.heal();
    message = '${who.title} ha sanado.';
    return true;
  }

  /// The only action that enables permanent death. No automatic order or
  /// workplace change can put an injured soldier back in harm's way.
  bool returnWounded(Settler who) {
    if (!canCommandGuards ||
        !night ||
        !guardWounded(who) ||
        guardRisk(who) ||
        !sheltered(who) ||
        !nourished(who))
      return false;
    final post = workplace(who);
    if (post == null || post.type != 'barracks' || post.wear >= 1) return false;
    final d = _duties[who]!;
    d
      ..risk = true
      ..damage = d.role.health - (d.reserve ?? d.role.health / 2);
    if (noticeResident == who) dismissNotice();
    recordMilestone('${who.title} volvió al frente con una herida.');
    return true;
  }

  bool withdrawWounded(Settler who) {
    if (!canCommandGuards || !guardRisk(who)) return false;
    _duties[who]!.standDown();
    return true;
  }

  void _guardDawn(bool clinic) {
    final report = <String>[];
    for (final entry in _duties.entries) {
      final d = entry.value;
      final who = entry.key;
      final wounded = d.wound != null;
      d.standDown();
      if (d.wound == null || clinic || day >= d.wound! + 2) d.heal();
      if (d.served != day - 1 && !(wounded && d.wound == null)) continue;
      final state = d.wound != null
          ? 'En reposo'
          : wounded
          ? 'Recuperado'
          : 'En pie';
      final weapon = switch (d.role) {
        GuardRole.archer => 'Arco',
        GuardRole.infantry => 'Lanza',
        GuardRole.guardian => 'Escudo',
      };
      final hits = d.served == day - 1 ? d.strikes : 0;
      report.add(
        '${who.title} · $weapon · $hits ${hits == 1 ? 'ataque' : 'ataques'} · $state${mobilized(who) ? '' : ' · Sin cuartel'}',
      );
      d.served = null;
      d.strikes = 0;
    }
    for (final who in Settler.values) {
      if (_entry(who)?['fallenOn'] == day - 1) {
        report.add(
          '${who.title} · Baja definitiva · ${_entry(who)!['lastRole']}',
        );
      }
    }
    if (report.isNotEmpty) {
      final vacant = structures
          .where((b) => b.type == 'barracks' && b.hp > 0 && b.worker == null)
          .length;
      report.add('Puestos libres en los cuarteles · $vacant');
      extra['watchReport'] = report;
      extra['watchDay'] = day - 1;
    }
    _deployed.clear();
  }

  void _guardHurt(_Defender guard, Unit by, double amount) {
    if (!_onDuty(guard)) return;
    final d = guard.duty, who = guard.who;
    d.damage += amount * (d.role == GuardRole.guardian ? 0.6 : 1);
    if (d.hp > 0) return;
    if (!d.risk) {
      d
        ..standDown()
        ..wound = day
        ..reserve = null
        ..damage = d.role.health;
      recordMilestone('${who.title} sufrió una herida ante ${by.title}.');
      notifyAction(
        '${who.title} se retira con una herida.',
        NoticeAction.settlement,
        resident: who,
      );
      return;
    }
    // Keep the original arrival recorded so the same citizen cannot be
    // rescued again. Close the gap in the bed numbers for the next arrival.
    final data = _entry(who)!;
    final bed = data['bed'] as int;
    guard.post.worker = null;
    data
      ..clear()
      ..['fallen'] = true
      ..['fallenOn'] = day
      ..['lastRole'] = d.role.label;
    for (final person in residents) {
      final other = _entry(person)!;
      if ((other['bed'] as int) > bed) other['bed']--;
    }
    _duties.remove(who);
    final log = extra['fallenGuards'] ??= <String>[];
    (log as List).add(
      'Noche $day · ${who.title} · ${d.role.label} · ${by.title} · Cuartel ${guard.post.x}, ${guard.post.y}',
    );
    recordMilestone(
      '${who.title} cayó ante ${by.title}. Su cuartel quedó libre.',
    );
    notifyAction(
      '${who.title} ha caído. Cuartel sin guardia.',
      NoticeAction.settlement,
    );
  }

  void _guardPostLost(Structure s) {
    if (s.type == 'barracks' && s.worker != null)
      _duties[workerAt(s)]?.standDown();
    if (s.type != 'gate') return;
    for (final id in [1, 2, 3]) {
      if (squadGate(id) != (s.x, s.y)) continue;
      _orders.remove(id);
      for (final entry in _duties.values) {
        if (entry.squad == id) entry.clearRoute();
      }
    }
  }
}
