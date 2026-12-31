import 'dart:math' as math;
import 'package:material_ui/material_ui.dart' hide Simulation;
import '../data/archive.dart';
import '../game/simulation.dart';
import '../render/scene.dart';
import 'journal.dart' show Bestiary;
import 'kit.dart';
import 'bronze.dart';
import 'relics.dart';

export 'title_menu.dart' show Horizon, TitleMenu;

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

String _when(Data save) =>
    '${save['night'] == true ? 'Noche' : 'Día'} ${save['day']}   ·   ${save['difficulty']}';

class Slots extends StatelessWidget {
  const Slots(
    this.archive,
    this.select,
    this.back, {
    super.key,
    this.onChallenge,
  });
  final VoidCallback? onChallenge;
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
    footer: Row(
      children: [
        Expanded(
          child: Text(
            MediaQuery.sizeOf(context).height < 380
                ? 'Solo la caída del altar acaba con tu mundo.'
                : 'Si cae el altar, tu mundo desaparece. El Legado conserva la crónica, las estadísticas y el bestiario.',
            style: small,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (onChallenge != null && archive.slots.length < 3) ...[
          const SizedBox(width: 10),
          Rune('Código de reto', onChallenge, icon: Icons.flag_outlined),
        ],
      ],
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
  const Legacy(this.stats, this.close, {super.key, this.onChronicles});
  final VoidCallback? onChronicles;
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
      footer: onChronicles == null
          ? null
          : Rune(
              'Crónicas de campaña',
              onChronicles,
              art: const Sigil('scroll', size: 26),
              lit: true,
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
                if (data['music'] != false)
                  _level('musicLevel', 'Banda sonora'),
                _switch('fx', 'Efectos de sonido'),
                if (data['fx'] != false) ...[
                  _level('effectsLevel', 'Combate y avisos'),
                  _level('airLevel', 'Viento y lluvia'),
                ],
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
                _title('scroll', 'Accesibilidad'),
                _switch('motion', 'Animaciones y sacudidas'),
                _switch('contrast', 'Contraste alto', initial: false),
                _switch('larger', 'Texto de menús más grande', initial: false),
                _switch(
                  'dodgePause',
                  'Pausa en esquiva perfecta',
                  initial: false,
                ),
                _switch('replay', 'Repetición local', initial: false),
                const Text(
                  'Guarda hasta 6 s en memoria. Mírala en Pausa o al caer el altar. Se borra al salir de la partida.',
                  style: small,
                ),
                const SizedBox(height: 14),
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

  Widget _level(String key, String label) {
    final value = (data[key] as num? ?? 80).toDouble().clamp(0.0, 100.0);
    return Column(
      children: [
        Row(
          children: [
            Expanded(child: Text(label, style: small)),
            Text('${value.round()} %', style: small.copyWith(color: gold)),
          ],
        ),
        Semantics(
          label: label,
          child: Slider(
            value: value,
            max: 100,
            divisions: 10,
            activeColor: gold,
            onChanged: (v) {
              if (v != value) change(key, v.round());
            },
          ),
        ),
      ],
    );
  }

  Widget _switch(String key, String label, {bool initial = true}) => ListEntry(
    label,
    '',
    Switch(
      activeThumbColor: gold,
      activeTrackColor: const Color(0xff715132),
      value: data[key] as bool? ?? initial,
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
