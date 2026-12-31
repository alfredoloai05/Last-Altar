import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flame/flame.dart' show Flame;
import 'package:material_ui/material_ui.dart' hide Simulation;
import 'package:last_altar/game/navigation.dart' show Cell, findPath;
import 'package:last_altar/game/simulation.dart';
import 'package:last_altar/game/world.dart' show hashCell;
import 'package:last_altar/render/scene.dart'
    show fortressPins, guardMarkers, petPortrait, paintWaysidePin;

import 'companion_care.dart';
import 'forge_progress.dart';
import 'hud_kit.dart';
import 'relics.dart';
import 'visions.dart';
import 'vow_actions.dart';

part 'companions.dart';
part 'legends.dart';

/// Both views read the same paused campaign. Travel starts only after closing.
class ExplorePanel extends StatefulWidget {
  const ExplorePanel({
    super.key,
    required this.sim,
    required this.pets,
    this.discoveries = false,
    this.survey = false,
    this.initialLegend,
    this.initialBuilding,
    this.open,
    required this.close,
  });

  final Simulation sim;
  final bool pets, discoveries, survey;
  final String? initialLegend;
  final Structure? initialBuilding;
  final ValueChanged<String>? open;
  final VoidCallback close;
  @override
  State<ExplorePanel> createState() => _ExplorePanelState();
}

class _ExplorePanelState extends State<ExplorePanel> {
  late bool pets = widget.pets;
  late bool discoveries = widget.discoveries && !widget.sim.inDungeon;
  late String? selectedLegend = widget.initialLegend;

  // Closing a lookup takes the player back to the district. An explicit
  // travel or combat order must resume the world instead of pausing it there.
  void _resumeWorld() {
    if (widget.initialBuilding != null && widget.open != null) {
      widget.open!('play');
    } else {
      widget.close();
    }
  }

  void _openGoalPanel(String route) {
    // The app may already be on the 'pets' page with the map tab selected.
    // Switch siblings locally instead of pushing the same stateful panel.
    if (route == 'pets') {
      setState(() {
        pets = true;
        discoveries = false;
      });
    } else if (route == 'hephaestus') {
      showLegends(route);
    } else if (route == 'discovery') {
      showLegends();
    } else {
      widget.open?.call(route);
    }
  }

  void showLegends([String? id]) => setState(() {
    selectedLegend = id;
    discoveries = true;
  });
  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xBE040818),
    child: SafeArea(
      minimum: const EdgeInsets.all(6),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1050, maxHeight: 650),
          child: HudTablet(
            highlight: true,
            background: hudInk,
            padding: const EdgeInsets.fromLTRB(10, 6, 10, 10),
            Column(
              children: [
                Row(
                  children: [
                    pets
                        ? SizedBox.square(
                            dimension: 40,
                            child: petPortrait('wolf', widget.sim.affinity),
                          )
                        : Sigil(discoveries ? 'wreath' : 'map', size: 35),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            pets
                                ? 'Compañeros'
                                : discoveries
                                ? 'Leyendas · ${widget.sim.sealsFound}/${legends.length}'
                                : widget.sim.inDungeon
                                ? 'Mapa de la sala'
                                : 'Mapa del mundo',
                            style: hudTitle(26),
                          ),
                        ),
                      ),
                    ),
                    if (!pets && !discoveries && !widget.sim.inDungeon)
                      HudAction.illustrated(
                        'Leyendas',
                        const Sigil('wreath', size: 25),
                        () => showLegends(),
                      ),
                    HudAction.illustrated(
                      pets || discoveries ? 'Mapa' : 'Compañeros',
                      pets || discoveries
                          ? Sigil('map', size: 25)
                          : SizedBox.square(
                              dimension: 27,
                              child: petPortrait('wolf', widget.sim.affinity),
                            ),
                      () => setState(() {
                        pets = !pets && !discoveries;
                        discoveries = false;
                      }),
                    ),
                    const SizedBox(width: 6),
                    HudAction(
                      'Cerrar',
                      Icons.close,
                      widget.close,
                      tooltip: true,
                    ),
                  ],
                ),
                const Divider(height: 11, color: Color(0x596D819E)),
                Expanded(
                  child: pets
                      ? _Companions(widget.sim, _resumeWorld)
                      : discoveries
                      ? _Legends(
                          widget.sim,
                          selectedLegend,
                          _resumeWorld,
                          () => setState(() {}),
                          widget.open,
                        )
                      : _WorldMap(
                          widget.sim,
                          _resumeWorld,
                          showLegends,
                          widget.open == null ? null : _openGoalPanel,
                          widget.survey,
                          widget.initialBuilding,
                        ),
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
  'grass': ('Pradera', Color(0xFF5F8B59)),
  'forest': ('Bosque', Color(0xFF3C7354)),
  'marble': ('Mármol', Color(0xFFCEB88A)),
  'ash': ('Ceniza', Color(0xFF985649)),
  'hades': ('Inframundo', Color(0xFF305967)),
  'void': ('Vacío', Color(0xFF644278)),
  'water': ('Agua', Color(0xFF146882)),
  'rock': ('Acantilado', Color(0xFF665F64)),
  'road': ('Camino', Color(0xFF9A8657)),
  'dungeon': ('Mazmorra', Color(0xFF494C62)),
};

// Each marker samples a single illustration already loaded by the game.
// Map, legend and selected destination share the same symbol.
const _pins = {
  'wood': ('Madera', 0, Rect.fromLTRB(0, 15, 359, 361), Color(0xFFB5D57E)),
  'herb': (
    'Hierbas',
    0,
    Rect.fromLTRB(1101, 400, 1440, 678),
    Color(0xFF80EAAB),
  ),
  'stone': ('Piedra', 0, Rect.fromLTRB(0, 384, 352, 676), Color(0xFFC9D0D8)),
  'ruin': ('Escombros', 1, Rect.fromLTRB(751, 98, 1070, 347), hudCream),
  'stela': ('Columna rota', 1, Rect.fromLTRB(439, 0, 653, 359), hudCream),
  'portico': ('Pórtico en ruinas', 1, Rect.fromLTRB(27, 0, 337, 351), hudCream),
  'iron': ('Hierro', 0, Rect.fromLTRB(373, 399, 721, 674), Color(0xFFF4AC8A)),
  'crystal': ('Cristal', 0, Rect.fromLTRB(743, 379, 1073, 675), hudCyan),
  'chest': ('Cofre', 1, Rect.fromLTRB(0, 402, 358, 693), hudGold),
  'shrine': ('Santuario', 1, Rect.fromLTRB(384, 367, 680, 709), hudCyan),
  'village': ('Aldea', 1, Rect.fromLTRB(1087, 362, 1448, 694), hudCream),
  'raid': ('Asedio', 1, Rect.fromLTRB(1087, 362, 1448, 694), hudRose),
  'archive': ('Faro caído', 1, Rect.fromLTRB(27, 0, 337, 351), hudGold),
  'beacon': ('Faro encendido', 1, Rect.fromLTRB(735, 725, 1065, 1075), hudCyan),
  'wildfire': ('Incendio', 1, Rect.fromLTRB(1166, 0, 1373, 357), hudRose),
  'regrowth': ('Rebrote', 0, Rect.fromLTRB(722, 752, 1081, 1031), hudCyan),
  'dungeon': ('Mazmorra', 1, Rect.fromLTRB(723, 367, 1084, 707), hudRose),
  'rift': ('Portal', 1, Rect.fromLTRB(30, 722, 318, 1077), hudTwilight),
  'exit': ('Salida', 1, Rect.fromLTRB(365, 720, 700, 1084), hudCyan),
  'altar': ('Último altar', 2, Rect.fromLTRB(808, 0, 1237, 409), hudGold),
  'memorial': ('Hoplita', 1, Rect.zero, hudGold),
  'ford': ('Puente roto', 1, Rect.zero, hudCyan),
  'legend': ('Leyenda', 1, Rect.fromLTRB(27, 0, 337, 351), hudTwilight),
  'building': ('Estructura', 1, Rect.fromLTRB(735, 725, 1065, 1075), hudGold),
};

const _outdoors = [
  'altar',
  'shrine',
  'village',
  'chest',
  'rift',
  'dungeon',
  'legend',
  'memorial',
  'ford',
  'raid',
  'wildfire',
  'archive',
  'beacon',
];
const _indoors = ['chest', 'rift', 'exit'];

typedef _StructurePins = Map<(String, int), CustomPainter>;
typedef _AtlasArt = (List<ui.Image>, _StructurePins);

class _WorldMap extends StatefulWidget {
  const _WorldMap(
    this.sim,
    this.close,
    this.showLegend,
    this.open,
    this.survey,
    this.initialBuilding,
  );
  final Structure? initialBuilding;
  final bool survey;
  final ValueChanged<String>? open;
  final ValueChanged<String> showLegend;
  final Simulation sim;
  final VoidCallback close;
  @override
  State<_WorldMap> createState() => _WorldMapState();
}

class _WorldMapState extends State<_WorldMap> {
  Simulation get sim => widget.sim;
  Offset get player => Offset(sim.x, sim.y);
  late Offset center = player;
  late double zoom = sim.inDungeon ? 21 : 15;
  double firstZoom = 15;
  Offset? pin;
  List<Cell> route = const [];
  late final sheets = (
    Flame.images.loadAll(['wilds.webp', 'relics.webp', 'altars.webp']),
    fortressPins(sim),
  ).wait;
  late final buildings = <(int, int), Structure>{
    if (!sim.inDungeon)
      for (final s in sim.structures)
        if (s.hp > 0) (s.x, s.y): s,
  };

  // The map pauses the simulation. Reuse its preview during pan and pinch.
  VowTrail? trail;
  bool tracking = false;
  bool fieldOpen = false;

  @override
  void initState() {
    super.initState();
    final focus = widget.initialBuilding;
    if (focus != null &&
        buildings[(focus.x, focus.y)] == focus &&
        sim.revealed(focus.x, focus.y)) {
      // Looking up a post neither changes the tracked vow nor moves the hero.
      pin = center = Offset(focus.x.toDouble(), focus.y.toDouble());
      zoom = 26;
      return;
    }
    if (widget.survey && !sim.inDungeon && sim.marbleVeins.isNotEmpty) {
      center = Offset.zero;
      zoom = 7;
      return;
    }
    if (sim.pinnedVow != null) _focusGoal();
  }

  void _focusGoal() {
    tracking = true;
    final next = sim.planVowTrail();
    trail = next;
    route = next?.steps ?? const [];
    if (next == null) {
      center = player;
      pin = null;
      return;
    }
    final (x, y) = next.end;
    final destination = Offset(x.toDouble(), y.toDouble());
    pin = destination;
    final delta = destination - player;
    final span = math.max(delta.dx.abs(), delta.dy.abs());
    zoom = (154 / (span + 2)).clamp(6.0, 15.0);
    center = span > 24 ? destination : (player + destination) / 2;
  }

  bool _blocked(Cell cell) {
    final (x, y) = cell;
    if (!_known(sim, x, y)) return true;
    final land = sim.terrain(x, y);
    final structure = buildings[cell];
    return land == 'rock' ||
        land == 'water' ||
        structure != null && !structure.trap && structure.type != 'gate';
  }

  void _select(Offset pos) {
    final x = pos.dx.round(), y = pos.dy.round();
    if (!_known(sim, x, y)) return;
    if (trail?.end == (x, y)) {
      setState(_focusGoal);
      return;
    }
    final t = Offset(x.toDouble(), y.toDouble());
    // Preview a route through revealed cells only. The simulation retains
    // responsibility for actual movement when the player confirms.
    setState(() {
      tracking = false;
      fieldOpen = false;
      pin = t;
      route = (player - t).distance > 80
          ? const []
          : findPath((player.dx.round(), player.dy.round()), (x, y), _blocked);
    });
  }

  void _zoom(double scale) => setState(() => zoom = scale.clamp(6, 42));

  @override
  Widget build(BuildContext context) => FutureBuilder<_AtlasArt>(
    future: sheets,
    builder: (_, data) => LayoutBuilder(
      builder: (context, box) {
        final wide = box.maxWidth >= 740;
        final compact = box.maxHeight < 300;
        final altar = HudAction.illustrated(
          'Ver el altar',
          const Sigil('altar', size: 26),
          () => setState(() {
            tracking = false;
            center = Offset.zero;
            pin = Offset.zero;
            route = const [];
          }),
          tooltip: compact,
          height: compact ? 38 : 42,
        );
        return Row(
          children: [
            Expanded(child: _map(data.data?.$1, data.data?.$2)),
            SizedBox(width: wide ? 14 : 8),
            SizedBox(
              width: wide ? 232 : 193,
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: HudAction(
                          'Centrar',
                          Icons.my_location,
                          () => setState(() {
                            tracking = false;
                            center = player;
                            pin = null;
                            route = const [];
                          }),
                          height: compact ? 38 : 42,
                        ),
                      ),
                      if (!sim.inDungeon && compact) altar,
                      HudAction(
                        'Alejar',
                        Icons.remove,
                        zoom > 6 ? () => _zoom(zoom / 1.3) : null,
                        tooltip: true,
                        height: compact ? 38 : 42,
                      ),
                      HudAction(
                        'Acercar',
                        Icons.add,
                        zoom < 42 ? () => _zoom(zoom * 1.3) : null,
                        tooltip: true,
                        height: compact ? 38 : 42,
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Expanded(
                    child: _legend(data.data?.$1, data.data?.$2, compact),
                  ),
                  if (!sim.inDungeon && !compact)
                    SizedBox(width: double.infinity, child: altar),
                ],
              ),
            ),
          ],
        );
      },
    ),
  );

  Widget _map(List<ui.Image>? art, _StructurePins? pins) => LayoutBuilder(
    builder: (context, c) {
      final origin = c.biggest.center(Offset.zero);
      return ClipRect(
        child: GestureDetector(
          key: const ValueKey('world-map'),
          behavior: HitTestBehavior.opaque,
          onTapUp: (e) => _select(center + (e.localPosition - origin) / zoom),
          onScaleStart: (_) => firstZoom = zoom,
          onScaleUpdate: (d) {
            final underFinger =
                center +
                (d.localFocalPoint - origin - d.focalPointDelta) / zoom;
            setState(() {
              zoom = (firstZoom * d.scale).clamp(6, 42);
              center = underFinger - (d.localFocalPoint - origin) / zoom;
            });
          },
          child: RepaintBoundary(
            child: CustomPaint(
              size: c.biggest,
              painter: _AtlasMap(
                sim,
                center,
                zoom,
                pin,
                route,
                buildings,
                art,
                pins,
              ),
            ),
          ),
        ),
      );
    },
  );

  Widget _trackedGoal(Vow v) {
    final plan = trail;
    final (label, routeName) = sim.vowAction(v);
    final zone = sim.vowZone(v);
    final open = widget.open;
    String where = zone;
    if (plan != null) {
      final (x, y) = plan.end;
      final site = sim.inDungeon ? null : sim.legendAt(x, y);
      final kind = sim.feature(x, y);
      final location = plan.frontier
          ? 'Borde de la niebla'
          : plan.waypoint
          ? (sim.marbleCarried ? 'Tramo al altar' : 'Tramo a la cantera')
          : sim.isQuarry(x, y)
          ? 'Cantera de Mármol'
          : site?.title ?? _pins[kind]?.$1 ?? zone;
      final steps = plan.steps.length;
      where = sim.x.round() == x && sim.y.round() == y
          ? '$location · Aquí'
          : '$location · $steps ${steps == 1 ? 'paso' : 'pasos'}';
    }
    return HudTablet(
      padding: const EdgeInsets.fromLTRB(8, 7, 8, 4),
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Sigil(v.icon, size: 24),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  sim.vowTask(v),
                  style: hudLetter(13, hudGold, true),
                ),
              ),
              const SizedBox(width: 4),
              if (sim.vowCounter(v).isNotEmpty)
                Text(sim.vowCounter(v), style: hudLetter(13, hudCream, true)),
            ],
          ),
          const SizedBox(height: 4),
          Text(where, style: hudLetter(12, hudCyan, true)),
          const SizedBox(height: 4),
          Text(
            v == hephaestusVow || v == marbleVow
                ? 'Premio · ${sim.vowPrize(v)}'
                : 'Recompensa ${sim.vowPrize(v)}',
            style: hudLetter(12),
          ),
          const SizedBox(height: 5),
          if (plan != null && plan.vow == v)
            _trailAction(plan)
          else if (sim.vowTarget(v) != null)
            Text(
              'Sin paso conocido. Explora o abre un camino.',
              style: hudLetter(12, hudRose),
            )
          else if (sim.inDungeon && !sim.earned(v))
            Text(
              v.id == 'ruins'
                  ? 'Derrota a los guardianes de la sala.'
                  : 'Retoma este objetivo al salir.',
              style: hudLetter(12, hudMuted),
            )
          else if (open != null)
            HudAction(
              routeName == 'pets' ? 'Cuidar criatura' : label,
              Icons.chevron_right,
              routeName == 'play' ? widget.close : () => open(routeName),
              emphasis: true,
            ),
          if (open != null && routeName != 'goals')
            HudAction('Ver objetivos', Icons.push_pin, () => open('goals')),
        ],
      ),
    );
  }

  Widget _trailAction(VowTrail plan) {
    final (x, y) = plan.end;
    final site = sim.inDungeon ? null : sim.legendAt(x, y);
    if (site != null && sim.atLegend(site.id)) {
      return HudAction(
        'Leer inscripción',
        Icons.menu_book,
        () => widget.showLegend(site.id),
        emphasis: true,
      );
    }
    return HudAction(
      plan.frontier ? 'Explorar el borde' : 'Seguir ruta',
      Icons.near_me_outlined,
      () {
        if (sim.followVowTrail(plan)) {
          widget.close();
        } else {
          setState(_focusGoal);
        }
      },
      emphasis: true,
    );
  }

  Widget _survey() => HudTablet(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Ojo de Mármol', style: hudLetter(14, hudGold, true)),
        const SizedBox(height: 3),
        Text('Toca una veta para localizarla.', style: hudLetter(12, hudMuted)),
        for (final (x, y) in sim.marbleVeins)
          Builder(
            builder: (_) {
              final kind = sim.feature(x, y);
              final live = kind == 'iron' || kind == 'crystal';
              return HudAction.illustrated(
                "${live ? _pins[kind]!.$1 : 'Agotada'}  ·  $x, $y",
                live
                    ? ResourceArt(kind, size: 22)
                    : const Sigil('clock', size: 22),
                () {
                  final spot = Offset(x.toDouble(), y.toDouble());
                  _select(spot);
                  setState(() {
                    center = spot;
                    zoom = 15;
                  });
                },
                height: 39,
              );
            },
          ),
      ],
    ),
  );

  Widget _legend(List<ui.Image>? art, _StructurePins? pins, bool compact) {
    final goal = sim.pinnedVow;
    final selected = pin;
    final x = selected?.dx.round() ?? sim.x.round();
    final y = selected?.dy.round() ?? sim.y.round();
    final structure = buildings[(x, y)];
    final tag = structure == null
        ? sim.feature(x, y)
        : structure.type == 'altar'
        ? 'altar'
        : 'building';
    final land = sim.terrain(x, y);
    final blocked = _blocked((x, y));
    final distance = selected == null ? 0.0 : (selected - player).distance;
    final far = distance > 80;
    final biome = _terrain[land]?.$1 ?? 'Terreno';
    final site = tag == 'legend' ? sim.legendAt(x, y) : null;
    final hint = sim.fieldHint(x, y);
    final label = tag == 'village' && sim.invadedVillage(x, y)
        ? 'Aldea sitiada'
        : structure != null
        ? buildingNames[structure.type] ?? 'Estructura'
        : sim.isQuarry(x, y)
        ? 'Cantera de Mármol'
        : site?.title ?? _pins[tag]?.$1 ?? biome;
    final portrait = structure == null
        ? null
        : pins?[(structure.type, structure.level)];
    final salvage = salvageStone[tag];
    final survey =
        !sim.inDungeon && widget.survey && sim.marbleVeins.isNotEmpty;
    final locations = sim.inDungeon ? _indoors : _outdoors;
    Widget icon(String id, double size) => SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: _Landmark(art, id)),
    );
    return SingleChildScrollView(
      key: ValueKey((selected, tracking)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (goal != null && tracking)
            _trackedGoal(goal)
          else ...[
            if (survey && selected == null)
              _survey()
            else if (goal != null)
              HudAction(
                'Volver al objetivo',
                Icons.push_pin,
                () => setState(_focusGoal),
              ),
            if (!survey || selected != null)
              HudTablet(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 6),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        if (portrait != null) ...[
                          CustomPaint(
                            painter: portrait,
                            size: const Size.square(34),
                          ),
                          const SizedBox(width: 6),
                        ] else if (_pins.containsKey(tag)) ...[
                          icon(tag, 34),
                          const SizedBox(width: 6),
                        ],
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  '$label  ·  $x, $y',
                                  style: hudLetter(14, hudGold, true),
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                selected == null
                                    ? 'Tu posición'
                                    : [
                                        _pins.containsKey(tag) ? biome : null,
                                        if (route.isNotEmpty)
                                          route.length == 1
                                              ? '1 paso'
                                              : '${route.length} pasos',
                                        if (route.isEmpty &&
                                            !_pins.containsKey(tag))
                                          'Casilla explorada',
                                      ].nonNulls.join(' · '),
                                style: hudLetter(12, hudCyan),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    if (site != null)
                      HudAction(
                        'Ver leyenda',
                        Icons.menu_book,
                        () => widget.showLegend(site.id),
                        emphasis: true,
                      )
                    else if (selected == null)
                      Text(
                        'Desliza el mapa y elige una casilla explorada.',
                        style: hudLetter(12, hudMuted),
                      )
                    else if (structure != null && tag == 'building' && blocked)
                      Text(
                        'Nivel ${structure.level} · Vida ${structure.hp.ceil()}/${structure.maxHp.ceil()}',
                        style: hudLetter(13, hudCream),
                      )
                    else if (sim.marbleVeins.contains((x, y)) &&
                        route.isEmpty &&
                        distance > 1 &&
                        !far)
                      Text(
                        'Veta revelada. Explora el terreno entre la veta y tu posición.',
                        style: hudLetter(13, hudGold),
                      )
                    else if (far || blocked)
                      Text(
                        far
                            ? 'Destino a más de 80 pasos.'
                            : blocked && structure == null
                            ? 'Terreno infranqueable.'
                            : 'Casilla ocupada.',
                        style: hudLetter(13, hudRose),
                      )
                    else
                      HudAction(
                        salvage != null
                            ? 'Despejar · +$salvage piedra'
                            : 'Ir hasta aquí',
                        Icons.near_me_outlined,
                        () {
                          sim.target(selected.dx, selected.dy);
                          widget.close();
                        },
                        emphasis: true,
                      ),
                    if (hint != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 5),
                        child: Text(hint, style: hudLetter(12, hudCream)),
                      ),
                  ],
                ),
              ),
          ],
          if (survey && selected != null)
            HudAction(
              'Todas las vetas',
              Icons.map_outlined,
              () => setState(() {
                center = Offset.zero;
                zoom = 7;
                pin = null;
                tracking = false;
                route = const [];
              }),
            ),
          if (!sim.inDungeon) ...[
            SizedBox(height: compact ? 4 : 8),
            Text(
              sim.weather.wet
                  ? '${sim.weather.label} · +1 hierba al recoger'
                  : 'Clima · ${sim.weather.label}',
              style: hudLetter(12, hudCyan),
            ),
            HudAction(
              '${sim.season.title} · ${sim.seasonDay}/5',
              fieldOpen ? Icons.expand_less : Icons.expand_more,
              () => setState(() => fieldOpen = !fieldOpen),
            ),
            if (fieldOpen) ...[
              Text(sim.seasonalHint, style: hudLetter(13, hudCream)),
              const SizedBox(height: 5),
              Text('Huellas del viaje', style: hudLetter(14, hudGold, true)),
              if (sim.regionMemories.isEmpty)
                Text(
                  'Aquí se guardan hasta $regionMemoryLimit lugares. Explora más allá de la aldea y sigue los caminos.',
                  style: hudLetter(12, hudMuted),
                ),
              for (final m in sim.regionMemories)
                HudAction(
                  'Día ${m.day} · ${m.note}',
                  Icons.place_outlined,
                  () {
                    final pos = Offset(
                      m.cell.$1.toDouble(),
                      m.cell.$2.toDouble(),
                    );
                    _select(pos);
                    setState(() {
                      fieldOpen = false;
                      center = pos;
                      zoom = 18;
                    });
                  },
                  content: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Día ${m.day} · ${m.note}',
                      style: hudLetter(12, hudCyan, true),
                    ),
                  ),
                ),
            ],
          ],
          SizedBox(height: compact ? 4 : 10),
          LayoutBuilder(
            builder: (_, box) => Wrap(
              runSpacing: compact ? 2 : 6,
              children: [
                for (final id in locations)
                  SizedBox(
                    width: box.maxWidth / 2,
                    child: Row(
                      children: [
                        icon(id, compact ? 22 : 31),
                        const SizedBox(width: 4),
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              _pins[id]!.$1,
                              style: hudLetter(compact ? 12 : 13),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(height: compact ? 4 : 10),
          Row(
            children: [
              const Icon(Icons.circle, size: 10, color: hudCyan),
              const SizedBox(width: 4),
              Text('Aliados', style: hudLetter(12, hudMuted)),
              const SizedBox(width: 12),
              Transform.rotate(
                angle: math.pi / 4,
                child: const ColoredBox(
                  color: hudRose,
                  child: SizedBox.square(dimension: 8),
                ),
              ),
              const SizedBox(width: 4),
              Flexible(child: Text('Enemigos', style: hudLetter(12, hudMuted))),
            ],
          ),
          const SizedBox(height: 6),
        ],
      ),
    );
  }
}

bool _known(Simulation sim, int x, int y) =>
    sim.inDungeon ? x.abs() <= 5 && y.abs() <= 5 : sim.revealed(x, y);

class _Landmark extends CustomPainter {
  const _Landmark(this.art, this.id);
  final List<ui.Image>? art;
  final String id;

  void stamp(Canvas canvas, Offset p, double width, Paint ink) {
    if (id == 'ford' || id == 'memorial') {
      paintWaysidePin(canvas, p, width, id);
      return;
    }
    final (_, sheet, crop, tint) = _pins[id]!;
    final images = art;
    if (images == null) {
      canvas.drawCircle(p, width * .24, ink..color = tint);
      return;
    }
    final scale = width / math.max(crop.width, crop.height);
    canvas.drawImageRect(
      images[sheet],
      crop,
      Rect.fromCenter(
        center: p,
        width: crop.width * scale,
        height: crop.height * scale,
      ),
      ink..color = Colors.white,
    );
  }

  @override
  void paint(Canvas c, Size s) => stamp(
    c,
    s.center(Offset.zero),
    s.shortestSide,
    Paint()..filterQuality = FilterQuality.medium,
  );
  @override
  bool shouldRepaint(_Landmark old) => old.id != id || old.art != art;
}

/// The chart projects the same logical grid as the tap handler. Pigment and
/// fog are seeded in world space to prevent the texture swimming on pan.
class _AtlasMap extends CustomPainter {
  _AtlasMap(
    this.sim,
    this.center,
    this.zoom,
    this.selected,
    this.route,
    this.buildings,
    this.art,
    this.pins,
  );
  final Simulation sim;
  final Offset center;
  final double zoom;
  final Offset? selected;
  final List<Cell> route;
  final Map<(int, int), Structure> buildings;
  final _StructurePins? pins;
  final List<ui.Image>? art;
  static const _ink = Color(0xff081427);
  static const _sides = [(0, -1), (1, 0), (0, 1), (-1, 0)];

  @override
  bool shouldRepaint(_AtlasMap old) =>
      old.center != center ||
      old.zoom != zoom ||
      old.route != route ||
      old.selected != selected ||
      old.sim != sim ||
      old.art != art ||
      old.pins != pins;

  @override
  void paint(Canvas c, Size size) {
    final origin = size.center(Offset.zero);
    Offset at(num x, num y) =>
        origin + (Offset(x.toDouble(), y.toDouble()) - center) * zoom;
    final p = Paint()..isAntiAlias = false;
    final water = <(int, int)>[];
    final roads = <(int, int)>[];
    final sites = <(Offset, String, bool)>[];
    final marks = sim.inDungeon ? const <Cell>[] : sim.marbleVeins;
    final details = <(Offset, String)>[];
    final structures = <(Offset, CustomPainter)>[];
    final edges = <(Offset, int)>[];
    final mapRect = Offset.zero & size;
    c.drawRect(
      mapRect,
      Paint()
        ..shader = const RadialGradient(
          radius: .85,
          colors: [Color(0xFF1A3450), Color(0xFF0A172D), Color(0xFF060C1A)],
        ).createShader(mapRect),
    );
    final cols = size.width / (zoom * 2);
    final rows = size.height / (zoom * 2);
    final x0 = (center.dx - cols).floor(), x1 = (center.dx + cols).ceil();
    final y0 = (center.dy - rows).floor(), y1 = (center.dy + rows).ceil();
    final half = zoom * .5;
    for (var x = x0; x <= x1; x++) {
      for (var y = y0; y <= y1; y++) {
        final pos = at(x, y);
        final seed = hashCell(x, y, sim.seed);
        if (!_known(sim, x, y)) {
          if (seed % 6 == 1) {
            c.drawCircle(
              pos,
              seed % 47 == 0 ? 1.4 : .65,
              p..color = const Color(0x6652718D),
            );
          }
          continue;
        }
        final land = sim.terrain(x, y);
        final color = _terrain[land]?.$2 ?? hudInk;
        final tint = seed % 2 == 0 ? Colors.black : Colors.white;
        c.drawRect(
          Rect.fromCenter(center: pos, width: zoom + .35, height: zoom + .35),
          p..color = Color.lerp(color, tint, (seed % 8) * .007)!,
        );
        if (zoom >= 11) _texture(c, p, pos, land, seed);
        for (var side = 0; side < 4; side++) {
          final (u, v) = _sides[side];
          if (!_known(sim, x + u, y + v)) edges.add((pos, side));
        }
        if (land == 'water') water.add((x, y));
        if (land == 'road') roads.add((x, y));
        final b = buildings[(x, y)];
        if (b != null && b.type != 'altar') {
          final portrait = pins?[(b.type, b.level)];
          if (portrait != null) {
            structures.add((pos, portrait));
            continue;
          }
        }
        final tag = b == null
            ? sim.feature(x, y)
            : b.type == 'altar'
            ? 'altar'
            : 'building';
        if (_pins.containsKey(tag)) {
          if (tag == 'stone' && sim.isQuarry(x, y) ||
              (tag == 'iron' || tag == 'crystal') && marks.contains((x, y))) {
            sites.add((pos, tag, false));
          } else if (tag == 'village' && sim.invadedVillage(x, y)) {
            sites.add((pos, 'raid', false));
          } else if (_outdoors.contains(tag) || tag == 'exit') {
            final solved =
                tag == 'legend' && sim.legendSolved(sim.legendAt(x, y)!.id) ||
                tag == 'village' && sim.freedVillage(x, y);
            sites.add((pos, tag, solved));
          } else {
            details.add((pos, tag));
          }
        }
      }
    }
    // The shallows sit inside known water. Never sample a biome under fog.
    for (final (x, y) in water) {
      final pos = at(x, y);
      for (final (u, v) in _sides) {
        if (!_known(sim, x + u, y + v) || sim.terrain(x + u, y + v) == 'water')
          continue;
        final normal = Offset(u.toDouble(), v.toDouble());
        final edge = pos + normal * half;
        void band(Color color, double thickness) => c.drawRect(
          Rect.fromCenter(
            center: edge - normal * (thickness * .5),
            width: u == 0 ? zoom : thickness,
            height: v == 0 ? zoom : thickness,
          ),
          p..color = color,
        );
        band(const Color(0xff2a9a9f), zoom * .37);
        band(const Color(0xff86d6be), zoom * .17);
        band(const Color(0xffe3c88e), zoom * .08);
      }
    }
    final tracks = Path();
    bool road(int x, int y) => _known(sim, x, y) && sim.terrain(x, y) == 'road';
    for (final (x, y) in roads) {
      final a = at(x, y);
      for (final (u, v) in const [..._sides, (1, 1), (-1, 1)]) {
        if (!_known(sim, x + u, y + v)) continue;
        // Join diagonal stretches but preserve the corners of crossroads.
        final diagonal = u != 0 && v != 0;
        if (diagonal && (road(x + u, y) || road(x, y + v))) continue;
        if (sim.terrain(x + u, y + v) == 'road' ||
            !diagonal && _outdoors.contains(sim.feature(x + u, y + v))) {
          final b = at(x + u, y + v);
          tracks
            ..moveTo(a.dx, a.dy)
            ..lineTo(b.dx, b.dy);
        }
      }
    }
    c.drawPath(
      tracks,
      p
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = zoom * .59
        ..color = const Color(0x9960422C),
    );
    c.drawPath(
      tracks,
      p
        ..strokeWidth = zoom * .37
        ..color = const Color(0xFFEDCF91),
    );
    p.style = PaintingStyle.fill;
    // Ink wash along the explored edge, made of short, uneven steps.
    for (final (pos, side) in edges) {
      final (u, v) = _sides[side];
      final n = Offset(u.toDouble(), v.toDouble());
      final tangent = Offset(n.dy, -n.dx);
      for (var i = 0; i < 3; i++) {
        final edge = pos + n * half + tangent * ((i - 1) * zoom / 3);
        final width = zoom / 3 + .4;
        final depth = zoom * (.32 + .13 * ((i + side) % 3));
        c.drawRect(
          Rect.fromCenter(
            center: edge - n * depth * .23,
            width: u == 0 ? width : depth,
            height: v == 0 ? width : depth,
          ),
          p..color = const Color(0x6E08152C),
        );
        c.drawRect(
          Rect.fromCenter(
            center: edge,
            width: u == 0 ? width : zoom * .20,
            height: v == 0 ? width : zoom * .20,
          ),
          p..color = const Color(0x90122239),
        );
      }
    }
    // Fine cartographic grid spans the revealed tiles and the blank page.
    final spacing = zoom < 10 ? 10 : 5;
    p
      ..color = const Color(0x264F809C)
      ..strokeWidth = .8;
    for (var x = x0; x <= x1; x++) {
      if (x % spacing != 0) continue;
      final dx = at(x, 0).dx - half;
      c.drawLine(Offset(dx, 0), Offset(dx, size.height), p);
    }
    for (var y = y0; y <= y1; y++) {
      if (y % spacing != 0) continue;
      final dy = at(0, y).dy - half;
      c.drawLine(Offset(0, dy), Offset(size.width, dy), p);
    }
    p.isAntiAlias = true;
    final brush = Paint()..filterQuality = FilterQuality.medium;
    for (final (pos, kind) in details) {
      if (zoom < 10) {
        c.drawCircle(pos, zoom * .18, p..color = _pins[kind]!.$4);
      } else {
        _Landmark(art, kind).stamp(c, pos, zoom * 1.18, brush);
      }
    }
    for (final (pos, portrait) in structures) {
      c.save();
      c.translate(pos.dx - half, pos.dy - half);
      portrait.paint(c, Size.square(zoom));
      c.restore();
    }
    final hero = at(sim.x, sim.y);
    final target = selected == null ? null : at(selected!.dx, selected!.dy);
    var prev = hero;
    for (final (x, y) in route) {
      final next = at(x, y);
      final delta = next - prev;
      final steps = (delta.distance / 7).round();
      for (var i = 1; i <= steps; i++) {
        final dot = prev + delta * (i / steps);
        c.drawCircle(dot, 2.3, p..color = _ink);
        c.drawCircle(dot, 1.5, p..color = hudGold);
      }
      prev = next;
    }
    for (final (pos, id, solved) in sites) {
      final mineral = id == 'stone' || id == 'iron' || id == 'crystal';
      final radius = (zoom * (mineral ? 1.08 : .86)).clamp(
        mineral ? 11.0 : 9.0,
        21.0,
      );
      if (mineral) {
        c.drawCircle(pos, radius + 3, p..color = const Color(0x75b987ff));
      }
      c.drawCircle(pos, radius + 1.2, p..color = _ink);
      c.drawCircle(pos, radius, p..color = solved ? hudCyan : _pins[id]!.$4);
      c.drawCircle(pos, radius - 1.4, p..color = _ink);
      _Landmark(art, id).stamp(c, pos, radius * 1.74, brush);
      if (solved) {
        final check = pos.translate(radius * .7, radius * .6);
        c.drawCircle(check, 5, p..color = _ink);
        p
          ..color = hudCyan
          ..strokeWidth = 1.7;
        c.drawLine(check.translate(-3, 0), check.translate(-1, 2), p);
        c.drawLine(check.translate(-1, 2), check.translate(3, -2), p);
      }
    }
    void ally(Offset pos, Color color) {
      c.drawCircle(pos, 4, p..color = _ink);
      c.drawCircle(pos, 2.8, p..color = color);
    }

    for (final guard in guardMarkers(sim)) {
      final pos = at(guard.x, guard.y);
      if (mapRect.contains(pos)) {
        ally(pos, guard.atRisk ? hudGold : hudCyan);
      }
    }
    for (final unit in sim.units) {
      if (!_known(sim, unit.x.round(), unit.y.round())) continue;
      final pos = at(unit.x, unit.y);
      if (!mapRect.contains(pos)) continue;
      if (unit.friendly) {
        ally(pos, hudCyan);
      } else {
        final side = unit.boss ? 11.0 : 5.0;
        c.save();
        c.translate(pos.dx, pos.dy);
        c.rotate(math.pi * .25);
        c.drawRect(
          Rect.fromCenter(
            center: Offset.zero,
            width: side + 2,
            height: side + 2,
          ),
          p..color = _ink,
        );
        c.drawRect(
          Rect.fromCenter(center: Offset.zero, width: side, height: side),
          p..color = hudRose,
        );
        c.restore();
      }
    }
    c.drawCircle(hero, 8, p..color = _ink);
    c.drawCircle(hero, 6.8, p..color = hudCyan);
    c.drawCircle(hero, 4.6, p..color = const Color(0xff14737B));
    c.drawCircle(hero, 3.2, p..color = const Color(0xffe9fffc));
    if (target != null) {
      final extent = (zoom * 1.05).clamp(12.0, 26.0);
      c.save();
      c.translate(target.dx, target.dy);
      for (var i = 0; i < 4; i++) {
        c.rotate(math.pi / 2);
        final corner = Path()
          ..moveTo(-extent, -extent + 7)
          ..lineTo(-extent, -extent)
          ..lineTo(-extent + 7, -extent);
        c.drawPath(
          corner,
          p
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4
            ..color = _ink,
        );
        c.drawPath(
          corner,
          p
            ..strokeWidth = 2
            ..color = hudGold,
        );
      }
      c.restore();
    }
    _frame(c, size, spacing);
  }

  void _texture(Canvas c, Paint p, Offset pos, String land, int seed) {
    final w = zoom;
    final x = pos.dx - w * .5, y = pos.dy - w * .5;
    if (land == 'marble' || land == 'dungeon') {
      c.drawRect(Rect.fromLTWH(x, y, w, 1), p..color = const Color(0x540D2132));
      c.drawRect(Rect.fromLTWH(x, y, 1, w), p);
    }
    for (int i = 0; i < (land == 'forest' ? 6 : 3); i++) {
      final dx = x + (seed % 7 + 1) * w / 10;
      final dy = y + ((seed >> 4) % 8 + 1) * w / 10;
      final len = w * (land == 'water' ? .22 : .13);
      c.drawRect(
        Rect.fromLTWH(dx, dy, len, w * .075),
        p
          ..color = seed.isEven
              ? const Color(0x38072635)
              : const Color(0x35FFF6AB),
      );
      seed = (seed >> 7) ^ (seed * 37 & 0x7fffffff);
    }
    if (land == 'rock' || land == 'forest') {
      p.color = land == 'rock'
          ? const Color(0xA4222333)
          : const Color(0xA2164338);
      for (var i = 1; i <= 3; i++) {
        c.drawRect(
          Rect.fromLTWH(
            pos.dx - i * w * .11,
            pos.dy + (i - 2) * w * .15,
            i * w * .22,
            w * .15,
          ),
          p,
        );
      }
      c.drawRect(
        Rect.fromLTWH(pos.dx - w * .11, pos.dy - w * .16, w * .14, w * .11),
        p..color = land == 'rock' ? hudCream : const Color(0xA4ADCA64),
      );
    }
  }

  void _frame(Canvas c, Size size, int spacing) {
    final p = Paint();
    final bounds = Offset.zero & size;
    c.drawRect(
      bounds,
      p
        ..shader = const RadialGradient(
          radius: .75,
          colors: [Color(0x00041723), Color(0x69000A19)],
          stops: [.52, 1],
        ).createShader(bounds),
    );
    p
      ..shader = null
      ..style = PaintingStyle.stroke
      ..color = const Color(0xFF80653B);
    c.drawRect(bounds.deflate(.5), p..strokeWidth = 1);
    c.drawRect(bounds.deflate(3), p..color = const Color(0x578F8356));
    if (size.width < 140 || size.height < 100) return;
    final scale = spacing * zoom;
    final y = size.height - 17;
    p.style = PaintingStyle.fill;
    c.drawRect(
      Rect.fromLTWH(9, y - 13, scale + 76, 23),
      p..color = const Color(0xD3081324),
    );
    for (var i = 0; i < spacing; i++) {
      c.drawRect(
        Rect.fromLTWH(16 + i * zoom, y - 3, zoom, 4),
        p..color = i.isEven ? hudGold : const Color(0xFF65768A),
      );
    }
    void label(String text, Offset point, TextStyle style) {
      final painter = TextPainter(
        text: TextSpan(
          text: text,
          style: style.copyWith(fontFamily: 'Roboto'),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(c, point - painter.size.center(Offset.zero));
      painter.dispose();
    }

    label(
      '$spacing pasos',
      Offset(47 + scale, y - 2),
      hudLetter(11, hudCream, true),
    );
    c.save();
    c.translate(size.width - 32, 38);
    c.drawCircle(Offset.zero, 20, p..color = const Color(0xE0061323));
    c.drawCircle(
      Offset.zero,
      17,
      p
        ..style = PaintingStyle.stroke
        ..color = const Color(0xADBA935D),
    );
    p.style = PaintingStyle.fill;
    for (var i = 0; i < 4; i++) {
      final tip = i == 0 ? 19.0 : 14.0;
      c.drawPath(
        Path()
          ..moveTo(-4, -4)
          ..lineTo(0, -tip)
          ..lineTo(0, 0)
          ..close(),
        p..color = i == 0 ? hudCyan : hudGold,
      );
      c.drawPath(
        Path()
          ..moveTo(4, -4)
          ..lineTo(0, -tip)
          ..lineTo(0, 0)
          ..close(),
        p..color = i == 0 ? const Color(0xff289997) : const Color(0xff9e7642),
      );
      c.rotate(math.pi * .5);
    }
    c.restore();
    label('N', Offset(size.width - 32, 12), hudLetter(11, hudGold, true));
  }
}
