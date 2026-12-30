import 'dart:math' as math;

import 'package:material_ui/material_ui.dart' hide Simulation;
import 'package:last_altar/domain/workshop.dart';
import 'package:last_altar/game/simulation.dart';
import 'package:last_altar/render/scene.dart' show HeroPortrait;

import 'hud_kit.dart';
import 'relics.dart';

part 'skill_tree.dart';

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
  'Golpes sin armas',
  'Combate equilibrado',
  '+4 de defensa',
  'Alcance medio',
  'Ataque a distancia',
  'Daño alto y ataques lentos',
  'Ataques rápidos y más críticos',
  'Magia a distancia',
  'Descargas de energía',
  'Cada golpe consume vida',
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
                        1 => _equipment(short, box.maxWidth >= 765),
                        2 => _forge(short),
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
    final side = short ? 83.0 : 145.0;
    return _column([
      _fit(
        Text(
          '${sim.extra['name'] ?? 'Guardián'} · Nv. ${sim.level}',
          style: hudTitle(21),
        ),
      ),
      SizedBox(
        height: side,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              colors: [color.withAlpha(80), color.withAlpha(0)],
            ),
          ),
          child: Stack(
            alignment: Alignment.bottomCenter,
            children: [
              Image.asset(
                'assets/hero_dais.webp',
                width: side * .95,
                height: side * .27,
                cacheWidth: 520,
              ),
              Positioned.fill(
                bottom: side * .075,
                child: HeroPortrait(appearance: sim.extra, affinity: affinity),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 4),
      HudMeter(sim.xp, sim.xpNext, hudTwilight, height: 6),
      const SizedBox(height: 3),
      _fit(
        Text('Exp. ${sim.xp} / ${sim.xpNext}', style: hudLetter(12, hudMuted)),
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
                shadows: const [Shadow(color: Colors.black, blurRadius: 5)],
              ),
            ),
          ],
        ),
      ),
      if (!short || affinity.abs() == 100)
        Text(
          affinity.abs() == 100
              ? 'Destino irreversible'
              : 'Al 100 % tu destino se vuelve irreversible.',
          style: hudLetter(12, hudMuted),
          textAlign: TextAlign.center,
        ),
      const SizedBox(height: 7),
      Row(
        children: [
          for (int i = 0; i < types.length; i++)
            Expanded(child: _worn(i, short)),
        ],
      ),
    ]);
  }

  Widget _worn(int index, bool short) {
    final item = w.equipped(index);
    final id = item?['id'] as int?;
    final empty = index == 0 ? 'Puños' : 'Sin equipar';
    final title = id == null ? empty : classes[id];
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

  Widget _equipment(bool short, bool wide) {
    final bag = w.bag;
    final index = bag.isEmpty ? -1 : selected.clamp(0, bag.length - 1);
    return Row(
      children: [
        if (wide) ...[Expanded(flex: 23, child: _profile(short)), _divide],
        Expanded(
          flex: 38,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _fit(
                Text(
                  'Mochila   ${bag.length} / ${w.space}',
                  style: hudTitle(21),
                ),
              ),
              const SizedBox(height: 5),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, box) {
                    final columns = (box.maxWidth / (short ? 56 : 87))
                        .round()
                        .clamp(3, !short && w.space <= 6 ? 3 : 6);
                    final aspect = short ? 1.1 : 1.0;
                    if (_revealSelection && index >= 0) {
                      _revealSelection = false;
                      // A find or a broken weapon can be several pages down.
                      // Only reveal it on selection. Never reset manual scrolling.
                      final rowHeight =
                          (box.maxWidth / columns - 2) / aspect + 2;
                      final top = (index ~/ columns) * rowHeight;
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (!mounted || !_bagScroll.hasClients) return;
                        final pos = _bagScroll.position;
                        if (top < pos.pixels ||
                            top + rowHeight >
                                pos.pixels + pos.viewportDimension) {
                          _bagScroll.jumpTo(top.clamp(0, pos.maxScrollExtent));
                        }
                      });
                    }
                    return GridView.builder(
                      controller: _bagScroll,
                      padding: const EdgeInsets.all(1),
                      itemCount: w.space,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        childAspectRatio: aspect,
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
                              '${classes[id]} · ${ranks[rank]} · +${item['power']}${worn ? ' · En uso' : ''}',
                          selected: i == index,
                          action: () => _open(1, item: i),
                          child: _socket(
                            ItemArt(id, size: short ? 38 : 71),
                            _tones[rank],
                            selected: i == index,
                            worn: worn,
                            broken: item['life'] == 0,
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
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
        _divide,
        Expanded(
          flex: 39,
          child: index < 0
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
              : _piece(bag[index], short),
        ),
      ],
    );
  }

  Widget _socket(
    Widget? art,
    Color tone, {
    bool selected = false,
    bool worn = false,
    bool broken = false,
    bool faded = false,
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
        color: art == null ? _inset : null,
        gradient: art == null
            ? null
            : RadialGradient(
                colors: [
                  tone.withAlpha(selected ? 130 : 58),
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
          if (worn || broken)
            Align(
              alignment: Alignment.topRight,
              child: Container(
                margin: const EdgeInsets.all(2),
                color: _inset,
                child: Icon(
                  broken ? Icons.build : Icons.check,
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
    final delta = item['power'] - (current?['power'] ?? 0);
    final dedication = w.dedication(item);
    return _column([
      _description(
        id,
        short,
        shade,
        '$slot · ${ranks[rank]}',
        trailing: Text(
          'Potencia +${item['power']}${equipped ? '   ·   En uso' : ''}',
          style: hudLetter(13, hudGold, true),
        ),
      ),
      if (!equipped && current != null)
        Text(
          '${delta >= 0 ? '+' : ''}$delta de potencia frente a ${classes[current['id']]}',
          style: hudLetter(12, delta < 0 ? hudRose : hudCyan),
        ),
      if (dedication != null)
        Text(
          '${dedication.title} · ${w.setCount(dedication)}/3 en uso\n2 · ${dedication.pair}    3 · ${dedication.full}',
          style: hudLetter(13, hudCyan, true),
        ),
      if (id < 10) ...[
        if (item['sigil'] != null)
          Text('Runa · ${item['sigil']}', style: hudLetter(13, hudCyan, true)),
        const SizedBox(height: 6),
        Text(
          'Durabilidad $life / 100',
          style: hudLetter(12, life == 0 ? hudRose : hudCream),
        ),
        const SizedBox(height: 4),
        HudMeter(life, 100, life <= 20 ? hudRose : hudCyan, height: 6),
      ],
      const SizedBox(height: 8),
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
      if (dedication == null && life > 0) ...[
        const SizedBox(height: 10),
        Text(
          'Conjuntos · Una dedicación por pieza',
          style: hudLetter(13, hudGold, true),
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
    bool short,
    Color tone,
    String kind, {
    Widget? trailing,
  }) {
    final size = short ? 56.0 : 84.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  colors: [tone.withAlpha(95), tone.withAlpha(0)],
                ),
              ),
              child: ItemArt(id, size: size),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _fit(Text(kind, style: hudLetter(12, tone, true))),
                  Text(classes[id], style: hudTitle(short ? 20 : 23, hudCream)),
                  if (trailing != null) trailing,
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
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
          message: '${resourcesEs[e.key]} · disponible / coste',
          triggerMode: TooltipTriggerMode.tap,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ResourceArt(e.key, size: 21),
              const SizedBox(width: 3),
              Text(
                '${sim.resources[e.key] ?? 0}/${e.value}',
                style: hudLetter(
                  12,
                  (sim.resources[e.key] ?? 0) >= e.value ? hudCyan : hudRose,
                  true,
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
        flex: 52,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _fit(Text('Planos de la forja', style: hudTitle(short ? 20 : 23))),
            const SizedBox(height: 6),
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) {
                  final columns = short && box.maxWidth >= 380 ? 6 : 4;
                  final cell = (box.maxWidth - 4 * (columns - 1)) / columns;
                  final height = math.max(
                    49.0,
                    math.min(
                      cell * 1.12,
                      (box.maxHeight - 8) / (columns == 4 ? 3 : 2),
                    ),
                  );
                  return GridView.count(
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
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                ItemArt(i, size: short ? 48 : 78),
                                if (height >= 90)
                                  Text(
                                    classes[i],
                                    style: hudLetter(13, hudCream, true),
                                  ),
                              ],
                            ),
                            hudGold,
                            selected: recipe == i,
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: 6),
            _fit(
              Text(
                'Mochila   ${w.bag.length} / ${w.space}',
                style: hudLetter(13, hudMuted),
              ),
            ),
          ],
        ),
      ),
      _divide,
      Expanded(
        flex: 48,
        child: _column([
          _description(
            recipe,
            short,
            hudGold,
            '${w.slot(recipe)} · ${ranks.first}',
          ),
          if (short) const SizedBox(height: 7) else _costLabel,
          _cost(w.recipe(recipe)),
          HudAction(
            'Fabricar',
            Icons.hardware,
            () => _run(() {
              final count = w.bag.length;
              final result = w.craft(recipe);
              if (w.bag.length > count) selected = w.bag.length - 1;
              return result;
            }),
            emphasis: true,
          ),
          Divider(height: short ? 8 : 20, color: _metal),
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
          _trade('Mejorar', Icons.upgrade, const {
            'wood': 25,
            'iron': 6,
          }, () => w.expand(true)),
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
