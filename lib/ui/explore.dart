import 'dart:math' as math;

import 'package:material_ui/material_ui.dart' hide Simulation;
import 'package:last_altar/game/simulation.dart';
import 'package:last_altar/render/scene.dart' show petPortrait;

import 'hud_kit.dart';
import 'companion_care.dart';

part 'companions.dart';

/// Both views read the same paused campaign. Travel starts only after closing.
class ExplorePanel extends StatefulWidget {
  const ExplorePanel({
    super.key,
    required this.sim,
    required this.pets,
    required this.close,
  });

  final Simulation sim;
  final bool pets;
  final VoidCallback close;
  @override
  State<ExplorePanel> createState() => _ExplorePanelState();
}

class _ExplorePanelState extends State<ExplorePanel> {
  late bool pets = widget.pets;
  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xC4040818),
    child: SafeArea(
      minimum: const EdgeInsets.all(6),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1050, maxHeight: 650),
          child: HudTablet(
            highlight: true,
            background: hudInk,
            padding: const EdgeInsets.all(10),
            Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            pets
                                ? 'Compañeros'
                                : widget.sim.inDungeon
                                ? 'Mapa de la sala'
                                : 'Mapa del mundo',
                            style: hudTitle(26),
                          ),
                        ),
                      ),
                    ),
                    HudAction(
                      pets ? 'Mapa' : 'Compañeros',
                      pets ? Icons.map_outlined : Icons.pets,
                      () => setState(() => pets = !pets),
                    ),
                    HudAction(
                      'Cerrar',
                      Icons.close,
                      widget.close,
                      tooltip: true,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Expanded(
                  child: pets
                      ? _Companions(widget.sim, widget.close)
                      : _WorldMap(widget.sim, widget.close),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

const _terrain = {
  'grass': ('Pradera', Color(0xFF495F44)),
  'forest': ('Bosque', Color(0xFF304D40)),
  'marble': ('Mármol', Color(0xFF868173)),
  'ash': ('Ceniza', Color(0xFF754B40)),
  'hades': ('Inframundo', Color(0xFF30515C)),
  'void': ('Vacío', Color(0xFF573965)),
  'water': ('Agua', Color(0xFF213969)),
  'rock': ('Acantilado', Color(0xFF404555)),
  'road': ('Camino', Color(0xFFAB8853)),
  'dungeon': ('Mazmorra', Color(0xFF4D4F63)),
};
const _pins = {
  'wood': ('Madera', Icons.park, Color(0xFF9ECD67)),
  'herb': ('Hierbas', Icons.spa, Color(0xFF80EAAB)),
  'stone': ('Piedra', Icons.landscape, Color(0xFFC9D0D8)),
  'iron': ('Hierro', Icons.hardware, Color(0xFFF4AC8A)),
  'crystal': ('Cristal', Icons.diamond, hudCyan),
  'chest': ('Cofre', Icons.inventory_2, hudGold),
  'shrine': ('Santuario', Icons.pets, hudCyan),
  'village': ('Aldea', Icons.home_work, hudCream),
  'dungeon': ('Mazmorra', Icons.fort, hudRose),
  'rift': ('Portal', Icons.blur_circular, hudTwilight),
  'exit': ('Salida', Icons.logout, hudCyan),
  'altar': ('Último altar', Icons.local_fire_department, hudGold),
  'building': ('Estructura', Icons.castle, hudGold),
};

class _WorldMap extends StatefulWidget {
  const _WorldMap(this.sim, this.close);
  final Simulation sim;
  final VoidCallback close;
  @override
  State<_WorldMap> createState() => _WorldMapState();
}

class _WorldMapState extends State<_WorldMap> {
  Simulation get sim => widget.sim;
  Offset get player => Offset(sim.x, sim.y);
  late Offset center = player;
  double zoom = 15;
  double firstZoom = 15;
  Offset? pin;

  void _select(Offset pos) {
    final t = Offset(pos.dx.roundToDouble(), pos.dy.roundToDouble());
    if (!sim.revealed(t.dx.toInt(), t.dy.toInt())) return;
    setState(() => pin = t);
  }

  void _zoom(double scale) => setState(() => zoom = scale.clamp(6, 42));

  @override
  Widget build(BuildContext context) {
    final selected = pin;
    final x = selected?.dx.round() ?? sim.x.round();
    final y = selected?.dy.round() ?? sim.y.round();
    final buildings = <(int, int), String>{
      if (!sim.inDungeon)
        for (final s in sim.structures)
          (s.x, s.y): s.type == 'altar' ? 'altar' : 'building',
    };
    final tag = buildings[(x, y)] ?? sim.feature(x, y);
    final land = sim.terrain(x, y);
    final blocked = land == 'rock' || land == 'water' || tag == 'altar';
    final far = selected != null && (selected - player).distance > 80;
    final label = _pins[tag]?.$1 ?? _terrain[land]?.$1 ?? 'Terreno';
    return Row(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, c) {
              final origin = c.biggest.center(Offset.zero);
              return ClipRect(
                child: GestureDetector(
                  key: const ValueKey('world-map'),
                  behavior: HitTestBehavior.opaque,
                  onTapUp: (e) =>
                      _select(center + (e.localPosition - origin) / zoom),
                  onScaleStart: (_) => firstZoom = zoom,
                  onScaleUpdate: (d) {
                    final underFinger =
                        center +
                        (d.localFocalPoint - origin - d.focalPointDelta) / zoom;
                    setState(() {
                      zoom = (firstZoom * d.scale).clamp(6, 42);
                      center =
                          underFinger - (d.localFocalPoint - origin) / zoom;
                    });
                  },
                  child: CustomPaint(
                    size: c.biggest,
                    painter: _AtlasMap(sim, center, zoom, selected, buildings),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 192,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: HudAction(
                        'Centrar',
                        Icons.my_location,
                        () => setState(() {
                          center = player;
                          pin = null;
                        }),
                      ),
                    ),
                    HudAction(
                      'Alejar',
                      Icons.remove,
                      () => _zoom(zoom / 1.3),
                      tooltip: true,
                    ),
                    HudAction(
                      'Acercar',
                      Icons.add,
                      () => _zoom(zoom * 1.3),
                      tooltip: true,
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Text('$label  ·  $x, $y', style: hudLetter(14, hudCream, true)),
                const SizedBox(height: 4),
                if (selected == null)
                  Text(
                    'Desliza el mapa y elige una casilla explorada.',
                    style: hudLetter(13, hudMuted),
                  )
                else if (far || blocked)
                  Text(
                    far ? 'Destino a más de 80 pasos.' : 'Casilla ocupada.',
                    style: hudLetter(13, hudRose),
                  )
                else
                  HudAction('Ir hasta aquí', Icons.near_me_outlined, () {
                    sim.target(selected.dx, selected.dy);
                    widget.close();
                  }, emphasis: true),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 10,
                  runSpacing: 5,
                  children: [
                    for (final id
                        in sim.inDungeon
                            ? ['chest', 'rift', 'exit']
                            : [
                                'altar',
                                'shrine',
                                'village',
                                'chest',
                                'rift',
                                'dungeon',
                              ])
                      SizedBox(
                        width: 91,
                        child: Row(
                          children: [
                            Icon(_pins[id]!.$2, size: 15, color: _pins[id]!.$3),
                            const SizedBox(width: 3),
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  _pins[id]!.$1,
                                  style: hudLetter(12),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text('Tú y tus aliados', style: hudLetter(12, hudCyan)),
                Text('Enemigos', style: hudLetter(12, hudRose)),
                if (!sim.inDungeon)
                  HudAction(
                    'Ver el altar',
                    Icons.temple_buddhist,
                    () => setState(() {
                      center = Offset.zero;
                      pin = Offset.zero;
                    }),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _AtlasMap extends CustomPainter {
  _AtlasMap(this.sim, this.center, this.zoom, this.selected, this.buildings);
  final Simulation sim;
  final Offset center;
  final double zoom;
  final Offset? selected;
  final Map<(int, int), String> buildings;

  @override
  bool shouldRepaint(_AtlasMap old) =>
      old.center != center ||
      old.zoom != zoom ||
      old.selected != selected ||
      old.sim != sim;

  @override
  void paint(Canvas c, Size size) {
    final origin = size.center(Offset.zero);
    Offset at(num x, num y) =>
        origin + (Offset(x.toDouble(), y.toDouble()) - center) * zoom;
    final p = Paint()..isAntiAlias = false;
    c.drawRect(Offset.zero & size, p..color = const Color(0xFF060C1B));
    final halfWidth = size.width / (2 * zoom);
    final halfHeight = size.height / (2 * zoom);
    final marks = <(Offset, String)>[];
    for (
      int x = (center.dx - halfWidth).floor();
      x <= (center.dx + halfWidth).ceil();
      x++
    ) {
      for (
        int y = (center.dy - halfHeight).floor();
        y <= (center.dy + halfHeight).ceil();
        y++
      ) {
        if (!sim.revealed(x, y) ||
            sim.inDungeon && (x.abs() > 5 || y.abs() > 5))
          continue;
        final pos = at(x, y);
        p.color = _terrain[sim.terrain(x, y)]?.$2 ?? hudInk;
        c.drawRect(
          Rect.fromCenter(center: pos, width: zoom + .3, height: zoom + .3),
          p,
        );
        final kind = buildings[(x, y)] ?? sim.feature(x, y);
        if (_pins.containsKey(kind)) marks.add((pos, kind));
      }
    }
    p.isAntiAlias = true;
    final symbols = <String, TextPainter>{};
    for (final (pos, kind) in marks) {
      final info = _pins[kind]!;
      final landmark = !const {
        'wood',
        'herb',
        'stone',
        'iron',
        'crystal',
        'building',
      }.contains(kind);
      if (!landmark && zoom < 12) {
        c.drawCircle(pos, zoom * .18, p..color = info.$3);
        continue;
      }
      final icon = symbols.putIfAbsent(
        kind,
        () => TextPainter(
          text: TextSpan(
            text: String.fromCharCode(info.$2.codePoint),
            style: TextStyle(
              fontSize: landmark ? zoom.clamp(13, 23) : zoom * .78,
              fontFamily: info.$2.fontFamily,
              color: info.$3,
              height: 1,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout(),
      );
      if (landmark) c.drawCircle(pos, icon.width * .64, p..color = hudInk);
      icon.paint(c, pos - icon.size.center(Offset.zero));
    }
    for (final icon in symbols.values) {
      icon.dispose();
    }
    for (final u in sim.units) {
      if (!sim.revealed(u.x.round(), u.y.round())) continue;
      final pos = at(u.x, u.y);
      c.drawCircle(
        pos,
        u.boss ? 6 : 3,
        p..color = u.friendly ? hudCyan : hudRose,
      );
    }
    final hero = at(sim.x, sim.y);
    c.drawCircle(hero, 6, p..color = hudInk);
    c.drawCircle(hero, 4, p..color = hudCyan);
    if (selected != null) {
      final target = at(selected!.dx, selected!.dy);
      c.drawLine(
        hero,
        target,
        p
          ..color = hudGold
          ..strokeWidth = 1.5,
      );
      c.drawCircle(
        target,
        math.max(8, zoom * .65),
        p
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }
}
