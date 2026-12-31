part of 'simulation.dart';

/// Only one entry can win even at multiples of 10, 25, 50 and 100.
String siegeBossFor(int day) => switch (day) {
  _ when day % 300 == 0 => 'abyss',
  _ when day % 100 == 0 => 'titan',
  _ when day % 200 == 150 => 'zeus',
  _ when day % 50 == 0 => 'hades',
  _ when day % 100 == 75 => 'poseidon',
  _ when day % 25 == 0 => 'medusa',
  _ when day % 10 == 0 => 'hydra',
  _ => 'minotaur',
};

/// One source for the intro, bestiary and actual loot.
enum Siege {
  poseidon(
    'Marea',
    'Sal del agua con una esquiva. La marea frena tus pasos e impide construir.',
    'crystal',
    2,
    'cristales',
  ),
  hades(
    'Retorno',
    'Golpea a Hades durante la carga para sellar la tumba. Si falla el sello, devuelve un caído al combate.',
    'void',
    2,
    'fragmentos del Vacío',
  ),
  medusa(
    'Piedra',
    'Golpea a Medusa durante la carga o después para liberar a tus compañeros de la piedra.',
    'herb',
    5,
    'hierbas',
  ),
  titan(
    'Reloj',
    'Sal del reloj para recargar ataques y hechizos a tiempo. Cronos también golpea a sus pies.',
    'iron',
    8,
    'de hierro',
  ),
  zeus(
    'Rayo',
    'Bloquea dentro del círculo principal para desviar el rayo del edificio. Evita los flancos.',
    'divine',
    2,
    'esencias divinas',
  ),
  abyss(
    'Grieta',
    'Aleja la grieta de las torres. Golpea al Vacío tras el impacto para recuperar el terreno.',
    'stone',
    18,
    'de piedra',
  );

  const Siege(
    this.nameInBattle,
    this.advice,
    this.resource,
    this.amount,
    this.label,
  );
  final String nameInBattle, advice, resource, label;
  final int amount;
  String get spoils => '+$amount $label';
  static final byType = {for (final kind in values) kind.name: kind};
}

extension SiegeSignals on Unit {
  bool get coreOpen => wind > 0 || (siege?.opening ?? 0) > 0;
  bool get fieldActive => hp > 0 && (siege?.field ?? 0) > 0;

  String? get siegeCue {
    final kind = Siege.byType[type];
    if (kind == null) return null;
    if (wind > 0) {
      if (siege?.interrupted == true) return 'Conjuro anulado · Esquiva';
      return switch (kind) {
        Siege.zeus => 'Bloquea en el círculo',
        Siege.hades => 'Golpea y sella la tumba',
        Siege.medusa => 'Golpea y rompe la mirada',
        Siege.titan => 'Evita ambos círculos',
        Siege.poseidon => 'Esquiva la marea',
        Siege.abyss => 'Esquiva la grieta',
      };
    }
    if (coreOpen) return 'Contraataca ×2,1';
    if (!fieldActive) return null;
    return switch (kind) {
      Siege.medusa => 'Golpea para liberar',
      Siege.titan => 'Sal del reloj',
      Siege.poseidon => 'Sal del agua',
      Siege.abyss => 'Golpea para sellar',
      _ => null,
    };
  }
}

extension Sieges on Simulation {
  // Index the boss in the same pass as the combat grid. No map scan per
  // structure, and the outdoor clock automatically freezes in a dungeon.
  Unit? get siegeField => _siegeBoss?.fieldActive == true ? _siegeBoss : null;
  bool _inField(String type, num px, num py) {
    final b = siegeField;
    return b != null && b.type == type && dist2(px, py, b.tx, b.ty) <= 4;
  }

  bool petrified(Unit pet) => pet.friendly && _inField('medusa', pet.x, pet.y);

  String? _siteHazard(int x, int y) {
    if (_inField('poseidon', x, y)) return 'Espera a que baje la marea.';
    if (_inField('abyss', x, y)) return 'La grieta ocupa este terreno.';
    return null;
  }

  int victoriesAgainst(String type) =>
      (extra['siegeVictories'] as Map?)?[type] as int? ?? 0;

  void _rewardSiege(Unit u) {
    final kind = Siege.byType[u.type];
    if (kind == null) return;
    gain(kind.resource, kind.amount);
    final marks = extra['siegeVictories'] ??= <String, dynamic>{};
    marks[u.type] = victoriesAgainst(u.type) + 1;
  }

  void _rememberFallen(Unit fallen) {
    final lord = _siegeBoss;
    if (lord == null ||
        lord.type != 'hades' ||
        lord.hp <= 0 ||
        fallen.boss ||
        fallen.guardian ||
        fallen.order == 'Desafío' ||
        !const {
          'archer',
          'skeleton',
          'warlock',
          'runner',
          'golem',
          'ram',
          'harpy',
        }.contains(fallen.type) ||
        dist2(fallen.x, fallen.y, lord.x, lord.y) > 100)
      return;
    (lord.siege ??= SiegeState()).shade = fallen.type;
  }

  void _raiseShade(Unit u, SiegeState state) {
    final fallen = state.shade;
    state.shade = null;
    if (state.interrupted || units.length >= 1000) return;
    if (fallen == null) {
      _spawn('warlock', u.x, u.y, rank: u.rank);
      return;
    }
    final shade = _spawn(fallen, u.x, u.y, rank: u.rank)..raised = true;
    shade.hp = shade.maxHp * .45;
    shots.add(Shot.fromUnit('void', u, u.x, u.y));
  }

  void _interruptSiege(Unit u) {
    final state = u.siege;
    if (state == null) return;
    if (u.wind > 0 && (u.type == 'hades' || u.type == 'medusa')) {
      state.interrupted = true;
    }
    if (u.type == 'medusa' || u.type == 'abyss') state.field = 0;
  }

  // Decisions are stable by chapter id, even in campaigns predating sieges.
  bool _pledged(String id, int option) =>
      (extra['chronicle'] as List? ?? const []).any(
        (e) => e['id'] == id && e['option'] == option,
      );

  void _prepareSiege(Unit u) {
    final kind = Siege.byType[u.type];
    if (kind == null) return;
    final state = u.siege ??= SiegeState();
    state
      ..interrupted = false
      ..field = 0
      ..opening = 0;
    if (kind == Siege.zeus && !inDungeon && !u.guardian) {
      // Freeze the warning at this coordinate. Moving a targeted tower away
      // should be an effective response, never redirect a strike silently.
      double limit = 81;
      for (final s in structures) {
        if (s.hp <= 0 || !(s.factory || s.tower)) continue;
        final d = dist2(s.x, s.y, u.x, u.y);
        if (d >= limit) continue;
        limit = d;
        u.tx = s.x.toDouble();
        u.ty = s.y.toDouble();
      }
    }
    if (_pledged('oracle', 1)) u.wind += .15;
    if ((kind == Siege.zeus || kind == Siege.medusa) && _pledged('athena', 0)) {
      u.wind += .25;
    }
  }

  bool _groundThunder(Unit u) =>
      u.type == 'zeus' &&
      hp > 0 &&
      respawn <= 0 &&
      guard > 0 &&
      dist2(x, y, u.tx, u.ty) <= 4;

  void _resolveSiege(Unit u, bool evaded, bool diverted) {
    final kind = Siege.byType[u.type];
    if (kind == null) return;
    final state = u.siege ??= SiegeState();
    switch (kind) {
      case Siege.poseidon || Siege.titan:
        state.field = 2.35;
      case Siege.abyss:
        state.field = _pledged('otherworlds', 0) ? 1.35 : 2.35;
      case Siege.medusa:
        if (!state.interrupted) state.field = 2.15;
      case Siege.hades:
        _raiseShade(u, state);
      case Siege.zeus:
        if (diverted) {
          shots.add(Shot.fromUnit('divine', u, x, y));
          if (noticeAction == null) message = 'Rayo desviado · ¡Contraataca!';
        }
    }
    if (diverted || evaded || state.interrupted) {
      state.opening = 1.2;
      if (kind == Siege.zeus && _pledged('return', 0)) state.opening += .55;
      if ((kind == Siege.hades || kind == Siege.abyss) &&
          _pledged('devastator', 1)) {
        state.opening += .4;
      }
    }
  }
}
