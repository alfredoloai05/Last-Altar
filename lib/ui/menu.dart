import 'dart:math' as math;
import 'package:material_ui/material_ui.dart' hide Simulation;
import '../data/archive.dart';
import '../game/simulation.dart';
import '../render/scene.dart';
import 'journal.dart' show Bestiary;
import 'kit.dart';

const modes = ['Aprendiz', 'Héroe', 'Pesadilla', 'Caos'];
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
    return SafeArea(
      child: LayoutBuilder(
        builder: (_, box) {
          final width = math.min(470.0, box.maxWidth * .49);
          return Align(
            alignment: const Alignment(-.88, 0),
            child: SizedBox(
              width: width,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: SizedBox(
                  width: 420,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Image.asset(
                        'assets/title.webp',
                        width: 415,
                        height: 135,
                        fit: BoxFit.contain,
                        semanticLabel: 'Last Altar',
                      ),
                      const Text(
                        'E L   Ú L T I M O   A L T A R',
                        style: TextStyle(
                          color: gold,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 27),
                      Rune(
                        latest == null ? 'Nueva campaña' : 'Continuar',
                        latest == null
                            ? () => open('slots')
                            : () => resume(latest),
                        icon: Icons.play_arrow,
                        width: 255,
                        lit: true,
                      ),
                      if (latest != null) ...[
                        const SizedBox(height: 8),
                        Rune(
                          'Campañas',
                          () => open('slots'),
                          icon: Icons.auto_stories_outlined,
                          width: 255,
                        ),
                      ],
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Rune(
                            'Legado',
                            () => open('stats'),
                            icon: Icons.shield_outlined,
                            width: 123,
                          ),
                          const SizedBox(width: 9),
                          Rune(
                            'Ajustes',
                            () => open('options'),
                            icon: Icons.settings_outlined,
                            width: 123,
                          ),
                        ],
                      ),
                      const SizedBox(height: 15),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class Slots extends StatelessWidget {
  const Slots(this.archive, this.select, this.back, {super.key});
  final Archive archive;
  final ValueChanged<int> select;
  final VoidCallback back;
  @override
  Widget build(BuildContext context) => Tablet(
    'Tus campañas',
    back,
    SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (int i = 1; i <= 3; i++) _row(i, archive.slots[i]),
          const Divider(),
          const Text(
            'Cuando cae el altar, su universo desaparece. Solo se conservan las estadísticas y el bestiario.',
            style: small,
          ),
        ],
      ),
    ),
    width: 640,
  );
  Widget _row(int i, Data? s) => ListEntry(
    '${['I', 'II', 'III'][i - 1]}    ${s?['extra']['name'] ?? "Espacio libre"}',
    s == null
        ? 'Nueva realidad'
        : '${s['difficulty']}   ·   ${s['night'] ? "Noche" : "Día"} ${s['day']}   ·   Nivel ${s['level']}',
    Rune(s == null ? 'Crear' : 'Continuar', () => select(i), lit: s != null),
  );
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
    return Row(
      children: [
        Expanded(flex: 4, child: Text(title, style: small)),
        IconButton(
          tooltip: '$title anterior',
          onPressed: () => step(-1),
          icon: const Icon(Icons.chevron_left, color: gold),
        ),
        Expanded(
          flex: 6,
          child: Text(
            options[data[key]],
            textAlign: TextAlign.center,
            style: const TextStyle(color: pearl, fontSize: 14),
          ),
        ),
        IconButton(
          tooltip: '$title siguiente',
          onPressed: () => step(1),
          icon: const Icon(Icons.chevron_right, color: gold),
        ),
      ],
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
                      bounds.maxHeight / 64,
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
                      child: Text(modes[mode], style: book(22)),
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
            Wrap(
              spacing: 18,
              runSpacing: 6,
              children: [for (final m in modes) Text('$m   ${stats[m] ?? 0}')],
            ),
            const Divider(),
            Wrap(
              spacing: 18,
              runSpacing: 6,
              children: [
                for (final (k, label) in [
                  ('kills', 'Bajas'),
                  ('bosses', 'Jefes'),
                  ('built', 'Obras'),
                  ('deaths', 'Muertes'),
                  ('loot', 'Recursos'),
                ])
                  Text('$label   ${stats[k] ?? 0}'),
                Text('Tiempo   ${minutes ~/ 60} h ${minutes % 60} min'),
              ],
            ),
            const SizedBox(height: 18),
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
    SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (k, label) in [
            ('music', 'Música'),
            ('fx', 'Efectos de sonido'),
            ('auto', 'Calidad adaptativa'),
            if (data['auto'] == false) ...[
              ('shadows', 'Sombras'),
              ('particles', 'Partículas'),
            ],
          ])
            ListEntry(
              label,
              '',
              Switch(value: data[k] != false, onChanged: (v) => change(k, v)),
            ),
          if (data['auto'] == false)
            ListEntry(
              'Límite de FPS',
              '',
              Wrap(
                spacing: 6,
                children: [
                  for (final fps in [30, 60])
                    Rune(
                      '$fps',
                      () => change('fps', fps),
                      lit: (data['fps'] ?? 60) == fps,
                    ),
                ],
              ),
            )
          else
            const Text(
              'El juego ajusta sombras, partículas y frecuencia de dibujo al rendimiento del dispositivo.',
              style: small,
            ),
          const SizedBox(height: 14),
          const Divider(),
          Text('Aspectos', style: book(20)),
          const Text(
            'Elige el aspecto del héroe y de la fortaleza por separado. Todos son gratuitos y conservan las mismas estadísticas.',
            style: small,
          ),
          for (final (k, label) in [
            ('outfit', 'Héroe'),
            ('style', 'Fortaleza'),
          ])
            Row(
              children: [
                SizedBox.square(
                  dimension: 68,
                  child: k == 'style'
                      ? fortressPortrait(data[k] ?? 0, 0)
                      : HeroPortrait(
                          appearance: {'outfit': data[k] ?? 0},
                          affinity: 0,
                        ),
                ),
                Expanded(
                  child: ListEntry(
                    label,
                    ['Olimpo', 'Bronce de Ares', 'Marea de Poseidón'][data[k] ??
                        0],
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: '$label anterior',
                          onPressed: () => change(k, ((data[k] ?? 0) - 1) % 3),
                          icon: const Icon(Icons.chevron_left, color: gold),
                        ),
                        IconButton(
                          tooltip: '$label siguiente',
                          onPressed: () => change(k, ((data[k] ?? 0) + 1) % 3),
                          icon: const Icon(Icons.chevron_right, color: gold),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          TextButton(
            onPressed: () => showLicensePage(
              context: context,
              applicationName: 'LAST ALTAR',
            ),
            child: const Text('Licencias de software y tipografía'),
          ),
        ],
      ),
    ),
    width: 560,
  );
}
