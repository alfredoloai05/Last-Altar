part of 'simulation.dart';

enum Weather {
  clear('Despejado'),
  breeze('Brisa'),
  rain('Lluvia'),
  storm('Tormenta'),
  fog('Niebla'),
  eclipse('Eclipse');

  const Weather(this.label);
  final String label;
  bool get wet => this == rain || this == storm;
}

/// The order of the answers is independent from the inscription. The player
/// has to read the clue, not recognise an identical button sequence.
class Legend {
  const Legend(
    this.id,
    this.title,
    this.story,
    this.clue,
    this.ingredient, {
    this.runes = const [],
    this.code = const [],
    this.offer = const {},
    this.guardian,
    this.seals = 0,
  });
  final String id, title, story, clue, ingredient;
  final List<String> runes;
  final List<int> code;
  final Map<String, int> offer;
  final String? guardian;
  final int seals;

  String get prize => ingredientNames[ingredient]!;
  Formula get formula => const [
    ...inscriptions,
    ...grimoire,
    ...brews,
  ].firstWhere((f) => f.seal == id);

  String get payment =>
      offer.entries.map((e) => '${_labels[e.key]} ×${e.value}').join(' · ');
}

const legends = <String, Legend>{
  'persephone': Legend(
    'persephone',
    'Jardín de Perséfone',
    'Entre los cipreses crece una sola granada. Dentro de cada semilla duerme una primavera.',
    'Ordena la vida desde la siembra hasta la floración.',
    'dew',
    runes: ['Brote', 'Flor', 'Semilla'],
    code: [2, 0, 1],
  ),
  'athena': Legend(
    'athena',
    'Templo de Atenea',
    'Una lechuza de bronce contempla tres figuras en el frontón. Las lanzas de piedra esperan una orden.',
    'El arco dispara al final. La lanza avanza tras el escudo.',
    'shard',
    runes: ['Arco', 'Escudo', 'Lanza'],
    code: [1, 2, 0],
  ),
  'hephaestus': Legend(
    'hephaestus',
    'Fragua de Hefesto',
    'El último herrero del Olimpo dejó su marca en un yunque partido. Aún queda fuego bajo las cenizas.',
    'Funde el hierro con un cristal para restaurar el yunque.',
    'ember',
    offer: {'iron': 4, 'crystal': 1},
  ),
  'styx': Legend(
    'styx',
    'Lago de los condenados',
    'En la orilla, tres sombras abren las manos. Del otro lado, Caronte alza un remo ennegrecido.',
    'Paga el pasaje de las tres almas.',
    'ichor',
    offer: {'gold': 9},
  ),
  'crete': Legend(
    'crete',
    'Laberinto de Creta',
    'El hilo de Ariadna termina en una puerta de bronce. Se escucha el golpe de una pezuña.',
    'Desafía al Minotauro. Esquiva la embestida o golpea mientras prepara la carga.',
    'ichor',
    guardian: 'minotaur',
  ),
  'titans': Legend(
    'titans',
    'Cementerio de titanes',
    'La mano de una estatua emerge entre las tumbas. Un corazón de hierro late bajo el mármol.',
    'Despierta al guardián de piedra y derrótalo. Su armadura resiste el veneno.',
    'ember',
    guardian: 'golem',
  ),
  'olympus': Legend(
    'olympus',
    'Ruinas del Olimpo',
    'El trono está vacío. Las marcas de cuatro sellos abren una última inscripción al pie de la escalinata.',
    'La noche sigue al ocaso. El alba vence a la noche y abre el día. Empieza al caer el sol.',
    'shard',
    runes: ['Noche', 'Día', 'Ocaso', 'Alba'],
    code: [2, 0, 3, 1],
    seals: 4,
  ),
};

extension Discoveries on Simulation {
  double get _dayElapsed => (dayLength - phaseLeft).clamp(0.0, dayLength);
  double get dayProgress => night ? 1 : _dayElapsed / dayLength;

  // Phase time, unlike elapsed, stops outdoors when entering a dungeon.
  // Never consume the encounter RNG to produce weather or wildlife.
  Weather get weather {
    if (inDungeon) return Weather.clear;
    if (night && nightEvent == 'Eclipse') return Weather.eclipse;
    if (night && nightEvent == 'Niebla') return Weather.fog;
    final period = night ? -1 : (_dayElapsed / 42).floor();
    if (day == 1 && period == 0) return Weather.breeze;
    final roll = hashCell(day, period, seed + 129) % 10;
    return switch ((season, roll)) {
      (Season.summer, 1 || 2) => Weather.clear,
      (Season.autumn, 7 || 8) => Weather.breeze,
      (Season.winter, 4) => Weather.fog,
      (Season.winter, 5 || 6) => Weather.rain,
      _ => switch (roll) {
        0 => Weather.storm,
        1 || 2 => Weather.rain,
        3 => Weather.fog,
        4 || 5 || 6 => Weather.breeze,
        _ => Weather.clear,
      },
    };
  }

  // Existing saves may have a house right where a new site would appear.
  // Shift that site once, then persist the exception even if the house moves.
  void _restoreLegends() {
    final taken = {
      for (final s in structures)
        if (s.hp > 0) (s.x, s.y),
    };
    if (!extra.containsKey('siteMoves') &&
        taken.every((c) => c.$1.abs() < 9 && c.$2.abs() < 9))
      return;
    final moves = extra['siteMoves'] as Data?;
    for (final id in legends.keys) {
      final saved = moves?[id];
      if (saved is List &&
          saved.length == 2 &&
          saved[0] is int &&
          saved[1] is int) {
        _world.shiftMyth(id, (saved[0] as int, saved[1] as int));
      }
      final here = legendSite(id);
      if (here == null || !taken.contains(here)) continue;
      final near = nearestPath(
        here,
        (c) => !const {'rock', 'water'}.contains(_world.tile(c.$1, c.$2).land),
        (c) =>
            !taken.contains(c) &&
            !_world.myths.containsKey(c) &&
            _world.tile(c.$1, c.$2).feature.isEmpty &&
            math.max(c.$1.abs(), c.$2.abs()) >= 9,
      );
      if (near.isEmpty) continue;
      final p = near.last;
      _world.shiftMyth(id, p);
      (extra['siteMoves'] ??= <String, dynamic>{})[id] = [p.$1, p.$2];
    }
  }

  bool _bridge(int tx, int ty) => extra['bridge:$tx,$ty'] == true;

  // A ford spans one water tile between two empty banks. Both approaches
  // resolve the same stored crossing, regardless of which side is repaired.
  Cell? _ford(int tx, int ty) {
    for (final dx in [-1, 1]) {
      final x = tx + dx;
      if (hashCell(x, ty, seed + 241) % 5 != 0 ||
          _world.tile(x, ty).land != 'water' ||
          _bridge(x, ty))
        continue;
      final opposite = _world.tile(x + dx, ty);
      if (opposite.feature.isEmpty &&
          opposite.land != 'rock' &&
          opposite.land != 'water' &&
          !_buildings.containsKey((x + dx, ty)))
        return (x, ty);
    }
    return null;
  }

  String _roadside(int tx, int ty, String land) {
    if (_worldRevision < 2 || (tx.abs() <= 14 && ty.abs() <= 14)) return '';
    if (land == 'water') return _bridge(tx, ty) ? 'bridge' : '';
    if (land == 'rock') return '';
    if (_ford(tx, ty) != null) return 'ford';
    if (land != 'road' && hashCell(tx, ty, seed + 817) % 163 == 0) {
      // Reuse a share of distant memorial sites, never add another marker
      // to the starting area or change an unresolved old choice.
      if (_worldRevision >= 5 &&
          math.max(tx.abs(), ty.abs()) > 22 &&
          hashCell(tx, ty, seed + 909) % 3 == 0 &&
          !(_prompt == 'memorial' && tx == x.round() && ty == y.round())) {
        return 'archive';
      }
      return 'memorial';
    }
    return '';
  }

  void _inspectField(String kind) {
    dismissNotice();
    _prompt = kind;
    if (kind == 'ford') {
      choiceTitle = 'Un puente roto sobre la corriente';
      choices = [
        'Reparar · 6 de madera y 2 de piedra',
        'Rodear · Conservar materiales',
      ];
    } else {
      choiceTitle = 'Bajo el escudo de un hoplita caído';
      choices = [
        'Honrar · 2 hierbas por 1 esencia divina',
        'Reciclar · 2 de hierro y 1 brasa',
        'Dejar intacto · Volver después',
      ];
    }
  }

  void _fieldDecision(String kind, int index) {
    final tx = x.round(), ty = y.round();
    if (_locked || inDungeon || feature(tx, ty) != kind) return;
    if (kind == 'ford') {
      final water = _ford(tx, ty);
      if (index != 0 || water == null || !_pay({'wood': 6, 'stone': 2})) return;
      extra['bridge:${water.$1},${water.$2}'] = true;
      message = 'Puente reparado · Ya puedes cruzar.';
    } else if (kind == 'memorial' && index < 2) {
      if (index == 0) {
        if (!_pay({'herb': 2})) return;
        gain('divine', 1);
        message = 'El hoplita descansa · Esencia divina +1';
      } else {
        gain('iron', 2);
        gainIngredient('ember', 1);
        message = 'Escudo recuperado · Hierro +2 · Brasa +1';
      }
      _used[(tx, ty)] = 0x7fffffff;
    }
  }

  Legend? legendAt(int tx, int ty) {
    if (inDungeon) return null;
    if ((tx.abs() > 43 || ty.abs() > 43) && !extra.containsKey('siteMoves'))
      return null;
    if (tx.abs() < 9 && ty.abs() < 9) return null;
    return legends[_world.myths[(tx, ty)]];
  }

  Cell? legendSite(String id) =>
      _world.myths.entries.where((e) => e.value == id).firstOrNull?.key;

  Legend? get latestLegend => legends[extra['lead']];
  void _legendNotice(Legend site, {bool arrived = false}) {
    extra['lead'] = site.id;
    notifyAction(
      arrived
          ? site.title
          : legendKnown(site.id)
          ? 'Localizado · ${site.title}'
          : 'Otra pista · ${site.title}',
      NoticeAction.discovery,
    );
  }

  bool legendKnown(String id) => _known.contains(legendSite(id));
  bool legendSolved(String id) => extra['seal:$id'] == true;
  int get sealsFound => legends.keys.where(legendSolved).length;
  int runeCount(String id) => (extra['runes:$id'] as int?) ?? 0;
  bool atLegend(String id) =>
      !inDungeon &&
      legendSite(id) == (x.round(), y.round()) &&
      feature(x.round(), y.round()) == 'legend';

  bool fightingLegend(String id) =>
      units.any((u) => u.hp > 0 && u.guardian && u.order == 'legend:$id');

  String legendBearing(String id) {
    final p = legendSite(id);
    if (p == null) return 'Sin rastro';
    final dx = p.$1 - x, dy = p.$2 - y;
    const directions = [
      'este',
      'sureste',
      'sur',
      'suroeste',
      'oeste',
      'noroeste',
      'norte',
      'noreste',
    ];
    final heading = directions[(math.atan2(dy, dx) * 4 / math.pi).round() % 8];
    return 'Busca al $heading en el mapa';
  }

  // Pick the closest reachable *revealed* cell on the bearing. A rumour
  // never teleports the hero or opens a path through unexplored terrain.
  bool followLegend(String id) {
    final end = legendSite(id);
    if (end == null || _locked || inDungeon || showingBoss) return false;
    final from = (x.round(), y.round());
    if (atLegend(id)) return false;
    bool permitted(Cell c) =>
        _known.contains(c) && !_blocked(c) && dist2(x, y, c.$1, c.$2) <= 6400;
    var best = from;
    var score = double.infinity;
    var path = nearestPath(from, permitted, (c) {
      if (c == end) return true;
      final (tx, ty) = c;
      // The closest cell on the near shore can be a dead end. A partial
      // route must uncover a new strip of map, even if it means a detour.
      final d = dist2(tx, ty, end.$1, end.$2) + .08 * dist2(x, y, tx, ty);
      if (d < score &&
          (!_known.contains((tx + 5, ty)) ||
              !_known.contains((tx - 5, ty)) ||
              !_known.contains((tx, ty + 5)) ||
              !_known.contains((tx, ty - 5)))) {
        score = d;
        best = c;
      }
      return false;
    });
    if (path.isEmpty && best != from) {
      path = findPath(from, best, (c) => !permitted(c));
    }
    if (path.isEmpty) return false;
    _halt();
    // A partial path can end on top of a chest, portal or deposit.
    // Following a clue must never trigger an unrelated interaction.
    if (path.last != end) extra['following'] = id;
    _path = path;
    targetX = path.last.$1.toDouble();
    targetY = path.last.$2.toDouble();
    return true;
  }

  String? legendBarrier(Legend site) {
    if (_locked || showingBoss) return 'Espera a recuperar el control.';
    if (!atLegend(site.id)) return 'Acércate al lugar.';
    if (legendSolved(site.id)) return 'Sello recuperado.';
    if (site.id == hephaestusVow.id &&
        hasAshQuest &&
        ashIron < vowTotal(hephaestusVow)) {
      return 'Extrae hierro en Ceniza · ${vowCounter(hephaestusVow)}';
    }
    if (sealsFound < site.seals) return 'Necesitas ${site.seals} sellos.';
    if (site.guardian != null &&
        (night || bossAlive || units.any((u) => u.guardian && u.hp > 0))) {
      return 'Vuelve de día, sin otros guardianes activos.';
    }
    for (final e in site.offer.entries) {
      final missing = e.value - (resources[e.key] ?? 0);
      if (missing > 0)
        return 'Falta ${_labels[e.key]?.toLowerCase()} ×$missing.';
    }
    return null;
  }

  // Inputs are revalidated against world state, even if a panel is stale.
  bool invokeLegend(String id, {int? rune}) {
    final site = legends[id];
    if (site == null || legendBarrier(site) != null) return false;
    if (site.code.isNotEmpty) {
      if (rune == null || rune < 0 || rune >= site.runes.length) return false;
      final pos = runeCount(id);
      if (site.code[pos] != rune) {
        extra.remove('runes:$id');
        message = 'El sello se apaga. Vuelve a leer la inscripción.';
        return false;
      }
      if (pos + 1 < site.code.length) {
        extra['runes:$id'] = pos + 1;
        return true;
      }
      extra.remove('runes:$id');
    } else if (rune != null) {
      return false;
    }
    final kind = site.guardian;
    if (kind != null) {
      final point = nearestPath(
        (x.round(), y.round()),
        (c) => _known.contains(c) && !_blocked(c),
        (c) => dist2(c.$1, c.$2, x, y) >= 6.25,
        budget: 48,
      );
      if (point.isEmpty) {
        message = 'Despeja un camino para el guardián.';
        return false;
      }
      final u =
          _spawn(
              kind,
              point.last.$1.toDouble(),
              point.last.$2.toDouble(),
              rank: day + 3,
              boss: kind == 'minotaur',
            )
            ..guardian = true
            ..order = 'legend:$id';
      _halt();
      _reindex();
      if (u.boss) _announceBoss(u, 'El laberinto se abre · ${u.title}');
      message = '¡${u.title} despierta! Derrota al guardián.';
      return true;
    }
    if (!_pay(site.offer)) return false;
    _sealLegend(site);
    return true;
  }

  void _legendVictory(Unit u) {
    if (u.guardian && u.order.startsWith('rescue:')) _rescueVictory(u);
    if (!u.guardian || !u.order.startsWith('legend:')) return;
    final site = legends[u.order.substring(7)];
    if (site != null && site.guardian == u.type) _sealLegend(site);
  }

  void _sealLegend(Legend site) {
    if (legendSolved(site.id)) return;
    extra['seal:${site.id}'] = true;
    if (site.id == hephaestusVow.id && extra['pinnedVow'] == site.id) {
      pinVow(null);
    }
    if (extra['lead'] == site.id) extra.remove('lead');
    gainIngredient(site.ingredient, 1);
    if (site.id == 'olympus') gain('divine', 1);
    message =
        'Sello $sealsFound/${legends.length} · Plano de ${site.formula.name} · ${site.prize} +1';
    gainXp(10);
  }
}
