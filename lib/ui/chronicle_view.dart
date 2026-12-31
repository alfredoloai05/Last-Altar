import 'package:material_ui/material_ui.dart' hide Simulation;

import '../data/archive.dart';
import '../data/souvenirs.dart';
import 'challenge.dart';
import 'souvenirs.dart';
import '../game/simulation.dart';
import 'bronze.dart';
import 'hud_kit.dart';
import 'kit.dart';
import 'relics.dart';
import 'venue.dart';

String _nights(RunChronicle run) =>
    run.nights == 1 ? '1 noche' : '${run.nights} noches';

class ChronicleList extends StatefulWidget {
  const ChronicleList({
    super.key,
    required this.db,
    required this.close,
    required this.select,
  });
  final Archive db;
  final VoidCallback close;
  final ValueChanged<RunChronicle> select;

  @override
  State<ChronicleList> createState() => _ChronicleListState();
}

class _ChronicleListState extends State<ChronicleList> {
  static const batch = 12;
  int offset = 0;
  late Future<List<RunChronicle>> entries = _load();
  Future<List<RunChronicle>> _load() =>
      widget.db.chronicles(offset: offset, limit: batch + 1);

  void _page(int value) => setState(() {
    offset = value;
    entries = _load();
  });

  @override
  Widget build(BuildContext context) => Tablet(
    'Crónicas de campaña',
    widget.close,
    FutureBuilder<List<RunChronicle>>(
      future: entries,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('No se pudieron leer las crónicas.', style: small),
              Rune('Volver a intentar', () => _page(offset)),
            ],
          );
        }
        final list = snapshot.requireData;
        if (list.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(20),
            child: Text(
              'Cuando caiga un altar, aquí podrás releer su historia y volver a intentar la misma semilla.',
              style: small,
              textAlign: TextAlign.center,
            ),
          );
        }
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: ListView.separated(
                key: ValueKey(offset),
                shrinkWrap: true,
                itemCount: list.length.clamp(0, batch),
                separatorBuilder: (_, _) => const SizedBox(height: 6),
                itemBuilder: (_, i) {
                  final run = list[i];
                  return BronzeButton(
                    Row(
                      children: [
                        const Sigil('altar', size: 42),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${run.heroName ?? 'Guardián'}  ·  ${run.difficulty}',
                                style: book(20, pearl),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                'Semilla ${run.seed}  ·  ${run.duration}',
                                style: small,
                              ),
                              Text(
                                run.achievement,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: hudLetter(13, hudCyan),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(_nights(run), style: book(21)),
                        const Icon(Icons.chevron_right, color: gold),
                      ],
                    ),
                    () => widget.select(run),
                    inset: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 9,
                    ),
                  );
                },
              ),
            ),
            if (offset > 0 || list.length > batch)
              Row(
                children: [
                  Expanded(
                    child: HudAction(
                      'Más recientes',
                      Icons.chevron_left,
                      offset > 0 ? () => _page(offset - batch) : null,
                    ),
                  ),
                  Expanded(
                    child: HudAction(
                      'Anteriores',
                      Icons.chevron_right,
                      list.length > batch ? () => _page(offset + batch) : null,
                    ),
                  ),
                ],
              ),
          ],
        );
      },
    ),
  );
}

/// Reads only the saved summary. Watching a past world never loads a slot.
class ChroniclePage extends StatefulWidget {
  const ChroniclePage({
    super.key,
    required this.run,
    required this.close,
    required this.repeat,
    required this.newWorld,
    this.moments,
    this.canStart = true,
    this.archived = false,
  });
  final RunChronicle run;
  final VoidCallback close, newWorld;
  final ValueChanged<RunChronicle> repeat;
  final LastMoments? moments;
  final bool canStart, archived;
  @override
  State<ChroniclePage> createState() => _ChroniclePageState();
}

class _ChroniclePageState extends State<ChroniclePage> {
  bool details = false;
  RunChronicle get run => widget.run;
  List<(String, String, int)> get metrics => [
    ('helmet', 'Bajas', run.kills),
    ('wreath', 'Jefes', run.bosses),
    ('tower', 'Obras', run.built),
    ('chest', 'Hallazgos', run.finds),
    ('scroll', 'Decisiones', run.decisions),
    ('ritual', 'Caídas', run.deaths),
  ];

  Widget _hero() => ClipRRect(
    borderRadius: BorderRadius.circular(6),
    child: Stack(
      fit: StackFit.expand,
      children: [
        Venue.eclipse.illustration(focus: const Alignment(-.58, 0)),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xc2030b1d),
                Color(0x25030b1d),
                Color(0xe9050d1e),
                Color(0xff081225),
              ],
              stops: [0, .28, .68, 1],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 9, 12, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '${run.difficulty.toUpperCase()}    ·    NV. ${run.level}',
                  style: hudLetter(
                    12,
                    hudCream,
                    true,
                  ).copyWith(letterSpacing: 1.25),
                ),
              ),
              const Spacer(),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(_nights(run), style: book(39)),
              ),
              if (run.heroName != null)
                Text(
                  run.heroName!,
                  style: hudLetter(15, hudCream, true),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              const SizedBox(height: 6),
              Text('Semilla ${run.seed}', style: hudLetter(12, hudMuted)),
              Text(
                'Tiempo  ·  ${run.duration}',
                style: hudLetter(12, hudMuted),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _entry(String title, String contents, Color color) => Padding(
    padding: const EdgeInsets.only(bottom: 9),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: hudLetter(13, color, true)),
        const SizedBox(height: 3),
        Text(contents, style: hudLetter(14, hudCream).copyWith(height: 1.22)),
      ],
    ),
  );

  Widget _body() => SingleChildScrollView(
    key: ValueKey(details),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!details) ...[
          _entry(
            run.lastAttack == null
                ? 'Última guardia'
                : 'Último golpe  ·  ${run.lastAttack}',
            run.summary,
            hudRose,
          ),
          _entry(
            run.hasAchievement ? 'Mayor logro' : 'Tu recorrido',
            run.achievement,
            hudGold,
          ),
          _entry('Para la próxima defensa', run.tip, hudCyan),
        ] else ...[
          Wrap(
            spacing: 14,
            runSpacing: 5,
            children: [
              for (final (icon, label, count) in metrics)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Sigil(icon, size: 22),
                    const SizedBox(width: 4),
                    Text(
                      '$label  $count',
                      style: hudLetter(13, hudCream, true),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 10),
          if (run.cityRank case final rank?)
            _entry(
              'Rango alcanzado · $rank',
              'Talleres · ${run.workshops}     Baluartes · ${run.bastions}',
              hudCyan,
            ),
          if (run.lastDecision case final choice?)
            _entry('Última decisión', choice, hudTwilight),
          Text('Hitos de la campaña', style: hudLetter(14, hudGold, true)),
          if (run.milestones.isEmpty)
            const Text('Todavía no se habían registrado hitos.', style: small),
          for (final line in run.milestones.reversed)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(line, style: hudLetter(13, hudCream)),
            ),
          if (run.fallenGuards.isNotEmpty) ...[
            const Divider(color: Color(0x66735532), height: 20),
            _entry(
              'Guardias caídos',
              run.fallenGuards.reversed.join('\n'),
              hudGold,
            ),
          ],
          if (run.fallenCompanions.isNotEmpty) ...[
            const Divider(color: Color(0x66735532), height: 20),
            _entry(
              'Compañeros caídos',
              run.fallenCompanions.reversed.join('\n'),
              hudGold,
            ),
          ],
        ],
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => Tablet(
    widget.archived ? 'Crónica del último altar' : 'El altar ha caído',
    widget.close,
    LayoutBuilder(
      builder: (_, box) => Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(width: box.maxWidth * .36, child: _hero()),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _body()),
                if (!widget.canStart)
                  const Text('Los tres espacios están ocupados.', style: small),
                Row(
                  children: [
                    Expanded(
                      child: HudAction.illustrated(
                        details ? 'Resumen' : 'Hitos y cifras',
                        const Sigil('scroll', size: 22),
                        () => setState(() => details = !details),
                      ),
                    ),
                    if (widget.moments?.available == true)
                      HudAction(
                        'Últimos instantes',
                        Icons.replay,
                        () => showMoments(context, widget.moments!),
                        tooltip: true,
                      ),
                    Expanded(
                      child: HudAction.illustrated(
                        'Ficha',
                        const Sigil('wreath', size: 22),
                        () => showDialog<void>(
                          context: context,
                          builder: (_) => _CardPreview(run),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    ),
    footer: Row(
      children: [
        Expanded(
          child: HudAction(
            widget.archived ? 'Crónicas' : 'Volver al menú',
            Icons.arrow_back,
            widget.close,
          ),
        ),
        Expanded(
          child: HudAction(
            'Nuevo mundo',
            Icons.add,
            widget.canStart ? widget.newWorld : null,
          ),
        ),
        Expanded(
          child: HudAction(
            'Repetir semilla',
            Icons.replay,
            widget.canStart ? () => widget.repeat(run) : null,
            emphasis: widget.canStart,
          ),
        ),
      ],
    ),
    width: 850,
  );
}

class _CardPreview extends StatefulWidget {
  const _CardPreview(this.run);
  final RunChronicle run;
  @override
  State<_CardPreview> createState() => _CardPreviewState();
}

class _CardPreviewState extends State<_CardPreview> {
  final target = GlobalKey();
  int style = 0;
  bool private = true;
  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xfa060e1f),
    child: SafeArea(
      minimum: const EdgeInsets.all(8),
      child: Row(
        children: [
          Expanded(
            child: InteractiveViewer(
              maxScale: 4,
              child: Center(
                child: FittedBox(
                  child: RepaintBoundary(
                    key: target,
                    child: ChronicleCard(
                      widget.run,
                      anonymous: private,
                      design: style,
                    ),
                  ),
                ),
              ),
            ),
          ),
          SizedBox(
            width: 246,
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(child: Text('Crónica 9∶16', style: book(22))),
                    HudAction(
                      'Cerrar ficha',
                      Icons.close,
                      () => Navigator.pop(context),
                      tooltip: true,
                    ),
                  ],
                ),
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            for (int i = 0; i < 3; i++)
                              Expanded(
                                child: Rune(
                                  ['Ocaso', 'Llama', 'Reino'][i],
                                  () => setState(() => style = i),
                                  lit: style == i,
                                ),
                              ),
                          ],
                        ),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Ocultar nombres',
                                style: hudLetter(14),
                              ),
                            ),
                            Switch(
                              value: private,
                              onChanged: (v) => setState(() => private = v),
                            ),
                          ],
                        ),
                        SavePicture(target, portrait: true),
                        const Divider(color: Color(0x66426b88), height: 20),
                        CopyChallenge(AltarChallenge.fromRun(widget.run)),
                        const Text(
                          'El código recrea el mundo inicial. El equipo y la historia se quedan aquí.',
                          style: small,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class ChronicleCard extends StatelessWidget {
  const ChronicleCard(
    this.run, {
    this.anonymous = true,
    this.design = 0,
    super.key,
  });
  final RunChronicle run;
  final bool anonymous;
  final int design;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 360,
    height: 640,
    child: Stack(
      fit: StackFit.expand,
      children: [
        [Venue.eclipse, Venue.flame, Venue.world][design].illustration(
          focus: [
            const Alignment(-.51, 0),
            Alignment.center,
            Alignment.center,
          ][design],
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xd9040b1d),
                Color(0x10060d20),
                Color(0xef051026),
                Color(0xff060f24),
              ],
              stops: [0, .21, .59, 1],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 43, 36, 53),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text('LAST ALTAR', style: book(27).copyWith(letterSpacing: 2.5)),
              Text(
                'CRÓNICA DE CAMPAÑA',
                style: hudLetter(11, hudCream, true).copyWith(letterSpacing: 2),
              ),
              if (design == 2) ...[
                const SizedBox(height: 16),
                FittedBox(
                  child: Text(
                    run.cityRank ?? 'Campamento',
                    style: book(32, pearl),
                  ),
                ),
              ],
              const Spacer(),
              if (design != 1) const Sigil('altar', size: 50),
              FittedBox(child: Text(_nights(run), style: book(55))),
              Text(
                anonymous
                    ? '${run.difficulty}  ·  Nivel ${run.level}'
                    : '${run.heroName ?? 'Guardián'}  ·  ${run.difficulty}',
                style: hudLetter(17, hudCream, true),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 18),
              const Divider(color: Color(0x77ffdb87)),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Row(
                  children: [
                    for (final (label, number) in [
                      ('Bajas', run.kills),
                      ('Jefes', run.bosses),
                      ('Obras', run.built),
                    ])
                      Expanded(
                        child: Column(
                          children: [
                            Text('$number', style: book(28)),
                            Text(label, style: small),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const Divider(color: Color(0x77ffdb87)),
              const SizedBox(height: 12),
              Text(
                anonymous
                    ? (run.bosses > 0
                          ? 'Jefes vencidos · ${run.bosses}   /   Sellos · ${run.seals}'
                          : 'Hallazgos · ${run.finds}   /   Decisiones · ${run.decisions}')
                    : run.achievement,
                style: book(21, pearl),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 22),
              Text(
                '${AltarChallenge.fromRun(run).code}   ·   ${run.duration}',
                style: hudLetter(12, hudMuted),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset('assets/vencodex.webp', width: 19, height: 19),
                  const SizedBox(width: 7),
                  Text(
                    'VENCODEX',
                    style: hudLetter(
                      11,
                      hudGold,
                      true,
                    ).copyWith(letterSpacing: 2),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
