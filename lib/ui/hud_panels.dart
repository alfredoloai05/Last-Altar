part of 'hud.dart';

const _groups = [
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
];

const _blueprints = <String, (String, IconData)>{
  'altar': ('Último altar', Icons.local_fire_department),
  'archer': ('Arqueros', Icons.north_east),
  'catapult': ('Catapulta', Icons.track_changes),
  'divine': ('Divina', Icons.wb_sunny_outlined),
  'void': ('Vacío', Icons.blur_circular),
  'poison': ('Venenosa', Icons.science_outlined),
  'wall': ('Muralla', Icons.fence),
  'gate': ('Puerta', Icons.meeting_room_outlined),
  'spikes': ('Pinchos', Icons.grass),
  'bomb': ('Explosivos', Icons.flare),
  'frost': ('Escarcha', Icons.ac_unit),
  'gas': ('Gas', Icons.cloud_outlined),
  'sawmill': ('Aserradero', Icons.forest_outlined),
  'quarry': ('Cantera', Icons.landscape_outlined),
  'mine': ('Mina', Icons.hardware),
  'garden': ('Huerto', Icons.spa_outlined),
  'prism': ('Prisma', Icons.diamond_outlined),
};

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
        for (final item in cost.entries)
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
    ),
  );
}

extension _HudPanels on _GameHudState {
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
                const Icon(Icons.open_with, color: hudGold, size: 23),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${_blueprints[moving.type]!.$1} · Nv. ${moving.level}',
                        style: hudTitle(16),
                      ),
                      Text(
                        tile == null
                            ? 'Toca una casilla para mover sin coste.'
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
      (type) => type != 'prism' || sim.day >= 3,
    );
    return Center(
      child: SizedBox(
        width: 642,
        child: HudTablet(
          padding: const EdgeInsets.all(4),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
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
                  HudAction(
                    'Cerrar construcción',
                    Icons.close,
                    () => _toolMode(null),
                    tooltip: true,
                    height: 36,
                  ),
                ],
              ),
              Row(
                children: [
                  for (final t in types)
                    Expanded(
                      child: HudAction(
                        _blueprints[t]!.$1,
                        _blueprints[t]!.$2,
                        () => _toolMode(t),
                        emphasis: t == _tool,
                        height: 38,
                      ),
                    ),
                ],
              ),
              Row(
                children: [
                  const SizedBox(width: 6),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Disponible / coste',
                          style: hudLetter(10, hudMuted),
                        ),
                        _Price(sim.cost(_tool!), sim.resources),
                      ],
                    ),
                  ),
                  if (scene.pending == null)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 10,
                        horizontal: 7,
                      ),
                      child: Text(
                        'Toca una casilla libre',
                        style: hudLetter(13, hudCream, true),
                      ),
                    )
                  else
                    HudAction(
                      'Colocar',
                      Icons.check,
                      _place,
                      height: 37,
                      emphasis: true,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _structure(Structure s) {
    final max = s.type == 'altar' ? 10 : 5;
    final info = _blueprints[s.type]!;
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
                  Icon(info.$2, color: hudGold, size: 20),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '${info.$1} · Nv. ${s.level}$extra',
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
                      s.level < max ? 'Mejorar' : 'Nivel máximo',
                      Icons.upgrade,
                      s.level < max ? () => sim.upgrade(s) : null,
                      emphasis: s.level < max,
                    ),
                  ),
                  Expanded(
                    child: HudAction(
                      'Reparar',
                      Icons.build_outlined,
                      s.hp < s.maxHp || s.wear > 0 ? () => sim.repair(s) : null,
                    ),
                  ),
                  if (s.tower && (s.level < max || s.blessing != 'Quimera'))
                    Expanded(
                      child: HudAction(
                        'Fusionar',
                        Icons.auto_awesome,
                        () => _show(_Sheet.fuse),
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
      _Sheet.commands => 'Guardián del altar',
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
        'Los edificios dejarán de producir y comenzará la invasión de la noche ${sim.day}.',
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
      _Sheet.fuse => _confirm(
        'La fusión consume otra torre del mismo tipo y nivel o combina tres torres distintas cercanas. La operación es irreversible.',
        'Fusionar',
        () {
          final s = _selection;
          if (s != null && sim.structures.contains(s)) sim.fuse(s);
        },
      ),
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
              maxHeight: h - 20,
              maxWidth: math.min(w - 20, 548),
            ),
            child: HudTablet(
              background: hudInk,
              highlight: true,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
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
                      Expanded(child: Text(title, style: hudTitle(22))),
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

  Widget _commands() {
    const panels = [
      ('hero', 'Personaje', Icons.person_outline),
      ('map', 'Mapa', Icons.map_outlined),
      ('pets', 'Compañeros', Icons.pets),
      ('trade', 'Comercio', Icons.storefront_outlined),
      ('rituals', 'Sacrificios', Icons.local_fire_department_outlined),
      ('journal', 'Diario', Icons.menu_book),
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
                      vertical: 4,
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '${_materials[key]}  ${sim.resources[key] ?? 0}',
                        style: hudLetter(13, hudCream, true),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        const SizedBox(height: 6),
        for (int i = 0; i < 6; i += 3)
          Row(
            children: [
              for (final panel in panels.skip(i).take(3))
                Expanded(
                  child: HudAction(panel.$2, panel.$3, () => _panel(panel.$1)),
                ),
            ],
          ),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: HudAction(
                'Cómo jugar',
                Icons.help_outline,
                () => _show(_Sheet.help),
              ),
            ),
            Expanded(
              child: HudAction(
                'Pausa y guardado',
                Icons.pause,
                () => _panel('pause'),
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
        'Explora',
        'Toca el suelo o usa el joystick. Toca un recurso para recogerlo. Separa dos dedos para acercar la cámara.',
      ),
      (
        'Defiende',
        'Pulsa Construir, elige una estructura y toca una casilla. Confirma con Colocar. Toca el edificio para repararlo, mejorarlo, reubicarlo o desmontarlo.',
      ),
      (
        'Combate',
        'El ataque básico es automático. Usa Corte, Rayo y Bálsamo. El daño directo y tus bajas cargan Tempestad. El escudo bloquea y el frasco recupera vida.',
      ),
      (
        'Sobrevive',
        'El altar te devuelve la vida. Si cae, pierdes la campaña. Usa el retrato para equiparte y el minimapa para orientarte.',
      ),
      (
        'Teclado',
        'WASD o flechas para moverte · 1–4 poderes · Espacio bloqueo · Q poción · B construir · I personaje · M mapa · F velocidad · Esc pausa',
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
  const _Choices({
    required this.title,
    required this.options,
    required this.level,
    required this.day,
    required this.choose,
  });
  final String title;
  final List<String> options;
  final int level, day;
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
              'DÍA $day   ·   NIVEL $level',
              style: hudLetter(13, hudGold, true),
            ),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(title, style: hudTitle(26, hudCream)),
            ),
            const SizedBox(height: 15),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (int i = 0; i < options.length; i++)
                  Flexible(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: _choice(options[i], i),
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
    final branch = parts.length == 3 ? parts[1] : '';
    final icon = switch (branch) {
      'Guerrero' => Icons.shield_outlined,
      'Hechicero' => Icons.bolt,
      'Ingeniero' => Icons.construction,
      'Divinidad' => Icons.wb_sunny_outlined,
      'Corrupción' => Icons.blur_circular,
      'Domador' => Icons.pets,
      _ => switch (label.split(' ').first) {
        'Provisiones' => Icons.forest_outlined,
        'Hierro' => Icons.hardware,
        'Cristales' => Icons.diamond_outlined,
        'Llama' => Icons.local_fire_department,
        'Oro' => Icons.toll,
        _ => i == 0 ? Icons.favorite_outline : Icons.restore,
      },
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
      label: label,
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
                CustomPaint(
                  painter: _Emblem(color),
                  child: SizedBox.square(
                    dimension: 55,
                    child: Icon(icon, color: color, size: 31),
                  ),
                ),
                const SizedBox(height: 7),
                if (branch.isNotEmpty)
                  Text(branch.toUpperCase(), style: hudLetter(11, color, true)),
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
