part of 'simulation.dart';

/// Outdoor time is based on day/phaseLeft, never on elapsed wall time.
/// The village and archive codes share the terrain ledger with harvested
/// cells. They survive the journal rolling over without growing extra.
const _villageFree = -1;
const _archiveLit = -2;
const regionMemoryLimit = 12;
const _seasonDays = 5;

enum Season {
  spring('Primavera', 'Bosques y praderas', 'dew'),
  summer('Verano', 'Ceniza', 'ember'),
  autumn('Otoño', 'Mármol', 'shard'),
  winter('Invierno', 'Inframundo y Vacío', 'ichor');

  const Season(this.title, this.region, this.reagent);
  final String title, region, reagent;

  bool native(String land) => switch (this) {
    spring => land == 'grass' || land == 'forest',
    summer => land == 'ash',
    autumn => land == 'marble',
    winter => land == 'hades' || land == 'void',
  };
}

typedef FieldMemory = ({int day, Cell cell, String note});

extension RegionalLife on Simulation {
  Season get season =>
      Season.values[((day - 1) ~/ _seasonDays) % Season.values.length];
  int get seasonDay => (day - 1) % _seasonDays + 1;

  String get seasonalHint {
    if (extra['seasonGift'] == day) return 'Ya recogiste el don de hoy.';
    final destination = switch (season) {
      Season.spring => 'Tala en el bosque o recoge hierbas en la pradera',
      Season.summer => 'Extrae hierro en Ceniza',
      Season.autumn => 'Extrae piedra en Mármol',
      Season.winter => 'Extrae hierro en el Inframundo o cristal en el Vacío',
    };
    return '$destination a más de 18 pasos del altar. Una vez al día recibes ${ingredientNames[season.reagent]} ×1.';
  }

  /// The ring is a navigation aid only. Once-only changes live in _used.
  Iterable<FieldMemory> get regionMemories sync* {
    if (inDungeon) return;
    for (final row in (extra['regionLog'] as List? ?? const []).reversed) {
      if (row case [int d, int i, int j, String note]) {
        if (revealed(i, j)) yield (day: d, cell: (i, j), note: note);
      }
    }
  }

  void _remember(Cell c, String note) {
    final log = (extra['regionLog'] ??= <dynamic>[]) as List;
    log.removeWhere((row) => row[1] == c.$1 && row[2] == c.$2);
    log.add([day, c.$1, c.$2, note]);
    if (log.length > regionMemoryLimit)
      log.removeRange(0, log.length - regionMemoryLimit);
  }

  void _regionalHarvest(Cell p, List<String> gifts) {
    final land = terrain(p.$1, p.$2);
    if (season.native(land) && extra['seasonGift'] != day) {
      extra['seasonGift'] = day;
      gainIngredient(season.reagent, 1);
      gifts.add('${season.title} · ${ingredientNames[season.reagent]} +1');
      _remember(p, 'Don de ${season.title.toLowerCase()}');
    }
    if (extra['archiveGift'] == day) return;
    // No full scan of campaign history. Only the 7-tile neighbourhood can
    // contribute, and overlapping beacons never multiply the prize.
    for (int i = -7; i <= 7; i++) {
      for (int j = -7; j <= 7; j++) {
        if (i * i + j * j > 49 || _used[(p.$1 + i, p.$2 + j)] != _archiveLit)
          continue;
        extra['archiveGift'] = day;
        gain('crystal', 1);
        gifts.add('Faro · Cristal +1');
        return;
      }
    }
  }

  // A tree can burn on exactly one summer day per year. Distant trees
  // use this closed form instead of a background simulation. Rare events
  // never touch the opening area, mineral veins or constructed buildings.
  String _treeStage(Cell c, String land) {
    if (_worldRevision < 5 ||
        math.max(c.$1.abs(), c.$2.abs()) <= 18 ||
        !const {'grass', 'forest', 'ash'}.contains(land))
      return 'wood';
    const year = _seasonDays * 4;
    final today = (day - 1) % year;
    if (today < _seasonDays || today >= 2 * _seasonDays + 2) return 'wood';
    final roll = hashCell(c.$1, c.$2, seed + 1523 + (day - 1) ~/ year);
    if (roll % 6 != 0) return 'wood';
    final age = today - (_seasonDays + (roll ~/ 6) % _seasonDays);
    return switch (age) {
      0 => 'wildfire',
      1 || 2 => 'regrowth',
      _ => 'wood',
    };
  }

  bool freedVillage(int i, int j) =>
      !inDungeon && _used[(i, j)] == _villageFree;
  bool invadedVillage(int i, int j) =>
      !inDungeon &&
      _worldRevision >= 5 &&
      day >= 3 &&
      math.max(i.abs(), j.abs()) > 14 &&
      !freedVillage(i, j) &&
      hashCell(i, j, seed + 253).isEven &&
      _world.tile(i, j).feature == 'village';

  bool pilgrimAt(int i, int j) =>
      !inDungeon &&
      !night &&
      _worldRevision >= 5 &&
      day >= 3 &&
      math.max(i.abs(), j.abs()) > 14 &&
      extra['pilgrimDay'] != day &&
      (freedVillage(i, j) || !invadedVillage(i, j)) &&
      _world.tile(i, j).feature == 'village' &&
      hashCell(i, j, seed + day + 355) % 3 == 0;

  String? fieldHint(int i, int j) {
    if (inDungeon || !revealed(i, j)) return null;
    return switch (feature(i, j)) {
      'archive' =>
        '¿Quién levantó estas columnas antes de los dioses? Lleva 6 piedras y 1 cristal o recupera el metal.',
      'beacon' =>
        'Faro restaurado. La primera cosecha de una especialidad a 7 pasos o menos da 1 cristal al día entre todos los faros.',
      'wildfire' =>
        'Apaga el árbol para salvar madera o recoge brasas. Si lo dejas, rebrotará.',
      'regrowth' => 'El incendio se apagó. El árbol está rebrotando.',
      'village' when invadedVillage(i, j) =>
        'La aldea pide auxilio. De día puedes luchar, abrir una salida o seguir hacia el mercado.',
      'village' when pilgrimAt(i, j) =>
        'Un viajero busca refugio. Visita la aldea para escuchar su oferta.',
      'village' when freedVillage(i, j) =>
        'Aldea liberada. Su gente recuerda tu ayuda.',
      _ => null,
    };
  }

  void _visitVillage(Cell c) {
    extra['village'] = (extra['village'] ?? 0) + 1;
    if (night) {
      message = 'Aldea de los exiliados · el mercado abre al amanecer.';
    } else if (invadedVillage(c.$1, c.$2)) {
      notifyAction(
        'El mercado sigue abierto. Aún hay gente atrapada.',
        NoticeAction.trade,
      );
    } else {
      final visitor = _discoverRefugee(c);
      notifyAction(
        visitor == null
            ? 'Aldea de los exiliados'
            : '${visitor.title} te espera en Refugio',
        NoticeAction.trade,
      );
    }
  }

  bool _inspectRegion(Cell p, String kind) {
    if (kind == 'regrowth' || kind == 'beacon') {
      message = fieldHint(p.$1, p.$2) ?? 'Territorio explorado.';
      return true;
    }
    if (kind == 'village') {
      if (night || threatened || showingBoss || respawn > 0) return false;
      if (invadedVillage(p.$1, p.$2)) {
        kind = 'raid';
      } else if (pilgrimAt(p.$1, p.$2)) {
        kind = 'pilgrim';
      } else {
        return false;
      }
    }
    switch (kind) {
      case 'raid':
        choiceTitle = 'Dos saqueadores cercan la aldea';
        choices = [
          'Defender · Derrota a los dos y gana 6 de oro',
          'Evacuar · 6 de madera y 2 hierbas',
          'Pasar al mercado · Volver después',
        ];
      case 'archive':
        choiceTitle = 'Faro de la ciudad anterior al Olimpo';
        choices = [
          'Restaurar · 6 piedras y 1 cristal',
          'Desmontar · Recupera 4 hierros',
          'Dejar intacto · Volver después',
        ];
      case 'wildfire':
        choiceTitle = 'El fuego alcanza la copa';
        choices = [
          weather.wet
              ? 'Apagar bajo la lluvia · Salva 5 de madera'
              : 'Apagar · 1 hierba por 5 de madera',
          'Recoger una brasa · El árbol rebrotará',
          'Alejarse · El bosque se recuperará',
        ];
      case 'pilgrim':
        choiceTitle = 'Un viajero lleva tu rostro en una moneda';
        choices = [
          'Curarlo · 2 hierbas por 1 polvo astral',
          'Escuchar su pista · Conservar hierbas',
          'Pasar al mercado · Volver después',
        ];
      default:
        return false;
    }
    _halt();
    dismissNotice();
    _prompt = kind;
    return true;
  }

  void _resolveRegion(String kind, int index) {
    final i = x.round(), j = y.round(), p = (i, j);
    if (_locked || inDungeon || showingBoss || !revealed(i, j)) return;
    if (kind == 'raid' || kind == 'pilgrim') {
      if (night || threatened || feature(i, j) != 'village') return;
      if (index == 2) {
        _visitVillage(p);
        return;
      }
      if (kind == 'raid' && invadedVillage(i, j)) {
        if (index == 0) {
          _startRescue(p);
        } else if (_pay({'wood': 6, 'herb': 2})) {
          _freeVillage(p, fought: false);
        }
      } else if (kind == 'pilgrim' && pilgrimAt(i, j)) {
        if (index == 0) {
          if (!_pay({'herb': 2})) return;
          gainIngredient('shard', 1);
          _remember(p, 'La moneda del peregrino');
          message = 'El viajero se desvanece · Polvo astral +1';
        } else {
          // A lead is not a reveal. Always point to a real, unsolved site.
          final site = legends.values
              .where((l) => !legendSolved(l.id) && legendSite(l.id) != null)
              .firstOrNull;
          if (site != null) {
            _legendNotice(site);
          } else {
            message =
                'Dice el viajero que los faros rotos se alzan a más de 22 pasos del altar.';
          }
          _remember(p, 'Pista del peregrino');
        }
        extra['pilgrimDay'] = day;
      }
      return;
    }
    if (index == 2 || feature(i, j) != kind) return;
    if (kind == 'archive') {
      if (index == 0) {
        if (!_pay({'stone': 6, 'crystal': 1})) return;
        _used[p] = _archiveLit;
        _remember(p, 'Faro restaurado');
        message =
            'Se enciende el faro · Extrae la especialidad local a 7 pasos o menos.';
      } else {
        _used[p] = 0x7fffffff;
        gain('iron', 4);
        _remember(p, 'Faro desmontado');
        message = 'Hierro +4 · El faro desapareció.';
      }
    } else if (kind == 'wildfire') {
      if (index == 0) {
        if (!weather.wet && !_pay({'herb': 1})) return;
        gain('wood', 5);
        _remember(p, 'Incendio apagado');
        message = 'Madera salvada +5 · El árbol volverá en tres días.';
      } else {
        gainIngredient('ember', 1);
        _remember(p, 'Brasas del bosque');
        message = 'Brasa +1 · El árbol volverá en tres días.';
      }
      _used[p] = day + 3;
    }
  }

  void _startRescue(Cell p) {
    // The two attackers are optional wilderness guardians. Both must be
    // reachable before committing the encounter or reserving any reward.
    final cells = <Cell>{};
    if (!units.any((u) => u.guardian && u.hp > 0) && units.length <= 998) {
      for (int i = 0; i < 2; i++) {
        final path = nearestPath(
          p,
          (c) => _known.contains(c) && !_blocked(c),
          (c) => !cells.contains(c) && dist2(c.$1, c.$2, p.$1, p.$2) >= 9,
          budget: 60,
        );
        if (path.isNotEmpty) cells.add(path.last);
      }
    }
    if (cells.length < 2) {
      message = 'Despeja el camino o termina el combate antes de defender.';
      return;
    }
    extra['villageDefense'] = [p.$1, p.$2, 2];
    for (final (index, c) in cells.indexed) {
      _spawn(
          index == 0 ? 'skeleton' : 'archer',
          c.$1.toDouble(),
          c.$2.toDouble(),
          rank: day,
        )
        ..guardian = true
        ..order = 'rescue:${p.$1},${p.$2}';
    }
    _reindex();
    message = 'Defiende la aldea · Derrota a los dos saqueadores.';
  }

  void _rescueVictory(Unit u) {
    if (inDungeon) return;
    if (extra['villageDefense'] case [int i, int j, int count]) {
      if (u.order != 'rescue:$i,$j' || !invadedVillage(i, j)) return;
      if (count > 1) {
        extra['villageDefense'] = [i, j, count - 1];
        message = 'Queda un saqueador.';
        return;
      }
      _freeVillage((i, j), fought: true);
    }
  }

  void _freeVillage(Cell p, {required bool fought}) {
    extra.remove('villageDefense');
    _used[p] = _villageFree;
    extra['village'] = (extra['village'] ?? 0) + 1;
    if (fought) gain('gold', 6);
    final visitor = _discoverRefugee(p);
    _remember(p, fought ? 'Aldea defendida' : 'Aldea evacuada');
    recordMilestone('Salvaste a la gente de la aldea de ${p.$1}, ${p.$2}.');
    if (visitor != null) {
      notifyAction(
        'Aldea a salvo · ${visitor.title} te espera en Refugio',
        NoticeAction.settlement,
        resident: visitor,
      );
    } else {
      message = 'Aldea a salvo · El camino vuelve a estar abierto.';
    }
  }
}
