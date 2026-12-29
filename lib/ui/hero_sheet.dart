import 'package:material_ui/material_ui.dart' hide Simulation;
import 'package:last_altar/domain/workshop.dart';
import 'package:last_altar/game/simulation.dart';
import 'package:last_altar/render/scene.dart' show HeroPortrait;

import 'hud_kit.dart';

class HeroSheet extends StatefulWidget {
  const HeroSheet({super.key, required this.sim, required this.close});
  final Simulation sim;
  final VoidCallback close;
  @override
  State<HeroSheet> createState() => _HeroSheetState();
}

const _tabs = [
  ('Atributos', Icons.person_outline),
  ('Equipo', Icons.backpack_outlined),
  ('Forja', Icons.hardware_outlined),
  ('Habilidades', Icons.account_tree_outlined),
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

class _HeroSheetState extends State<HeroSheet> {
  Simulation get sim => widget.sim;
  late final w = Workshop(sim);
  int tab = 0;
  String message = '';

  void _run(String Function() change) {
    final result = change();
    if (sim.choices.isNotEmpty) {
      widget.close();
      return;
    }
    setState(() => message = result);
  }

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xBF050916),
    child: SafeArea(
      minimum: const EdgeInsets.all(6),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1050, maxHeight: 655),
          child: HudTablet(
            highlight: true,
            background: hudInk,
            padding: const EdgeInsets.all(9),
            Column(
              children: [
                Row(
                  children: [
                    for (int i = 0; i < _tabs.length; i++)
                      Expanded(
                        child: HudAction(
                          _tabs[i].$1,
                          _tabs[i].$2,
                          () => setState(() {
                            tab = i;
                            message = '';
                          }),
                          selected: tab == i,
                          emphasis: tab == i,
                        ),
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
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        flex: 3,
                        child: SingleChildScrollView(child: _profile()),
                      ),
                      const VerticalDivider(
                        width: 18,
                        color: Color(0xA07C6B47),
                      ),
                      Expanded(
                        flex: 7,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (message.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 4,
                                ),
                                child: Text(
                                  message,
                                  style: hudLetter(13, hudCyan, true),
                                ),
                              ),
                            Expanded(
                              child: SingleChildScrollView(
                                key: ValueKey(tab),
                                child: switch (tab) {
                                  0 => _attributes(),
                                  1 => _equipment(),
                                  2 => _forge(),
                                  _ => _skills(),
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _profile() {
    final a = sim.affinity;
    final name = sim.extra['name'] ?? 'Guardián';
    final path = a == 0
        ? 'Equilibrio'
        : a > 0
        ? 'Divinidad'
        : 'Corrupción';
    final shade = a < 0 ? hudTwilight : hudGold;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text('$name · Nv. ${sim.level}', style: hudTitle(21)),
        ),
        SizedBox(
          height: 92,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                colors: [shade.withAlpha(65), shade.withAlpha(0)],
              ),
            ),
            child: HeroPortrait(appearance: sim.extra, affinity: a),
          ),
        ),
        HudMeter(sim.xp, sim.xpNext, hudTwilight, height: 5),
        const SizedBox(height: 3),
        Text(
          'Exp. ${sim.xp} / ${sim.xpNext}',
          style: hudLetter(12, hudMuted),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 9),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (a.abs() == 100)
              Icon(Icons.lock_outline, size: 15, color: shade),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '$path  ${a.abs()} %',
                  style: hudLetter(14, shade, true),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        SizedBox(
          height: 12,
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
                alignment: Alignment(a / 100, 0),
                child: Icon(Icons.circle, color: shade, size: 12),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Text(
          a.abs() == 100
              ? 'Destino irreversible'
              : 'Tus actos cambian tu afinidad. Al 100 % se vuelve irreversible.',
          style: hudLetter(12, hudMuted),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 10),
        for (int i = 0; i < types.length; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Text(
              '${types[i]} · ${_current(i)}',
              style: hudLetter(12, hudCream, true),
            ),
          ),
      ],
    );
  }

  String _current(int slot) {
    final piece = w.equipped(slot);
    if (piece == null) return slot == 0 ? 'Puños' : 'Sin equipar';
    return '${classes[piece['id']]}${piece['life'] == 0 ? ' (rota)' : ''}';
  }

  Widget _attributes() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text('Puntos disponibles   ${w.points}', style: hudTitle(21)),
      Text(
        'Salud ${sim.maxHp.ceil()}   ·   Energía ${sim.maxEnergy.ceil()}   ·   Defensa ${w.value('armor')}',
        style: hudLetter(13, hudMuted),
      ),
      const SizedBox(height: 5),
      for (int i = 0; i < attributes.length; i++)
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${attributes[i]}   ${w.value(attributes[i])}',
                    style: hudLetter(14, hudCream, true),
                  ),
                  Text(attributeHelp[i], style: hudLetter(12, hudMuted)),
                ],
              ),
            ),
            HudAction(
              'Aumentar ${attributes[i]}',
              Icons.add,
              w.points > 0
                  ? () => setState(() => w.allocate(attributes[i]))
                  : null,
              tooltip: true,
            ),
          ],
        ),
    ],
  );

  Widget _equipment() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text('Mochila   ${w.bag.length} / ${w.space}', style: hudTitle(21)),
      const SizedBox(height: 6),
      if (w.bag.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            'Usa la forja o abre cofres para conseguir equipamiento.',
            style: hudLetter(14, hudMuted),
          ),
        ),
      for (final piece in w.bag)
        Padding(
          padding: const EdgeInsets.only(bottom: 7),
          child: _piece(piece),
        ),
      HudAction(
        'Ampliar mochila +3',
        Icons.backpack_outlined,
        () => _run(() => w.expand(false)),
      ),
      _cost(const {'gold': 35, 'herb': 4}),
    ],
  );

  Widget _piece(Data item) {
    final int id = item['id'], rank = item['rank'], life = item['life'];
    final bool equipped = item['equipped'];
    return HudTablet(
      highlight: equipped,
      padding: const EdgeInsets.all(8),
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${classes[id]} · ${ranks[rank]} · +${item['power']}',
            style: hudTitle(18, _tones[rank]),
          ),
          Text(
            '${w.slot(id)} · ${_effects[id]}',
            style: hudLetter(12, hudMuted),
          ),
          if (id < 10)
            Text(
              'Durabilidad $life / 100',
              style: hudLetter(12, life == 0 ? hudRose : hudCream),
            ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: HudAction(
                  equipped ? 'Quitar' : 'Equipar',
                  Icons.shield_outlined,
                  () => _run(() {
                    w.equip(item);
                    return equipped ? 'Pieza retirada' : 'Pieza equipada';
                  }),
                  emphasis: !equipped,
                ),
              ),
              if (rank < 5)
                Expanded(
                  child: HudAction(
                    'Mejorar',
                    Icons.upgrade,
                    () => _run(() => w.improve(item)),
                  ),
                ),
              if (life < 100)
                Expanded(
                  child: HudAction(
                    'Reparar',
                    Icons.build_outlined,
                    () => _run(() => w.repair(item)),
                  ),
                ),
            ],
          ),
          if (rank < 5)
            _cost({
              'iron': 4 * (rank + 1),
              'crystal': rank + 1,
            }, prefix: 'Mejora'),
          if (life < 100) _cost(const {'iron': 2}, prefix: 'Reparación'),
        ],
      ),
    );
  }

  Widget _cost(Map<String, int> cost, {String? prefix}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Wrap(
      spacing: 9,
      runSpacing: 2,
      children: [
        if (prefix != null) Text(prefix, style: hudLetter(12, hudMuted, true)),
        for (final entry in cost.entries)
          Text(
            '${resourcesEs[entry.key]} ${sim.resources[entry.key] ?? 0}/${entry.value}',
            style: hudLetter(
              12,
              (sim.resources[entry.key] ?? 0) >= entry.value
                  ? hudCyan
                  : hudRose,
            ),
          ),
      ],
    ),
  );

  Widget _forge() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text('Taller · recursos / coste', style: hudTitle(20)),
      const SizedBox(height: 6),
      for (int i = 0; i < 12; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 9),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      i == 0
                          ? 'Herramientas · Nv. ${w.value('tools') + 1}'
                          : classes[i],
                      style: hudLetter(14, hudCream, true),
                    ),
                    Text(
                      i == 0
                          ? 'Obtén más materiales al recolectar'
                          : _effects[i],
                      style: hudLetter(12, hudMuted),
                    ),
                    _cost(i == 0 ? const {'wood': 25, 'iron': 6} : w.recipe(i)),
                  ],
                ),
              ),
              HudAction(
                i == 0 ? 'Mejorar' : 'Fabricar',
                i == 0 ? Icons.upgrade : Icons.hardware,
                () => _run(() => i == 0 ? w.expand(true) : w.craft(i)),
              ),
            ],
          ),
        ),
    ],
  );

  Widget _skills() {
    final learned = (sim.extra['learned'] as List).cast<String>();
    final groups = <String, List<(String, String)>>{};
    for (final entry in sim.skillsMetadata.entries) {
      final parts = entry.value.split(' · ');
      groups.putIfAbsent(parts.first, () => []).add((entry.key, parts.last));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Árbol de habilidades', style: hudTitle(21)),
        Text(
          'Cada nivel ofrece tres opciones. Repite una habilidad para subir de rango.',
          style: hudLetter(13, hudMuted),
        ),
        const SizedBox(height: 7),
        for (final branch in groups.entries)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _branch(branch.key, branch.value, learned),
          ),
      ],
    );
  }

  Widget _branch(
    String branch,
    List<(String, String)> skills,
    List<String> learned,
  ) {
    final blocked =
        branch == 'Divinidad' && sim.affinity < 0 ||
        branch == 'Corrupción' && sim.affinity > 0;
    final color = branch == 'Corrupción'
        ? hudTwilight
        : branch == 'Divinidad'
        ? hudGold
        : hudCyan;
    return HudTablet(
      padding: const EdgeInsets.all(8),
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                blocked ? Icons.lock_outline : Icons.account_tree_outlined,
                color: color,
                size: 18,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  blocked ? '$branch · afinidad opuesta' : branch,
                  style: hudTitle(18, color),
                ),
              ),
            ],
          ),
          for (final (key, effect) in skills)
            Padding(
              padding: const EdgeInsets.only(left: 9),
              child: Row(
                children: [
                  SizedBox(
                    width: 16,
                    height: 42,
                    child: CustomPaint(painter: _Twig(color)),
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$key · rango ${learned.where((x) => x == key).length}',
                          style: hudLetter(13, hudCream, true),
                        ),
                        Text(effect, style: hudLetter(12, hudMuted)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Twig extends CustomPainter {
  const _Twig(this.color);
  final Color color;
  @override
  bool shouldRepaint(_Twig old) => old.color != color;
  @override
  void paint(Canvas c, Size size) {
    final p = Paint()..color = color.withAlpha(140);
    c.drawLine(Offset.zero, Offset(0, size.height), p);
    c.drawLine(
      Offset(0, size.height / 2),
      Offset(size.width, size.height / 2),
      p,
    );
    c.drawCircle(Offset(size.width, size.height / 2), 2.5, p);
  }
}
