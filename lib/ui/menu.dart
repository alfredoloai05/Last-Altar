import 'dart:math' as math;
import 'package:material_ui/material_ui.dart' hide Simulation;
import '../data/archive.dart';
import '../game/simulation.dart';
import '../render/scene.dart';
import 'journal.dart' show Bestiary;
import 'kit.dart';
import 'bronze.dart';
import 'relics.dart';

const modes = ['Aprendiz', 'Héroe', 'Pesadilla', 'Caos'];
const _modeTone = [
  Color(0xff8fe2b3),
  gold,
  Color(0xffff9385),
  Color(0xffd49bff),
];
const modeHelp = [
  'Recursos abundantes y enemigos más débiles.',
  'La defensa exige planificar cada jornada.',
  'Menos suministros y asedios implacables.',
  'Fuerza y condiciones imprevisibles cada noche.',
];

class Horizon extends StatefulWidget {
  const Horizon(this.data, {super.key});
  final Data? data;
  @override
  State<Horizon> createState() => _HorizonState();
}

class _HorizonState extends State<Horizon> with SingleTickerProviderStateMixin {
  late final anim = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 16),
  )..repeat();
  @override
  void dispose() {
    anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final int affinity = widget.data?['affinity'] ?? 0;
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          'assets/horizon.webp',
          fit: BoxFit.cover,
          alignment: const Alignment(.5, 0),
        ),
        if (affinity != 0)
          ColoredBox(
            color: (affinity > 0 ? gold : const Color(0xff6d1dac)).withValues(
              alpha: .23 * affinity.abs() / 100,
            ),
          ),
        CustomPaint(
          painter: _Sparks(anim, widget.data?['night'] == true, affinity),
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xe3091121), Color(0x98051020), Color(0x0007060b)],
              stops: [0, .32, .66],
            ),
          ),
        ),
      ],
    );
  }
}

class _Sparks extends CustomPainter {
  _Sparks(this.t, this.night, this.affinity) : super(repaint: t);
  final Animation<double> t;
  final bool night;
  final int affinity;
  @override
  void paint(Canvas c, Size size) {
    final f = t.value;
    final p = Paint()
      ..color = Color(
        0xff071844,
      ).withValues(alpha: (night ? .4 : .12) + .1 * math.sin(f * math.pi * 2));
    c.drawRect(Offset.zero & size, p);
    for (var i = 0; i < 50; i++) {
      final phase = (f * (i % 3 + 1) + i * .372) % 1;
      p.color = (affinity < 0 ? const Color(0xffdab2ff) : gold).withValues(
        alpha: .78 * math.sin(math.pi * phase),
      );
      c.drawCircle(
        Offset(
          size.width * ((.51 + i * .316) % 1) + 13 * math.sin(phase * 7),
          size.height * (1 - phase * .87),
        ),
        i % 3 == 0 ? 1.5 : .8,
        p,
      );
    }
  }

  @override
  bool shouldRepaint(_Sparks old) =>
      old.night != night || old.affinity != affinity;
}

class TitleMenu extends StatelessWidget {
  const TitleMenu(this.archive, this.open, this.resume, {super.key});
  final Archive archive;
  final ValueChanged<String> open;
  final ValueChanged<int> resume;
  static int? newest(Archive archive) {
    final keys = archive.slots.keys.toList()
      ..sort(
        (a, b) => (archive.slots[b]!['savedAt'] ?? 0).compareTo(
          archive.slots[a]!['savedAt'] ?? 0,
        ),
      );
    return keys.firstOrNull;
  }

  @override
  Widget build(BuildContext context) {
    final latest = newest(archive);
    final save = archive.slots[latest];
    return SafeArea(
      child: LayoutBuilder(
        builder: (_, box) {
          final compact = box.maxHeight < 385;
          final width = math.min(440.0, box.maxWidth * .48);
          final buttons = math.min(336.0, width - 8);
          return Align(
            alignment: const Alignment(-.88, 0),
            child: SizedBox(
              width: width,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Image.asset(
                      'assets/title.webp',
                      fit: BoxFit.contain,
                      width: width,
                      height: width * .31,
                      semanticLabel: 'Last Altar',
                    ),
                  ),
                  SizedBox(
                    width: buttons,
                    child: Column(
                      children: [
                        const Row(
                          children: [
                            Expanded(child: Divider(color: Color(0x90997339))),
                            Padding(
                              padding: EdgeInsets.symmetric(horizontal: 12),
                              child: Text(
                                'EL ÚLTIMO ALTAR',
                                style: TextStyle(
                                  fontSize: 12,
                                  letterSpacing: 3.1,
                                  color: gold,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Expanded(child: Divider(color: Color(0x90997339))),
                          ],
                        ),
                        SizedBox(height: compact ? 10 : 21),
                        if (save != null) ...[
                          Bronze(
                            Row(
                              children: [
                                SizedBox.square(
                                  dimension: compact ? 50 : 66,
                                  child: HeroPortrait(
                                    appearance: save['extra'],
                                    affinity: save['affinity'] ?? 0,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          '${save['extra']['name']}   ·   Nv. ${save['level']}',
                                          style: book(20, pearl),
                                        ),
                                      ),
                                      FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          _when(save),
                                          style: small.copyWith(color: gold),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Sigil(
                                  save['night'] == true ? 'dusk' : 'wreath',
                                  size: compact ? 26 : 36,
                                ),
                                const SizedBox(width: 14),
                              ],
                            ),
                            tint: const Color(0xc2071021),
                          ),
                          const SizedBox(height: 6),
                        ],
                        Rune(
                          latest == null ? 'Nueva campaña' : 'Continuar',
                          latest == null
                              ? () => open('slots')
                              : () => resume(latest),
                          art: const Sigil('altar', size: 36),
                          fontSize: 18,
                          height: compact ? 48 : 56,
                          width: buttons,
                          lit: true,
                        ),
                        if (latest != null) ...[
                          const SizedBox(height: 6),
                          Rune(
                            'Campañas',
                            () => open('slots'),
                            art: const Sigil('library'),
                            height: compact ? 42 : 46,
                            width: buttons,
                          ),
                        ],
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Expanded(
                              child: Rune(
                                'Legado',
                                () => open('stats'),
                                art: const Sigil('trophy', size: 26),
                                height: compact ? 42 : 46,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Rune(
                                'Ajustes',
                                () => open('options'),
                                art: const Sigil('gear', size: 26),
                                height: compact ? 42 : 46,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: compact ? 6 : 16),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

String _when(Data save) =>
    '${save['night'] == true ? 'Noche' : 'Día'} ${save['day']}   ·   ${save['difficulty']}';

class Slots extends StatelessWidget {
  const Slots(this.archive, this.select, this.back, {super.key});
  final Archive archive;
  final ValueChanged<int> select;
  final VoidCallback back;
  @override
  Widget build(BuildContext context) => Tablet(
    'Tus campañas',
    back,
    SizedBox(
      height: 300,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (int i = 1; i <= 3; i++) ...[
            if (i > 1) const SizedBox(width: 10),
            Expanded(child: _slot(i, archive.slots[i])),
          ],
        ],
      ),
    ),
    footer: const Text(
      'Si cae el altar, tu mundo desaparece. Conservas tus estadísticas y tu bestiario.',
      style: small,
      textAlign: TextAlign.center,
    ),
  );

  Widget _slot(int i, Data? save) {
    final empty = save == null;
    return Bronze(
      Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              'CAMPAÑA   ${['I', 'II', 'III'][i - 1]}',
              style: small.copyWith(
                letterSpacing: 2,
                color: gold,
                fontSize: 12,
              ),
            ),
          ),
          Expanded(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  colors: [
                    empty
                        ? const Color(0x494380ac)
                        : save['affinity'] < 0
                        ? const Color(0x885d42a0)
                        : const Color(0x776597af),
                    Colors.transparent,
                  ],
                ),
              ),
              child: Center(
                child: empty
                    ? const Opacity(
                        opacity: .68,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Sigil('temple', size: 86),
                        ),
                      )
                    : HeroPortrait(
                        appearance: save['extra'],
                        affinity: save['affinity'] ?? 0,
                      ),
              ),
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              empty
                  ? 'Espacio libre'
                  : "${save['extra']['name']}  ·  Nv. ${save['level']}",
              style: book(20, pearl),
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(empty ? 'Nueva realidad' : _when(save), style: small),
          ),
          const SizedBox(height: 8),
          Rune(
            empty ? 'Crear' : 'Continuar',
            () => select(i),
            lit: !empty,
            width: double.infinity,
            icon: empty ? Icons.add : Icons.play_arrow,
          ),
        ],
      ),
      active: !empty,
      inset: const EdgeInsets.symmetric(horizontal: 9, vertical: 10),
      tint: const Color(0xd5081326),
    );
  }
}

class ForgeHero extends StatefulWidget {
  const ForgeHero(this.back, this.start, {super.key, this.outfit = 0});
  final int outfit;
  final VoidCallback back;
  final void Function(Data, String) start;
  @override
  State<ForgeHero> createState() => _ForgeHeroState();
}

class _ForgeHeroState extends State<ForgeHero> {
  final data = <String, dynamic>{
    'gender': 0,
    'skin': 1,
    'hair': 0,
    'face': 0,
    'weapon': 'Puños',
  };
  final name = TextEditingController();
  int mode = 0;
  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  Widget cycle(String title, String key, List<String> options) {
    void step(int n) => setState(() {
      data[key] = (data[key] + n) % options.length;
    });
    final colors = switch (key) {
      'skin' => const [
        0xffffdfbf,
        0xffdea478,
        0xffb67851,
        0xff955333,
        0xff60342a,
      ],
      'hair' => const [0xff1d1729, 0xff764027, 0xff373045, 0xffb9512e],
      _ => const <int>[],
    };
    return Padding(
      padding: const EdgeInsets.only(top: 5),
      child: Bronze(
        Row(
          children: [
            const SizedBox(width: 10),
            Expanded(flex: 4, child: Text(title, style: small)),
            IconButton(
              tooltip: '$title anterior',
              onPressed: () => step(-1),
              icon: const Icon(Icons.chevron_left, color: gold),
            ),
            Expanded(
              flex: 6,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  children: [
                    if (colors.isNotEmpty) ...[
                      Container(
                        width: 15,
                        height: 15,
                        decoration: BoxDecoration(
                          color: Color(colors[data[key]]),
                          shape: BoxShape.circle,
                          border: Border.all(color: gold),
                        ),
                      ),
                      const SizedBox(width: 7),
                    ],
                    Text(
                      options[data[key]],
                      style: const TextStyle(color: pearl, fontSize: 14),
                    ),
                  ],
                ),
              ),
            ),
            IconButton(
              tooltip: '$title siguiente',
              onPressed: () => step(1),
              icon: const Icon(Icons.chevron_right, color: gold),
            ),
          ],
        ),
        tint: const Color(0xff0c162b),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Tablet(
    'Crea tu héroe',
    widget.back,
    Row(
      children: [
        Expanded(
          flex: 4,
          child: Column(
            children: [
              Expanded(
                child: LayoutBuilder(
                  builder: (context, bounds) {
                    final u = math.min(
                      bounds.maxWidth / 70,
                      bounds.maxHeight / 78,
                    );
                    return Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox.expand(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: RadialGradient(
                                colors: [Color(0x505982af), Color(0x00132a46)],
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          width: 52 * u,
                          height: 17.5 * u,
                          top: bounds.maxHeight / 2 + 12 * u,
                          child: Image.asset(
                            'assets/hero_dais.webp',
                            cacheWidth: 520,
                          ),
                        ),
                        Positioned(
                          width: 62 * u,
                          height: 64 * u,
                          top: bounds.maxHeight / 2 - 39 * u,
                          child: HeroPortrait(
                            appearance: {...data, 'outfit': widget.outfit},
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    tooltip: 'Dificultad anterior',
                    onPressed: () =>
                        setState(() => mode = (mode - 1) % modes.length),
                    icon: const Icon(Icons.chevron_left, color: gold),
                  ),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        modes[mode],
                        style: book(22, _modeTone[mode]),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Dificultad siguiente',
                    onPressed: () =>
                        setState(() => mode = (mode + 1) % modes.length),
                    icon: const Icon(Icons.chevron_right, color: gold),
                  ),
                ],
              ),
              Text(modeHelp[mode], textAlign: TextAlign.center, style: small),
            ],
          ),
        ),
        const SizedBox(width: 18),
        Expanded(
          flex: 7,
          child: SingleChildScrollView(
            child: Column(
              children: [
                TextField(
                  controller: name,
                  maxLength: 18,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    isDense: true,
                    border: OutlineInputBorder(),
                    prefixIcon: Padding(
                      padding: EdgeInsets.all(7),
                      child: Sigil('scroll', size: 24),
                    ),
                    labelText: 'Nombre',
                    hintText: 'Aster',
                    counterText: '',
                  ),
                ),
                cycle('Género', 'gender', ['Hombre', 'Mujer']),
                cycle('Piel', 'skin', [
                  'Marfil',
                  'Arena',
                  'Cobre',
                  'Bronce',
                  'Ébano',
                ]),
                cycle('Cabello', 'hair', [
                  'Azabache',
                  'Castaño',
                  'Oscuro',
                  'Cobrizo',
                ]),
                cycle('Rasgos', 'face', ['I', 'II', 'III', 'IV']),
              ],
            ),
          ),
        ),
      ],
    ),
    footer: Rune(
      'Encender la llama',
      () => widget.start({
        ...data,
        'name': name.text.trim().isEmpty ? 'Aster' : name.text.trim(),
      }, modes[mode]),
      art: const Sigil('flame'),
      lit: true,
    ),
  );
}

class Legacy extends StatelessWidget {
  const Legacy(this.stats, this.close, {super.key});
  final Data stats;
  final VoidCallback close;
  @override
  Widget build(BuildContext context) {
    final minutes = ((stats['elapsed'] ?? 0) / 60).floor();
    return Tablet(
      'Legado de los mundos',
      close,
      SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Récord de noches', style: book(19)),
            const SizedBox(height: 6),
            Row(
              children: [
                for (final (i, m) in modes.indexed)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: Bronze(
                        Column(
                          children: [
                            Text(
                              m,
                              style: small.copyWith(
                                color: _modeTone[i],
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text('${stats[m] ?? 0}', style: book(28, pearl)),
                          ],
                        ),
                        inset: const EdgeInsets.symmetric(vertical: 7),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 15,
              runSpacing: 8,
              children: [
                for (final (k, label, glyph) in const [
                  ('kills', 'Bajas', 'helmet'),
                  ('bosses', 'Jefes', 'wreath'),
                  ('built', 'Obras', 'tower'),
                  ('deaths', 'Muertes', 'ritual'),
                  ('loot', 'Recursos', 'chest'),
                  ('elapsed', 'Tiempo', 'clock'),
                ])
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Sigil(glyph, size: 24),
                      const SizedBox(width: 5),
                      Text('$label  ', style: small),
                      Text(
                        k == 'elapsed'
                            ? '${minutes ~/ 60} h ${minutes % 60} min'
                            : '${stats[k] ?? 0}',
                        style: small.copyWith(
                          color: pearl,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
            const Divider(height: 24, color: Color(0x887e6a44)),
            Text('Bestiario', style: book(21)),
            const SizedBox(height: 8),
            Bestiary(seen: (stats['bestiary'] as List).cast<String>()),
          ],
        ),
      ),
    );
  }
}

class Settings extends StatelessWidget {
  const Settings(this.data, this.change, this.back, {super.key});
  final Data data;
  final void Function(String, dynamic) change;
  final VoidCallback back;
  @override
  Widget build(BuildContext context) => Tablet(
    'Ajustes',
    back,
    Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _title('horn', 'Sonido'),
                _switch('music', 'Música'),
                _switch('fx', 'Efectos de sonido'),
                _switch('haptics', 'Vibración de combate'),
                const SizedBox(height: 12),
                _title('clock', 'Rendimiento'),
                _switch('auto', 'Calidad adaptativa'),
                if (data['auto'] == false) ...[
                  _switch('shadows', 'Sombras'),
                  _switch('particles', 'Partículas'),
                  ListEntry(
                    'Límite de FPS',
                    '',
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final fps in [30, 60])
                          Padding(
                            padding: const EdgeInsets.only(left: 3),
                            child: Rune(
                              '$fps',
                              () => change('fps', fps),
                              lit: (data['fps'] ?? 60) == fps,
                            ),
                          ),
                      ],
                    ),
                  ),
                ] else
                  const Text(
                    'Las sombras, las partículas y los FPS se ajustan al rendimiento del dispositivo.',
                    style: small,
                  ),
                TextButton(
                  onPressed: () => showLicensePage(
                    context: context,
                    applicationName: 'LAST ALTAR',
                  ),
                  child: const Text(
                    'Licencias de software y tipografía',
                    style: TextStyle(color: gold, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        ),
        const VerticalDivider(width: 28, color: Color(0x887e6a44)),
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _title('helmet', 'Aspectos'),
                const SizedBox(height: 6),
                const Text(
                  'Todos son gratuitos y conservan las mismas estadísticas.',
                  style: small,
                ),
                _style('outfit', 'Héroe'),
                _style('style', 'Fortaleza'),
              ],
            ),
          ),
        ),
      ],
    ),
  );
  Widget _title(String icon, String label) => Row(
    children: [
      Sigil(icon, size: 27),
      const SizedBox(width: 9),
      Expanded(child: Text(label, style: book(21))),
    ],
  );

  Widget _switch(String key, String label) => ListEntry(
    label,
    '',
    Switch(
      activeThumbColor: gold,
      activeTrackColor: const Color(0xff715132),
      value: data[key] != false,
      onChanged: (v) => change(key, v),
    ),
  );

  Widget _style(String key, String label) {
    final int id = data[key] ?? 0;
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Bronze(
        Row(
          children: [
            SizedBox.square(
              dimension: 78,
              child: key == 'style'
                  ? fortressPortrait(id, 0)
                  : HeroPortrait(appearance: {'outfit': id}),
            ),
            Expanded(
              child: Column(
                children: [
                  Text(label, style: book(18)),
                  Row(
                    children: [
                      IconButton(
                        tooltip: '$label anterior',
                        onPressed: () => change(key, (id - 1) % 3),
                        icon: const Icon(Icons.chevron_left, color: gold),
                      ),
                      Expanded(
                        child: Text(
                          ['Olimpo', 'Bronce de Ares', 'Marea de Poseidón'][id],
                          textAlign: TextAlign.center,
                          style: small.copyWith(color: pearl),
                        ),
                      ),
                      IconButton(
                        tooltip: '$label siguiente',
                        onPressed: () => change(key, (id + 1) % 3),
                        icon: const Icon(Icons.chevron_right, color: gold),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        inset: const EdgeInsets.symmetric(vertical: 8, horizontal: 3),
      ),
    );
  }
}
