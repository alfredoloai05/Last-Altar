import 'dart:math' as math;

import 'package:material_ui/material_ui.dart' hide Simulation;
import 'package:last_altar/domain/workshop.dart';
import 'package:last_altar/game/simulation.dart';
import 'package:last_altar/render/scene.dart' show HeroPortrait;

import 'hud_kit.dart';
import 'relics.dart';

part 'skill_tree.dart';
part 'hero_showcase.dart';
part 'forge_book.dart';

enum HeroTab { attributes, equipment, forge, skills }

class HeroSheet extends StatefulWidget {
  const HeroSheet({
    super.key,
    required this.sim,
    required this.close,
    this.initialTab = HeroTab.attributes,
    this.initialItem = 0,
  });
  final Simulation sim;
  final VoidCallback close;
  final HeroTab initialTab;
  final int initialItem;
  @override
  State<HeroSheet> createState() => _HeroSheetState();
}

const _tabs = [
  ('Atributos', 'helmet'),
  ('Equipo', 'bag'),
  ('Forja', 'tools'),
  ('Habilidades', 'star'),
];
const _tones = [
  hudCream,
  Color(0xFF9CDA8D),
  Color(0xFF91CAFF),
  hudTwilight,
  hudGold,
  hudRose,
];
const _effects = [
  'Carga rápida. El tercer puñetazo empuja.',
  'El tercer tajo barre a los enemigos cercanos.',
  '+4 de defensa. La carga aparta al rival.',
  'Perfora en línea. Carga para avanzar.',
  'La flecha cargada atraviesa una fila.',
  'Golpea en área. Carga frente a ruinas para despejarlas.',
  'Remata por la espalda al 25 % de vida.',
  'Alterna fuego, hielo y estallido.',
  'Cada tercer rayo salta a otro rival.',
  'La carga multiplica el daño por 2,4. Cada impacto cuesta vida.',
  'Mitiga el daño recibido',
  'Aumenta tu magia',
  'Objeto exclusivo de las mazmorras',
];
const _metal = Color(0x807A755E);
const _inset = Color(0xB0061020);
const _divide = VerticalDivider(width: 18, color: _metal);

Widget _fit(Widget child) => FittedBox(fit: BoxFit.scaleDown, child: child);

/// Keep the selected item's actions reachable when help, feedback or large
/// system fonts make a column taller than the available landscape viewport.
Widget _column(List<Widget> children, {Key? key}) => LayoutBuilder(
  builder: (context, box) => SingleChildScrollView(
    key: key,
    child: ConstrainedBox(
      constraints: BoxConstraints(minHeight: box.maxHeight),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    ),
  ),
);

class _HeroSheetState extends State<HeroSheet> {
  Simulation get sim => widget.sim;
  late final w = Workshop(sim);
  late int tab = widget.initialTab.index;
  late int selected = widget.initialItem;
  final _bagScroll = ScrollController();
  bool _revealSelection = true;
  int recipe = 1;
  int? book;
  late int reactionIndex = sim.pinnedReaction?.index ?? 0;
  int tideIndex = 0;
  void _selectPage(int? page, {int? entry}) => setState(() {
    book = page;
    if (page == 0 && entry != null) reactionIndex = entry;
    if (page == 1 && entry != null) tideIndex = entry;
    message = '';
  });
  Data? _pendingPiece;
  Regalia? _pendingSet;
  String message = '';

  @override
  void dispose() {
    _bagScroll.dispose();
    super.dispose();
  }

  void _run(String Function() change) {
    final result = change();
    if (sim.choices.isNotEmpty) {
      widget.close();
      return;
    }
    setState(() => message = result);
  }

  void _open(int page, {int? item}) => setState(() {
    if (page == HeroTab.equipment.index && (tab != page || item != null)) {
      _revealSelection = true;
    }
    tab = page;
    book = null;
    if (item != null) selected = item;
    message = '';
  });

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xC3040916),
    child: SafeArea(
      minimum: const EdgeInsets.all(6),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1050, maxHeight: 625),
          child: HudTablet(
            highlight: true,
            background: hudInk,
            padding: const EdgeInsets.all(8),
            Column(
              children: [
                Row(
                  children: [
                    for (int i = 0; i < _tabs.length; i++)
                      Expanded(
                        child: HudAction.illustrated(
                          _tabs[i].$1,
                          Sigil(_tabs[i].$2, size: 25),
                          () => _open(i),
                          selected: tab == i,
                          emphasis: tab == i,
                          height: 44,
                        ),
                      ),
                    HudAction(
                      'Cerrar',
                      Icons.close,
                      widget.close,
                      tooltip: true,
                      height: 44,
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, box) {
                      final short = box.maxHeight < 315;
                      return switch (tab) {
                        0 => Row(
                          children: [
                            Expanded(flex: 29, child: _profile(short)),
                            _divide,
                            Expanded(flex: 71, child: _attributes(short)),
                          ],
                        ),
                        1 => _equipment(short),
                        2 => book == null ? _forge(short) : _book(),
                        _ => _SkillTree(sim),
                      };
                    },
                  ),
                ),
                if (message.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        message,
                        textAlign: TextAlign.center,
                        style: hudLetter(13, hudCyan, true),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _profile(bool short) {
    final affinity = sim.affinity;
    final color = affinity < 0 ? hudTwilight : hudGold;
    final path = affinity == 0
        ? 'Equilibrio'
        : affinity > 0
        ? 'Divinidad'
        : 'Corrupción';
    return _FittingRoom(
      sim,
      null,
      [for (int i = 0; i < types.length; i++) _worn(i, short)],
      status: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            HudMeter(sim.xp, sim.xpNext, hudTwilight, height: 6),
            const SizedBox(height: 3),
            _fit(
              Text(
                'Exp. ${sim.xp} / ${sim.xpNext}',
                style: hudLetter(12, hudMuted),
              ),
            ),
            SizedBox(height: short ? 6 : 12),
            Tooltip(
              message: 'Al 100 % tu destino se vuelve irreversible.',
              triggerMode: TooltipTriggerMode.tap,
              child: _fit(
                Row(
                  children: [
                    if (affinity.abs() == 100)
                      Icon(Icons.lock_outline, size: 15, color: color),
                    Text(
                      '$path  ${affinity.abs()} %',
                      style: hudLetter(14, color, true),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(
              height: 14,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    height: 4,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [hudTwilight, hudMuted, hudGold],
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment(affinity / 100, 0),
                    child: Icon(
                      Icons.diamond,
                      color: color,
                      size: 14,
                      shadows: const [
                        Shadow(color: Colors.black, blurRadius: 5),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (!short || affinity.abs() == 100)
              _fit(
                Text(
                  affinity.abs() == 100
                      ? 'Destino irreversible'
                      : 'Al 100 % tu destino se vuelve irreversible.',
                  style: hudLetter(12, hudMuted),
                  textAlign: TextAlign.center,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _worn(int index, bool short) {
    final item = w.equipped(index);
    final id = item?['id'] as int?;
    final empty = index == 0 ? 'Puños' : 'Sin equipar';
    final title = item == null ? empty : itemTitle(item);
    final shade = item == null ? hudMuted : _tones[item['rank']];
    return Tooltip(
      message: '${types[index]} · $title',
      child: _Selectable(
        label: '${types[index]} · $title',
        action: () => _open(1, item: item == null ? null : w.bag.indexOf(item)),
        child: Column(
          children: [
            SizedBox(
              height: short ? 38 : 48,
              child: _socket(
                ItemArt(id ?? const [0, 10, 11][index], size: short ? 30 : 40),
                shade,
                faded: item == null && index > 0,
                broken: item?['life'] == 0,
              ),
            ),
            _fit(Text(types[index], style: hudLetter(11, shade))),
          ],
        ),
      ),
    );
  }

  Widget _attributeIcon(int i) => switch (i) {
    0 => const Sigil('heart'),
    1 => const ItemArt(0),
    2 => const SkillArt('Galope'),
    3 => const Sigil('shield'),
    4 => const Sigil('tools'),
    5 => const Sigil('star'),
    6 => const Sigil('book'),
    _ => const ItemArt(4),
  };

  Widget _attributes(bool short) => _column([
    _fit(
      Text(
        'Puntos disponibles   ${w.points}',
        style: hudTitle(short ? 19 : 23),
      ),
    ),
    const SizedBox(height: 3),
    _fit(
      Text(
        'Salud ${sim.maxHp.ceil()}   ·   Energía ${sim.maxEnergy.ceil()}   ·   Defensa ${w.value('armor')}',
        style: hudLetter(13, hudMuted),
      ),
    ),
    const SizedBox(height: 6),
    for (int i = 0; i < attributes.length; i += 2)
      IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final j in [i, i + 1])
              if (j < attributes.length) Expanded(child: _attribute(j, short)),
          ],
        ),
      ),
  ]);

  Widget _attribute(int i, bool short) {
    final name = attributes[i];
    return Container(
      margin: const EdgeInsets.all(2),
      padding: EdgeInsets.only(
        left: short ? 4 : 9,
        top: short ? 0 : 5,
        bottom: short ? 0 : 5,
      ),
      decoration: const BoxDecoration(
        color: _inset,
        border: Border(left: BorderSide(color: _metal, width: 2)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Tooltip(
              message: attributeHelp[i],
              triggerMode: TooltipTriggerMode.tap,
              child: Row(
                children: [
                  SizedBox.square(
                    dimension: short ? 23 : 32,
                    child: _fit(_attributeIcon(i)),
                  ),
                  SizedBox(width: short ? 4 : 8),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: _fit(
                                Text(
                                  name,
                                  style: hudLetter(14, hudCream, true),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '${w.value(name)}',
                              style: hudLetter(14, hudGold, true),
                            ),
                          ],
                        ),
                        if (!short) ...[
                          const SizedBox(height: 3),
                          Text(
                            attributeHelp[i],
                            style: hudLetter(12, hudMuted),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          HudAction(
            'Aumentar $name',
            Icons.add,
            w.points > 0 ? () => setState(() => w.allocate(name)) : null,
            tooltip: true,
            height: 44,
          ),
        ],
      ),
    );
  }

  Widget _equipment(bool short) {
    final bag = w.bag;
    final index = bag.isEmpty ? -1 : selected.clamp(0, bag.length - 1);
    final item = index < 0 ? null : bag[index];
    return Row(
      children: [
        Expanded(
          flex: 31,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _fit(
                Text(
                  'Mochila   ${bag.length} / ${w.space}',
                  style: hudTitle(short ? 19 : 21),
                ),
              ),
              const SizedBox(height: 5),
              Expanded(child: _inventory(bag, index)),
              const SizedBox(height: 5),
              HudAction(
                'Ampliar mochila +3',
                Icons.add,
                () => _run(() => w.expand(false)),
              ),
              _cost(const {'gold': 35, 'herb': 4}),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 27,
          child: _FittingRoom(sim, item, [
            for (int i = 0; i < types.length; i++) _worn(i, short),
          ]),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 42,
          child: item == null
              ? _column([
                  const Center(child: Sigil('bag', size: 76)),
                  Text(
                    'Abre cofres o fabrica equipo en la forja.',
                    style: hudLetter(14, hudMuted),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 10),
                  HudAction(
                    'Ir a la forja',
                    Icons.hardware_outlined,
                    () => _open(2),
                    emphasis: true,
                  ),
                ])
              : _piece(item, short),
        ),
      ],
    );
  }

  Widget _inventory(List<Data> bag, int index) => LayoutBuilder(
    builder: (_, box) {
      final columns = w.space <= 9
          ? 3
          : (box.maxWidth / 60).floor().clamp(3, 5);
      final cell = (box.maxWidth - (columns - 1) * 2 - 2) / columns;
      final rows = (w.space / columns).ceil();
      final height = math.max(
        46.0,
        math.min(cell * 1.12, (box.maxHeight - 2 * rows) / rows),
      );
      if (_revealSelection && index >= 0) {
        _revealSelection = false;
        // Reveal a broken piece even if it is on the last row. Manual
        // scrolling stays intact when stats or the action pane rebuild.
        final top = (index ~/ columns) * (height + 2);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || !_bagScroll.hasClients) return;
          final pos = _bagScroll.position;
          if (top < pos.pixels ||
              top + height + 2 > pos.pixels + pos.viewportDimension) {
            _bagScroll.jumpTo(top.clamp(0, pos.maxScrollExtent));
          }
        });
      }
      return Scrollbar(
        controller: _bagScroll,
        child: GridView.builder(
          controller: _bagScroll,
          padding: EdgeInsets.symmetric(
            horizontal: 1,
            vertical: math.max(
              1.0,
              (box.maxHeight - rows * (height + 2) + 2) / 2,
            ),
          ),
          itemCount: w.space,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisExtent: height,
            mainAxisSpacing: 2,
            crossAxisSpacing: 2,
          ),
          itemBuilder: (_, i) {
            if (i >= bag.length) return _socket(null, hudMuted);
            final item = bag[i];
            final int id = item['id'], rank = item['rank'];
            final bool worn = item['equipped'];
            return _Selectable(
              label:
                  '${itemTitle(item)} · ${ranks[rank]} · +${item['power']}${worn ? ' · En uso' : ''}',
              selected: i == index,
              action: () => _open(1, item: i),
              child: _socket(
                ItemArt(id, size: math.min(cell, height) * .76),
                _tones[rank],
                selected: i == index,
                worn: worn,
                broken: item['life'] == 0,
                power: item['power'],
              ),
            );
          },
        ),
      );
    },
  );

  Widget _socket(
    Widget? art,
    Color tone, {
    bool selected = false,
    bool worn = false,
    bool broken = false,
    bool faded = false,
    int? power,
  }) => Padding(
    padding: const EdgeInsets.all(2),
    child: DecoratedBox(
      decoration: ShapeDecoration(
        shape: BeveledRectangleBorder(
          side: BorderSide(
            width: selected ? 2 : 1,
            color: selected
                ? hudGold
                : tone.withAlpha(art == null || faded ? 40 : 150),
          ),
          borderRadius: BorderRadius.circular(6),
        ),
        shadows: [
          if (selected) BoxShadow(color: tone.withAlpha(80), blurRadius: 6),
        ],
        color: art == null ? _inset : null,
        gradient: art == null
            ? null
            : RadialGradient(
                colors: [
                  tone.withAlpha(selected ? 145 : 80),
                  const Color(0xFF091529),
                ],
                radius: .8,
              ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (art != null)
            Padding(
              padding: const EdgeInsets.all(4),
              child: Opacity(
                opacity: faded ? .32 : 1,
                child: Center(child: _fit(art)),
              ),
            )
          else
            const Icon(
              Icons.diamond_outlined,
              size: 12,
              color: Color(0x34466D89),
            ),
          if (power != null)
            Positioned(
              bottom: 2,
              left: 3,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
                color: const Color(0xd9050a1a),
                child: Text('+$power', style: hudLetter(11, tone, true)),
              ),
            ),
          if (worn || broken)
            Align(
              alignment: Alignment.topRight,
              child: Container(
                margin: const EdgeInsets.all(2),
                color: _inset,
                child: Icon(
                  broken ? Icons.build : Icons.check_circle,
                  color: broken ? hudRose : hudCyan,
                  size: 15,
                ),
              ),
            ),
        ],
      ),
    ),
  );

  Widget _piece(Data item, bool short) {
    final int id = item['id'], rank = item['rank'], life = item['life'];
    final bool equipped = item['equipped'];
    final shade = _tones[rank];
    final slot = w.slot(id);
    final current = w.equipped(types.indexOf(slot));
    final int delta = item['power'] - (current?['power'] ?? 0);
    final dedication = w.dedication(item);
    final tide = TidePiece.of(item);
    return _column([
      _description(
        id,
        itemTitle(item),
        short,
        shade,
        '$slot · ${ranks[rank]}',
        rank: rank,
        trailing: Text(
          'Potencia +${item['power']}${equipped ? '   ·   En uso' : ''}',
          style: hudLetter(13, hudGold, true),
        ),
      ),
      if (!equipped && current != null)
        _Comparison(current: current, delta: delta),
      if (tide != null)
        Text('${tide.story}\n$_tideBonus', style: hudLetter(13, hudCyan)),
      if (dedication != null)
        Text(
          '${dedication.title} · ${w.setCount(dedication)}/3 en uso\n2 · ${dedication.pair}    3 · ${dedication.full}',
          style: hudLetter(13, hudCyan, true),
        ),
      if (id < 10) ...[
        if (item['sigil'] != null)
          Text('Runa · ${item['sigil']}', style: hudLetter(13, hudCyan, true)),
        SizedBox(height: short ? 2 : 6),
        Text(
          'Durabilidad $life / 100',
          style: hudLetter(12, life == 0 ? hudRose : hudCream),
        ),
        const SizedBox(height: 4),
        HudMeter(life, 100, life <= 20 ? hudRose : hudCyan, height: 6),
      ],
      SizedBox(height: short ? 4 : 8),
      HudAction(
        equipped ? 'Quitar' : 'Equipar',
        Icons.shield_outlined,
        () => _run(() {
          w.equip(item);
          return equipped ? 'Pieza retirada' : 'Pieza equipada';
        }),
        emphasis: !equipped,
      ),
      if (!short && (rank < 5 || life < 100)) _costLabel,
      if (life < 100)
        _trade('Reparar', Icons.build_outlined, const {
          'iron': 2,
        }, () => w.repair(item)),
      if (rank < 5)
        _trade(
          'Mejorar',
          Icons.upgrade,
          w.improveCost(item),
          () => w.improve(item),
          unlock: w.improveDay(item),
        ),
      if (tide == null && dedication == null && life > 0) ...[
        SizedBox(height: short ? 3 : 10),
        _fit(
          Text(
            'Conjuntos · Una dedicación por pieza',
            style: hudLetter(13, hudGold, true),
          ),
        ),
        if (sim.day < 3)
          Text(
            'A partir del día 3 podrás consagrar armas, corazas y talismanes.',
            style: hudLetter(12, hudMuted),
          )
        else ...[
          Row(
            children: [
              for (final deity in Regalia.values)
                Expanded(
                  child: HudAction(
                    deity.title,
                    Icons.star_outline,
                    () => setState(() {
                      _pendingPiece = item;
                      _pendingSet = deity;
                    }),
                    selected: _pendingPiece == item && _pendingSet == deity,
                  ),
                ),
            ],
          ),
          if (_pendingPiece == item && _pendingSet != null)
            _dedication(item, _pendingSet!),
        ],
      ],
    ], key: ObjectKey(item));
  }

  Widget _dedication(Data item, Regalia set) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        'Con 2 piezas · ${set.pair}\nCon 3 piezas · ${set.full}',
        style: hudLetter(13, hudCyan),
      ),
      if (set.day > sim.day)
        Text('Disponible el día ${set.day}', style: hudLetter(13, hudMuted))
      else ...[
        _cost(set.cost),
        HudAction(
          'Consagrar a ${set.title} · Irreversible',
          Icons.check,
          () => _run(() => w.dedicate(item, set)),
        ),
      ],
    ],
  );

  Widget _description(
    int id,
    String title,
    bool short,
    Color tone,
    String kind, {
    required int rank,
    Widget? trailing,
  }) {
    final size = short ? 56.0 : 84.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _Reveal(
              key: ValueKey((id, rank, selected)),
              tone: tone,
              child: ItemArt(id, size: size),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _fit(Text(kind, style: hudLetter(12, tone, true))),
                  _fit(Text(title, style: hudTitle(short ? 22 : 25, hudCream))),
                  if (trailing != null) _fit(trailing),
                ],
              ),
            ),
          ],
        ),
        SizedBox(height: short ? 3 : 5),
        Text(_effects[id], style: hudLetter(13, hudMuted)),
      ],
    );
  }

  Widget get _costLabel => Padding(
    padding: const EdgeInsets.only(top: 12, bottom: 5),
    child: Text(
      'Disponible / coste',
      textAlign: TextAlign.center,
      style: hudLetter(12, hudMuted),
    ),
  );

  Widget _cost(Map<String, int> costs) => Wrap(
    spacing: 9,
    runSpacing: 2,
    alignment: WrapAlignment.center,
    children: [
      for (final e in costs.entries)
        Tooltip(
          message: '${sim.ingredientName(e.key)} · disponible / coste',
          triggerMode: TooltipTriggerMode.tap,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (e.key == 'bronze')
                const Sigil('shield', size: 21)
              else
                ResourceArt(e.key, size: 21),
              const SizedBox(width: 3),
              Flexible(
                child: _fit(
                  Text(
                    '${sim.stock(e.key)}/${e.value}',
                    style: hudLetter(
                      12,
                      sim.stock(e.key) >= e.value ? hudCyan : hudRose,
                      true,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
    ],
  );

  Widget _trade(
    String label,
    IconData icon,
    Map<String, int> costs,
    String Function() change, {
    int unlock = 1,
  }) => Row(
    children: [
      Expanded(child: _cost(costs)),
      Expanded(
        child: unlock > sim.day
            ? HudAction('Mejora · Día $unlock', Icons.lock_outline, null)
            : HudAction(label, icon, () => _run(change)),
      ),
    ],
  );

  Widget _forge(bool short) => Row(
    children: [
      Expanded(
        flex: 36,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _fit(Text('Planos de la forja', style: hudTitle(short ? 20 : 23))),
            const SizedBox(height: 6),
            Expanded(
              child: LayoutBuilder(
                builder: (_, box) {
                  const columns = 4;
                  final cell = (box.maxWidth - 4 * (columns - 1)) / columns;
                  final height = math.max(
                    46.0,
                    math.min(cell * 1.2, (box.maxHeight - 8) / 3),
                  );
                  return GridView.count(
                    padding: EdgeInsets.symmetric(
                      vertical: math.max(
                        0.0,
                        (box.maxHeight - height * 3 - 8) / 2,
                      ),
                    ),
                    crossAxisCount: columns,
                    mainAxisSpacing: 4,
                    crossAxisSpacing: 4,
                    mainAxisExtent: height,
                    children: [
                      for (int i = 1; i <= 11; i++)
                        _Selectable(
                          label: 'Plano de ${classes[i]}',
                          selected: recipe == i,
                          action: () => setState(() {
                            recipe = i;
                            message = '';
                          }),
                          child: _socket(
                            ItemArt(i, size: math.min(cell, height) * .8),
                            hudGold,
                            selected: recipe == i,
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: 7),
            _fit(
              Text(
                'Mochila   ${w.bag.length} / ${w.space}',
                style: hudLetter(
                  13,
                  w.bag.length >= w.space ? hudRose : hudMuted,
                ),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(width: 8),
      Expanded(
        flex: 27,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: _ForgeAnvil(recipe, w.value('created'), w.slot(recipe)),
            ),
            const SizedBox(height: 4),
            HudAction(
              'Códice',
              Icons.menu_book,
              () => _selectPage(0),
              height: 44,
            ),
          ],
        ),
      ),
      const SizedBox(width: 8),
      Expanded(
        flex: 37,
        child: _column([
          _fit(Text('Materiales', style: hudTitle(short ? 19 : 23))),
          const SizedBox(height: 2),
          Text(
            _effects[recipe],
            style: hudLetter(13, hudCream),
            textAlign: TextAlign.center,
          ),
          if (!short) _costLabel else const SizedBox(height: 6),
          _cost(w.recipe(recipe)),
          const SizedBox(height: 3),
          HudAction.illustrated(
            'Fabricar',
            ItemArt(recipe, size: 28),
            () => _run(() {
              final count = w.bag.length;
              final result = w.craft(recipe);
              if (w.bag.length > count) selected = w.bag.length - 1;
              return result;
            }),
            emphasis: true,
          ),
          Divider(height: short ? 12 : 20, color: _metal),
          Row(
            children: [
              const Sigil('tools', size: 34),
              const SizedBox(width: 6),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _fit(
                      Text(
                        'Herramientas · Nv. ${w.value('tools') + 1}',
                        style: hudTitle(18),
                      ),
                    ),
                    Text(
                      'Recolecta más y en menos tiempo',
                      style: hudLetter(12, hudMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          _trade('Mejorar', Icons.upgrade, const {
            'wood': 25,
            'iron': 6,
          }, () => w.expand(true)),
          ..._sourcing(w.recipe(recipe)),
        ]),
      ),
    ],
  );
}

class _Selectable extends StatelessWidget {
  const _Selectable({
    required this.child,
    required this.label,
    required this.action,
    this.selected = false,
  });
  final Widget child;
  final String label;
  final VoidCallback action;
  final bool selected;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    button: true,
    selected: selected,
    excludeSemantics: true,
    onTap: action,
    child: Material(
      color: Colors.transparent,
      child: InkWell(onTap: action, child: child),
    ),
  );
}
