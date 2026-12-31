part of 'hud.dart';

final _groups = [
  (
    label: 'Torres',
    icon: Icons.castle_outlined,
    types: ['archer', 'catapult', 'divine', 'void', 'poison'],
  ),
  (label: 'Muros', icon: Icons.fence, types: ['wall', 'gate']),
  (
    label: 'Trampas',
    icon: Icons.warning_amber,
    types: ['spikes', 'bomb', 'frost', 'gas'],
  ),
  (
    label: 'Producción',
    icon: Icons.agriculture,
    types: ['sawmill', 'quarry', 'mine', 'garden', 'prism'],
  ),
  (
    label: 'Aldea',
    icon: Icons.grid_view_rounded,
    types: villagePlans.keys.toList(growable: false),
  ),
];

const _materials = <String, String>{
  'wood': 'Madera',
  'stone': 'Piedra',
  'iron': 'Hierro',
  'gold': 'Oro',
  'herb': 'Hierbas',
  'crystal': 'Cristales',
  'divine': 'Esencia',
  'void': 'Fragmentos',
};

class _Price extends StatelessWidget {
  const _Price(this.cost, this.stock);
  final Map<String, int> cost, stock;
  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final item in cost.entries) ...[
          ResourceArt(item.key, size: 19),
          const SizedBox(width: 3),
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: Text(
              '${_materials[item.key]}  ${stock[item.key] ?? 0}/${item.value}',
              style: hudLetter(
                13,
                (stock[item.key] ?? 0) < item.value ? hudRose : hudCyan,
                true,
              ),
            ),
          ),
        ],
      ],
    ),
  );
}

extension _HudPanels on _GameHudState {
  Widget _buildingThumb(String kind, {int level = 1, double size = 34}) =>
      ExcludeSemantics(
        child: SizedBox.square(
          dimension: size,
          child: scene.buildingPortrait(kind, level: level),
        ),
      );

  Widget _construction() {
    final moving = scene.relocating;
    if (moving != null) {
      final tile = scene.pending;
      final valid =
          tile != null &&
          sim.canRelocate(moving, tile.dx.round(), tile.dy.round());
      return Center(
        child: SizedBox(
          width: 605,
          child: HudTablet(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            Row(
              children: [
                _buildingThumb(moving.type, level: moving.level),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${buildingNames[moving.type]!} · Nv. ${moving.level}',
                        style: hudTitle(16),
                      ),
                      Text(
                        tile == null
                            ? 'Arrastra el mapa y toca el destino.'
                            : valid
                            ? 'Conservas la vida y las mejoras.'
                            : 'Elige otra casilla libre y explorada.',
                        style: hudLetter(
                          12,
                          tile != null && !valid ? hudRose : hudCream,
                        ),
                      ),
                    ],
                  ),
                ),
                HudAction('Cancelar', Icons.close, () => _toolMode(null)),
                HudAction(
                  'Confirmar traslado',
                  Icons.check,
                  valid ? _place : null,
                  emphasis: valid,
                ),
              ],
            ),
          ),
        ),
      );
    }
    final types = _groups[_category].types.where(
      (type) =>
          sim.day >= (villagePlans[type]?.day ?? (type == 'prism' ? 3 : 1)),
    );
    final tile = scene.pending;
    final tool = _tool!;
    final issue = tile == null
        ? null
        : sim.buildIssue(tool, tile.dx.round(), tile.dy.round());
    final returnToHero =
        _firstDefensePlaced && tile == null && !sim.outingHidden;
    final guidePlacement =
        tile != null && sim.showPreparation && sim.prepStep == PrepStep.defense;
    final caption = switch (tile) {
      null when returnToHero => 'Primera defensa lista',
      null =>
        villagePlans[tool]?.benefit ??
            '${buildingNames[tool]} · Disponible / coste',
      _
          when salvageStone.containsKey(
            sim.feature(tile.dx.round(), tile.dy.round()),
          ) =>
        'Cubre las ruinas · Tócalas sin el plano para recuperar piedra',
      _ when guidePlacement =>
        '${buildingNames[tool]} · Pulsa Colocar para confirmar',
      _ => '${buildingNames[tool]} · Terreno válido',
    };
    final close = HudAction(
      'Cerrar construcción',
      Icons.close,
      () => _toolMode(null),
      tooltip: true,
      height: 42,
    );
    return Center(
      child: SizedBox(
        width: 642,
        child: HudTablet(
          padding: const EdgeInsets.all(4),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_paletteOpen) ...[
                Row(
                  children: [
                    for (int i = 0; i < _groups.length; i++)
                      Expanded(
                        child: HudAction(
                          _groups[i].label,
                          _groups[i].icon,
                          () {
                            _category = i;
                            _toolMode(_groups[i].types.first);
                          },
                          selected: i == _category,
                          height: 35,
                        ),
                      ),
                    close,
                  ],
                ),
                Row(
                  children: [
                    for (final t in types)
                      Expanded(
                        child: HudAction.illustrated(
                          buildingNames[t]!,
                          _buildingThumb(t, size: 30),
                          () => _toolMode(t),
                          selected: t == _tool,
                          emphasis: t == _tool,
                          height: 38,
                        ),
                      ),
                  ],
                ),
              ],
              Row(
                children: [
                  if (_paletteOpen)
                    HudAction(
                      'Plegar planos',
                      Icons.expand_more,
                      _togglePlans,
                      tooltip: true,
                      height: 40,
                    )
                  else
                    HudAction.illustrated(
                      'Planos',
                      _buildingThumb(tool),
                      _togglePlans,
                    ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            issue ?? caption,
                            style: hudLetter(
                              11,
                              issue != null
                                  ? hudRose
                                  : tile == null
                                  ? hudMuted
                                  : hudCyan,
                              true,
                            ),
                          ),
                        ),
                        if (returnToHero)
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              '${buildingNames[tool]} en posición',
                              style: hudLetter(14, hudGold, true),
                            ),
                          )
                        else
                          _Price(sim.cost(tool), sim.resources),
                      ],
                    ),
                  ),
                  if (returnToHero)
                    HudAction(
                      'Volver al héroe',
                      Icons.my_location,
                      () => _toolMode(null),
                      emphasis: true,
                    )
                  else if (tile == null)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 10,
                        horizontal: 7,
                      ),
                      child: SizedBox(
                        width: 211,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'Arrastra el mapa · Toca para elegir',
                            style: hudLetter(13, hudCream, true),
                          ),
                        ),
                      ),
                    )
                  else
                    HudAction(
                      'Colocar',
                      Icons.check,
                      issue == null ? _place : null,
                      height: 42,
                      emphasis: issue == null,
                    ),
                  if (!_paletteOpen) close,
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _outputSummary(Structure s) {
    final report = sim.production(s);
    final worker = sim.workerAt(s);
    final missing = worker == null ? null : sim.missingShiftNeed(worker);
    final last = s.lastBatch;
    final status = [
      if (worker != null) worker.title,
      if (missing != null) missing,
      if (report.pause != null)
        report.pause!
      else ...[
        report.bonus == 0
            ? 'Producción base'
            : '+${report.bonus} % de velocidad',
        '${report.product} en ${report.remaining.ceil()} s de día',
      ],
      if (last != null)
        'Última entrega · +${last.amount} ${report.product.toLowerCase()}',
    ];
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        status.join('  ·  '),
        style: hudLetter(
          13,
          report.pause == null && missing == null ? hudCyan : hudGold,
        ),
      ),
    );
  }

  Widget _structure(Structure s) {
    final max = s.type == 'altar' ? 10 : 5;
    final name = buildingNames[s.type]!;
    final upgradeDay = sim.upgradeDay(s);
    final fusionDay = s.tower ? sim.fusionDay(s) : 0;
    final canUpgrade = s.level < max && sim.day >= upgradeDay;
    final extra = s.blessing.isNotEmpty ? ' · ${s.blessing}' : '';
    return Center(
      child: SizedBox(
        width: 635,
        child: HudTablet(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  _buildingThumb(s.type, level: s.level),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '$name · Nv. ${s.level}$extra',
                          style: hudTitle(17),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 120, child: HudMeter(s.hp, s.maxHp, hudCyan)),
                  const SizedBox(width: 6),
                  Text(
                    '${s.hp.ceil()} / ${s.maxHp.ceil()}',
                    style: hudLetter(12),
                  ),
                  if (s.type == 'altar')
                    HudAction.illustrated(
                      'Progreso',
                      const Sigil('wreath', size: 24),
                      () => _panel('city'),
                      height: 38,
                    )
                  else if (workplaces.containsKey(s.type))
                    HudAction(
                      s.type == 'barracks'
                          ? 'Guardia'
                          : s.worker == null
                          ? 'Asignar'
                          : 'Puesto',
                      s.type == 'barracks'
                          ? Icons.shield_outlined
                          : Icons.person_outline,
                      () => _panel('settlement', post: s),
                      height: 38,
                    )
                  else if (s.type == 'house')
                    HudAction(
                      'Refugio',
                      Icons.grid_view_rounded,
                      () => _panel('settlement'),
                      tooltip: true,
                      height: 36,
                    ),
                  const SizedBox(width: 10),
                  HudAction(
                    'Cerrar estructura',
                    Icons.close,
                    () => _toolMode(null),
                    tooltip: true,
                    height: 36,
                  ),
                ],
              ),
              if (s.factory) _outputSummary(s),
              if (s.factory && sim.workshops > 0)
                Text(
                  'Talleres · −${sim.cityWearReduction} % de desgaste por lote',
                  style: hudLetter(12, hudCyan),
                ),
              if ((s.type == 'wall' || s.type == 'gate') && sim.bastions > 0)
                Text(
                  'Baluartes · −${sim.cityWallReduction} % de daño recibido',
                  style: hudLetter(12, hudCyan),
                ),
              if (s.level < max || s.hp < s.maxHp || s.wear > 0)
                Padding(
                  padding: const EdgeInsets.only(bottom: 5),
                  child: Row(
                    children: [
                      if (s.level < max) ...[
                        Text('Mejora  ', style: hudLetter(12, hudMuted)),
                        Expanded(
                          child: _Price(sim.upgradeCost(s), sim.resources),
                        ),
                      ],
                      if (s.hp < s.maxHp || s.wear > 0) ...[
                        Text('Reparación  ', style: hudLetter(12, hudMuted)),
                        Expanded(
                          child: _Price(sim.repairCost(s), sim.resources),
                        ),
                      ],
                    ],
                  ),
                ),
              Row(
                children: [
                  Expanded(
                    child: HudAction(
                      s.level >= max
                          ? 'Nivel máximo'
                          : canUpgrade
                          ? 'Mejorar'
                          : 'Mejora · Día $upgradeDay',
                      canUpgrade ? Icons.upgrade : Icons.lock_outline,
                      canUpgrade ? () => _improve(s) : null,
                      emphasis: canUpgrade,
                    ),
                  ),
                  Expanded(
                    child: HudAction(
                      'Reparar',
                      Icons.build_outlined,
                      s.hp < s.maxHp || s.wear > 0 ? () => sim.repair(s) : null,
                    ),
                  ),
                  if (s.type == 'altar')
                    Expanded(
                      child: HudAction.illustrated(
                        'Regular llama',
                        const Sigil('flame', size: 26),
                        () => _panel('flame'),
                      ),
                    ),
                  if (s.type == 'altar' &&
                      (sim.marbleCarried || sim.fulfilled(marbleVow)))
                    Expanded(
                      child: HudAction.illustrated(
                        sim.marbleCarried ? 'Ojo de Mármol' : 'Ver vetas',
                        const Sigil('ritual', size: 24),
                        () => _panel(sim.marbleCarried ? 'marble' : 'survey'),
                        emphasis: sim.canOfferMarble,
                      ),
                    ),
                  if (s.tower && (s.level < max || s.blessing != 'Quimera'))
                    Expanded(
                      child: HudAction(
                        sim.day < fusionDay
                            ? 'Fusión · Día $fusionDay'
                            : 'Fusionar',
                        sim.day < fusionDay
                            ? Icons.lock_outline
                            : Icons.auto_awesome,
                        sim.day < fusionDay ? null : () => _show(_Sheet.fuse),
                      ),
                    ),
                  if (s.type != 'altar')
                    Expanded(
                      child: HudAction(
                        'Reubicar',
                        Icons.open_with,
                        () => _toolMode(s.type, moving: s),
                      ),
                    ),
                  if (s.type != 'altar')
                    Expanded(
                      child: HudAction(
                        'Desmontar',
                        Icons.undo,
                        () => _show(_Sheet.dismantle),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _overlay(double w, double h) {
    final sheet = _sheet!;
    final title = switch (sheet) {
      _Sheet.commands => 'Menú de campaña',
      _Sheet.help => 'Cómo jugar',
      _Sheet.night => 'Adelantar la noche',
      _Sheet.home => sim.inDungeon ? 'Salir de la sala' : 'Volver al altar',
      _Sheet.dismantle => 'Desmontar estructura',
      _Sheet.fuse => 'Fusionar torres',
    };
    final content = switch (sheet) {
      _Sheet.commands => _commands(),
      _Sheet.help => _guide(),
      _Sheet.night => _confirm(
        'Noche ${sim.day} · ${sim.forecast} · Llama ${sim.flameLevel}\n${sim.omenHint} La producción se detendrá hasta el alba.',
        'Iniciar la noche',
        sim.skipDay,
      ),
      _Sheet.home => _confirm(
        sim.inDungeon
            ? 'Volverás a la entrada y el mundo exterior seguirá su curso.'
            : 'El viaje cuesta 5 cristales mágicos. Tienes ${sim.resources['crystal'] ?? 0}.',
        sim.inDungeon ? 'Salir ahora' : 'Teletransportarme',
        sim.returnHome,
      ),
      _Sheet.dismantle => _confirm(
        'Retirarás la estructura y recuperarás parte de los materiales.',
        'Desmontar',
        () {
          final s = _selection;
          if (s != null && sim.structures.contains(s)) sim.dismantle(s);
          _toolMode(null);
        },
      ),
      _Sheet.fuse => _fusionPreview(),
    };
    return Stack(
      fit: StackFit.expand,
      children: [
        GestureDetector(
          onTap: () => _show(null),
          behavior: HitTestBehavior.opaque,
          child: const ColoredBox(color: Color(0x9B010615)),
        ),
        Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: h - 14,
              maxWidth: math.min(w - 20, sheet == _Sheet.commands ? 608 : 548),
            ),
            child: HudTablet(
              background: hudInk,
              highlight: true,
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 11),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      if (sheet == _Sheet.help)
                        HudAction(
                          'Atrás',
                          Icons.arrow_back,
                          () => _show(_Sheet.commands),
                          tooltip: true,
                        ),
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(title, style: hudTitle(22)),
                          ),
                        ),
                      ),
                      if (sheet == _Sheet.commands) ...[
                        HudAction(
                          'Cómo jugar',
                          Icons.help_outline,
                          () => _show(_Sheet.help),
                        ),
                        HudAction(
                          'Pausa y guardado',
                          Icons.pause,
                          () => _panel('pause'),
                        ),
                      ],
                      HudAction(
                        'Cerrar',
                        Icons.close,
                        () => _show(null),
                        tooltip: true,
                      ),
                    ],
                  ),
                  const Divider(height: 10, color: Color(0x885F7144)),
                  Flexible(child: SingleChildScrollView(child: content)),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _fusionPreview() {
    final base = _selection;
    final plan = base == null ? null : sim.fusionPlan(base);
    if (base == null || plan == null) {
      return Column(
        children: [
          Text(
            'Falta una combinación compatible. Coloca otra torre del mismo tipo y nivel a 5 casillas o menos. También hay combinaciones secretas entre torres distintas.',
            textAlign: TextAlign.center,
            style: hudLetter(15),
          ),
          const SizedBox(height: 12),
          HudAction('Entendido', Icons.check, () => _show(null)),
        ],
      );
    }
    final result = plan.blessing.isEmpty
        ? 'Subirás ${buildingNames[base.type]} al nivel ${base.level + 1}.'
        : 'Descubrirás una fusión especial para ${buildingNames[base.type]}.';
    return Column(
      children: [
        for (final tower in plan.consume)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildingThumb(tower.type, level: tower.level, size: 40),
              const SizedBox(width: 8),
              Text(
                '${buildingNames[tower.type]} · Nv. ${tower.level} · (${tower.x}, ${tower.y})',
                style: hudLetter(15, hudGold, true),
              ),
            ],
          ),
        _confirm(
          '$result Perderás ${plan.consume.length == 1 ? 'la torre indicada' : 'las dos torres indicadas'} de forma permanente.',
          'Fusionar',
          () => _improve(base, fusion: true),
        ),
      ],
    );
  }

  Widget _commands() {
    const groups = [
      (
        'GUARDIÁN',
        Venue.forge,
        [
          ('hero', 'Atributos', 'helmet'),
          ('equipment', 'Equipo', 'bag'),
          ('skills', 'Habilidades', 'star'),
          ('pets', 'Compañeros', 'paw'),
        ],
      ),
      (
        'ALDEA',
        Venue.market,
        [
          ('settlement', 'Refugio', 'temple'),
          ('trade', 'Comercio', 'market'),
          ('forge', 'Forja', 'tools'),
          ('alchemy', 'Alquimia', 'heart'),
        ],
      ),
      (
        'AVENTURA',
        Venue.world,
        [
          ('map', 'Mapa', 'map'),
          ('discovery', 'Leyendas', 'scroll'),
          ('journal', 'Diario', 'book'),
          ('goals', 'Objetivos', 'wreath'),
        ],
      ),
      (
        'PODERES',
        Venue.spells,
        [
          ('spells', 'Hechizos', 'library'),
          ('runes', 'Runas', 'shield'),
          ('flame', 'Llama', 'flame'),
          ('rituals', 'Sacrificios', 'ritual'),
        ],
      ),
    ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (int i = 0; i < 8; i += 4)
          Row(
            children: [
              for (final key in _materials.keys.skip(i).take(4))
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 3,
                      vertical: 2,
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ResourceArt(key, size: 21),
                          const SizedBox(width: 5),
                          Text(
                            '${_materials[key]}  ${sim.resources[key] ?? 0}',
                            style: hudLetter(13, hudCream, true),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        const SizedBox(height: 6),
        Row(
          children: [
            for (final group in groups)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        height: 34,
                        child: IllustratedPanel(
                          group.$2,
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Padding(
                              padding: const EdgeInsets.only(left: 8),
                              child: Text(
                                group.$1,
                                style: hudLetter(10, hudCream, true).copyWith(
                                  letterSpacing: 1.1,
                                  shadows: const [Shadow(blurRadius: 3)],
                                ),
                              ),
                            ),
                          ),
                          banner: true,
                        ),
                      ),
                      for (final panel in group.$3)
                        Semantics(
                          button: true,
                          child: Material(
                            type: MaterialType.transparency,
                            child: InkWell(
                              onTap: () => _panel(panel.$1),
                              child: Container(
                                height: 36,
                                padding: const EdgeInsets.only(
                                  left: 6,
                                  right: 4,
                                ),
                                decoration: const BoxDecoration(
                                  color: Color(0x4408182e),
                                  border: Border(
                                    bottom: BorderSide(
                                      color: Color(0x405890b1),
                                    ),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    panel.$1 == 'alchemy'
                                        ? const SkillArt('Poción', size: 24)
                                        : Sigil(panel.$3, size: 24),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          panel.$2,
                                          style: hudLetter(13, hudCream, true),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _guide() {
    const lines = [
      (
        'Ataca',
        'Pulsa la espada para cada golpe. Toca a un rival para marcarlo. Mantén Cargar y suelta para un golpe fuerte. Desliza desde el escudo para esquivar o pulsa justo antes del impacto para contraatacar.',
      ),
      (
        'Explora',
        'Toca el suelo o usa el joystick. Toca un recurso para recogerlo. Separa dos dedos para acercar la cámara.',
      ),
      (
        'Defiende',
        'Pulsa Construir y elige un plano. Arrastra el mapa con un dedo y acerca con dos. Toca terreno explorado y pulsa Colocar. Puedes repetir o cambiar de plano. La mira vuelve al héroe y el altar centra tu fortaleza.',
      ),
      (
        'Poderes',
        'El libro muestra tus hechizos durante la exploración. Al acercarse enemigos aparecen solos. Usa el frasco junto al escudo para beber y el de los atajos para preparar pociones. Combina Escarcha con Pira para duplicar el daño de fuego.',
      ),
      (
        'Refugio',
        'En Objetivos encontrarás pistas y recompensas opcionales. Resuelve Leyendas para obtener recetas, acoge supervivientes en Refugio y toca el altar para regular el riesgo de la siguiente noche.',
      ),
      (
        'Sobrevive',
        'El altar te devuelve la vida. Si cae, pierdes la campaña. La flecha junto a la mochila despliega los atajos de Compañeros, Alquimia, Comercio y regreso al altar. La luna junto al reloj adelanta la noche.',
      ),
      (
        'Teclado',
        'WASD o flechas para moverte · J atacar · K cargar · Mayús esquivar · 1–4 poderes · Espacio bloqueo · Q poción · B construir · I equipo · C compañeros · T comercio · M mapa · F velocidad · Esc pausa',
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final line in lines)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '${line.$1}  ',
                    style: hudLetter(14, hudGold, true),
                  ),
                  TextSpan(text: line.$2, style: hudLetter(14)),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _confirm(String text, String label, VoidCallback run) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(text, style: hudLetter(16), textAlign: TextAlign.center),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: HudAction('Cancelar', Icons.close, () => _show(null)),
            ),
            Expanded(
              child: HudAction(label, Icons.check, () {
                _show(null);
                run();
              }, emphasis: true),
            ),
          ],
        ),
      ],
    ),
  );
}

class _Choices extends StatelessWidget {
  const _Choices({required this.sim, required this.choose});
  final Simulation sim;
  final ValueChanged<int> choose;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xBA020615),
    child: Center(
      child: SizedBox(
        width: 620,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              sim.choosingSkill
                  ? 'NIVEL ${sim.level} ALCANZADO   ·   DÍA ${sim.day}'
                  : 'DÍA ${sim.day}   ·   NIVEL ${sim.level}',
              style: hudLetter(13, hudGold, true),
            ),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(sim.choiceTitle, style: hudTitle(26, hudCream)),
            ),
            if (sim.choosingDawn &&
                sim.day == 2 &&
                !sim.outingHidden &&
                sim.dawnTrip != null)
              Padding(
                padding: const EdgeInsets.only(top: 5),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'Primera expedición · ${sim.dawnTrip!.title}',
                    style: hudLetter(14, hudCyan, true),
                  ),
                ),
              ),
            const SizedBox(height: 15),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (int i = 0; i < sim.choices.length; i++)
                  Flexible(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: _choice(sim.choices[i], i),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    ),
  );

  Widget _choice(String label, int i) {
    final parts = label.split(' · ');
    final branch = sim.choosingSkill && parts.length == 3 ? parts[1] : '';
    final rank = branch.isEmpty ? null : sim.skillRank(parts.first) + 1;
    final icon = branch.isNotEmpty
        ? SkillArt(parts.first, size: 62)
        : switch (label.split(' ').first) {
            'Reparar' ||
            'Reciclar' ||
            'Restaurar' ||
            'Desmontar' => const Sigil('tools', size: 62),
            'Honrar' || 'Defender' => const Sigil('wreath', size: 62),
            'Dejar' ||
            'Rodear' ||
            'Pasar' ||
            'Escuchar' ||
            'Alejarse' => const Sigil('map', size: 62),
            'Apagar' || 'Curarlo' => const ResourceArt('herb', size: 62),
            'Evacuar' => const ResourceArt('wood', size: 62),
            'Provisiones' => const ResourceArt('wood', size: 62),
            'Hierro' => const ResourceArt('iron', size: 62),
            'Cristales' => const ResourceArt('crystal', size: 62),
            'Llama' => const Sigil('altar', size: 62),
            'Oro' => const ResourceArt('gold', size: 62),
            _ => Sigil(i == 0 ? 'heart' : 'flame', size: 62),
          };
    final color = switch (branch) {
      'Divinidad' => hudGold,
      'Corrupción' => hudTwilight,
      'Hechicero' => hudCyan,
      'Guerrero' => hudRose,
      'Domador' => const Color(0xFFBCD782),
      _ => hudGold,
    };
    return Semantics(
      button: true,
      label: rank == null ? label : '$label · Rango $rank',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: () => choose(i),
        behavior: HitTestBehavior.opaque,
        child: HudTablet(
          padding: const EdgeInsets.all(12),
          highlight: true,
          background: hudInk,
          SizedBox(
            width: 198,
            height: 160,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (rank == null)
                  icon
                else
                  _SkillReward(
                    key: ValueKey((label, rank)),
                    branch: branch,
                    icon: icon,
                    color: color,
                  ),
                const SizedBox(height: 7),
                if (branch.isNotEmpty)
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '${branch.toUpperCase()}   ·   RANGO $rank',
                      style: hudLetter(11, color, true),
                    ),
                  ),
                const SizedBox(height: 3),
                Flexible(
                  child: Text(
                    parts.first,
                    style: hudTitle(18, hudCream),
                    textAlign: TextAlign.center,
                  ),
                ),
                if (parts.length > 1) ...[
                  const SizedBox(height: 6),
                  Flexible(
                    child: Text(
                      parts.last,
                      style: hudLetter(14, hudMuted),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Only the art animates. The choices are tappable and remain in place.
class _SkillReward extends StatelessWidget {
  const _SkillReward({
    super.key,
    required this.branch,
    required this.icon,
    required this.color,
  });
  final String branch;
  final Widget icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final venue = switch (branch) {
      'Guerrero' => Venue.forge,
      'Hechicero' => Venue.spells,
      'Ingeniero' => Venue.runes,
      'Divinidad' => Venue.flame,
      'Corrupción' => Venue.eclipse,
      _ => Venue.world,
    };
    return SizedBox(
      height: 64,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(5),
        child: Stack(
          fit: StackFit.expand,
          children: [
            venue.illustration(),
            ColoredBox(color: hudInk.withAlpha(112)),
            TweenAnimationBuilder<double>(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 600),
              tween: Tween(begin: 0, end: 1),
              builder: (_, t, child) {
                final glow = math.sin(t * math.pi);
                return DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      radius: 1.2,
                      colors: [
                        color.withAlpha(105 + (glow * 116).round()),
                        hudInk.withAlpha(0),
                      ],
                    ),
                  ),
                  child: Transform.scale(scale: .90 + glow * .14, child: child),
                );
              },
              child: Center(child: icon),
            ),
          ],
        ),
      ),
    );
  }
}
