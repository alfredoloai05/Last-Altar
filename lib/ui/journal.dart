import 'package:material_ui/material_ui.dart' hide Simulation;
import '../domain/story.dart';
import '../game/simulation.dart';
import '../render/scene.dart';
import 'visions.dart';
import 'bronze.dart';
import 'field_lessons.dart';
import 'first_night.dart';
import 'forge_progress.dart';
import 'kit.dart' show Rune;
import 'relics.dart';
import 'vow_actions.dart';

const _night = Color(0xff101d35);
const _gold = Color(0xfff4d58a);
const _ivory = Color(0xfffff4d7);
const _muted = Color(0xffc0cfdf);
const _lilac = Color(0xffdeb3fc);
const _title = TextStyle(
  fontFamily: 'Myth',
  color: _gold,
  fontSize: 24,
  height: 1.15,
);
const _prose = TextStyle(color: _ivory, fontSize: 15, height: 1.38);
const _small = TextStyle(color: _muted, fontSize: 12, height: 1.25);
const _line = Color(0x55d9b576);

class _AltarRule extends StatelessWidget {
  const _AltarRule();

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 680;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'La única condición de derrota definitiva es que destruyan tu altar.',
          style: _prose.copyWith(
            color: _gold,
            fontWeight: FontWeight.bold,
            fontSize: compact ? 13 : 15,
            letterSpacing: compact ? -0.2 : null,
            height: 1.15,
          ),
        ),
        Text(
          'Mientras siga en pie, puedes resucitar.',
          style: _prose.copyWith(fontSize: compact ? 12 : 14, height: 1.2),
        ),
      ],
    );
  }
}

class Journal extends StatefulWidget {
  final Simulation sim;
  final VoidCallback close;
  final void Function(String route, {Settler? resident})? open;
  const Journal({super.key, required this.sim, required this.close, this.open});
  @override
  State<Journal> createState() => _JournalState();
}

class _JournalState extends State<Journal> {
  Chronicle get book => Chronicle(widget.sim);
  late final bool firstVisit;
  int tab = 0;
  Data? result;
  bool closing = false;

  @override
  void initState() {
    super.initState();
    firstVisit =
        widget.sim.day == 1 &&
        widget.sim.extra['journalDay'] == null &&
        book.current?.id == 'spark';
    // The system back gesture can dismiss this panel without visiting _close.
    // Acknowledging the invitation never consumes the choice itself.
    book.postpone();
  }

  void _close() {
    if (closing) return;
    closing = true;
    widget.close();
  }

  void _commit(Chapter chapter, int i) {
    if (result != null || closing || !book.choose(chapter.id, i)) return;
    setState(() => result = book.entries.last);
  }

  @override
  Widget build(BuildContext context) {
    final sim = widget.sim;
    final current = book.current;
    final showRule = firstVisit && tab == 0 && result == null;
    final seen = (sim.extra['bestiary'] as List? ?? const [])
        .whereType<String>()
        .toList();
    return Material(
      color: _night,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset('assets/horizon.webp', fit: BoxFit.cover),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xe2050e21), Color(0xf9101d35)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1040),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 1, 6, 1),
                      child: Row(
                        children: [
                          if (showRule)
                            const Sigil('altar', size: 32)
                          else
                            const Sigil('book', size: 28),
                          const SizedBox(width: 9),
                          Expanded(
                            child: showRule
                                ? const _AltarRule()
                                : Text(
                                    'Diario  ·  Día ${sim.day}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: _title.copyWith(fontSize: 18),
                                  ),
                          ),
                          if (!showRule &&
                              MediaQuery.sizeOf(context).width > 610)
                            Text(
                              sim.affinity == 0
                                  ? 'Equilibrio'
                                  : sim.affinity > 0
                                  ? 'Divinidad  +${sim.affinity}'
                                  : 'Corrupción  ${sim.affinity}',
                              style: _small.copyWith(
                                color: sim.affinity < 0 ? _lilac : _gold,
                              ),
                            ),
                          TextButton(
                            onPressed: _close,
                            style: TextButton.styleFrom(
                              foregroundColor: _ivory,
                            ),
                            child: Text(
                              tab == 0 && current != null && result == null
                                  ? 'Posponer'
                                  : 'Volver',
                            ),
                          ),
                          IconButton(
                            tooltip: 'Cerrar diario',
                            onPressed: _close,
                            icon: const Icon(Icons.close, color: _gold),
                          ),
                        ],
                      ),
                    ),
                    const Divider(color: _line, height: 1),
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final narrow = constraints.maxWidth < 620;
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              SizedBox(
                                width: narrow ? 52 : 146,
                                child: ListView(
                                  padding: const EdgeInsets.only(top: 10),
                                  children: [
                                    _index(0, 'flame', 'Presente', narrow),
                                    _index(1, 'scroll', 'Crónicas', narrow),
                                    _index(2, 'paw', 'Bestiario', narrow),
                                    _index(3, 'map', 'Guía', narrow),
                                    _index(4, 'wreath', 'Objetivos', narrow),
                                    if (!narrow) ...[
                                      const Divider(
                                        indent: 12,
                                        endIndent: 14,
                                        color: _line,
                                        height: 24,
                                      ),
                                      Center(
                                        child: Text(
                                          '${book.entries.length} decisiones',
                                          style: _small,
                                        ),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.all(8),
                                        child: Text(
                                          '${seen.toSet().length} criaturas vistas',
                                          style: _small,
                                          textAlign: TextAlign.center,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              const VerticalDivider(width: 1, color: _line),
                              Expanded(
                                child: Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: narrow ? 10 : 18,
                                  ),
                                  child: switch (tab) {
                                    1 => _history(),
                                    2 => Bestiary(seen: seen),
                                    3 => _outing(),
                                    4 => _objectives(),
                                    _ => _present(current),
                                  },
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _index(int index, String icon, String text, bool narrow) {
    final selected = tab == index;
    final tone = selected ? _gold : _muted;
    return Semantics(
      selected: selected,
      button: true,
      label: narrow ? text : null,
      child: Material(
        color: selected ? const Color(0x292a8ddd) : Colors.transparent,
        child: InkWell(
          onTap: () => setState(() => tab = index),
          child: Container(
            constraints: const BoxConstraints(minHeight: 46),
            decoration: BoxDecoration(
              border: Border(
                left: BorderSide(
                  width: 3,
                  color: selected ? _gold : Colors.transparent,
                ),
              ),
            ),
            padding: EdgeInsets.symmetric(
              horizontal: narrow ? 4 : 12,
              vertical: 8,
            ),
            child: Row(
              mainAxisAlignment: narrow
                  ? MainAxisAlignment.center
                  : MainAxisAlignment.start,
              children: [
                Sigil(icon, size: 25),
                if (!narrow) ...[
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      text,
                      style: _prose.copyWith(color: tone, fontSize: 14),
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

  Widget _objectives() {
    final s = widget.sim;
    final pin = s.pinnedVow;
    final v = pin ?? s.suggestedVow;
    final open = widget.open;
    final paid = s.objectives.where(s.fulfilled).length;
    if (v == null) {
      return Center(
        child: Text('Completaste los $paid objetivos.', style: _title),
      );
    }
    final (label, route) = s.vowAction(v);
    return ListView(
      key: const ValueKey('journal-objectives'),
      padding: const EdgeInsets.symmetric(vertical: 10),
      children: [
        Row(
          children: [
            Sigil(v.icon, size: 46),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    pin == null ? 'Sugerencia' : 'Objetivo fijado',
                    style: _small.copyWith(color: _gold),
                  ),
                  Text(v.title, style: _title),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (s.vowCounter(v).isNotEmpty)
              Text(s.vowCounter(v), style: _title),
          ],
        ),
        const Divider(color: _line, height: 15),
        Text(s.vowTask(v), style: _prose.copyWith(fontWeight: FontWeight.bold)),
        if (v == hephaestusVow) ForgeProgress(s),
        Text(
          v == hephaestusVow
              ? 'Sello de Hefesto  ·  Plano de Yunque  ·  +1 Brasa'
              : '${s.vowZone(v)}  ·  Recompensa ${s.vowPrize(v)}',
          style: _prose.copyWith(color: _gold, fontSize: 14),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            if (open != null) ...[
              Expanded(
                child: Rune(
                  'Ver objetivos',
                  () => open('goals'),
                  art: const Sigil('wreath', size: 22),
                ),
              ),
              const SizedBox(width: 6),
            ],
            Expanded(
              child: Rune(
                pin == null ? 'Fijar objetivo' : 'Quitar',
                () => setState(() => s.pinVow(pin == null ? v : null)),
                icon: pin == null ? Icons.push_pin_outlined : Icons.push_pin,
                lit: pin == null,
              ),
            ),
            if (pin != null && open != null) ...[
              const SizedBox(width: 6),
              Expanded(
                child: Rune(
                  label,
                  route == 'play' ? _close : () => open(route),
                  icon: Icons.chevron_right,
                  lit: true,
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 10),
        Text(v.hint, style: _prose),
        const SizedBox(height: 8),
        Text(
          '$paid de ${s.objectives.length} resueltos. Cambiar de objetivo conserva tu avance.',
          style: _small,
        ),
      ],
    );
  }

  Widget _guideAction(
    String icon,
    String title,
    String detail,
    VoidCallback go,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Sigil(icon, size: 26),
          const SizedBox(width: 8),
          Expanded(child: Text(detail, style: _prose.copyWith(fontSize: 14))),
          const SizedBox(width: 6),
          Flexible(
            child: Rune(title, go, icon: Icons.chevron_right, lit: true),
          ),
        ],
      ),
    );
  }

  Widget _checklist(
    String title,
    List<(bool, Widget, String)> tasks, {
    bool combat = false,
  }) {
    final active = tasks.indexWhere((task) => !task.$1);
    final count = tasks.where((task) => task.$1).length;
    return Column(
      children: [
        const Divider(color: _line, height: 18),
        Row(
          children: [
            Expanded(
              child: FittedBox(
                alignment: Alignment.centerLeft,
                fit: BoxFit.scaleDown,
                child: Text(title, style: _title.copyWith(fontSize: 19)),
              ),
            ),
            const SizedBox(width: 6),
            Text(
              '${combat ? 'Gestos · ' : ''}$count/${tasks.length}',
              style: _prose.copyWith(color: _gold),
            ),
          ],
        ),
        const SizedBox(height: 4),
        for (final (i, (complete, art, text)) in tasks.indexed)
          Container(
            color: i == active ? const Color(0x292a8ddd) : null,
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 6),
            child: Row(
              children: [
                art,
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    text,
                    style: _prose.copyWith(
                      fontSize: 14,
                      color: i == active
                          ? _gold
                          : complete
                          ? _muted
                          : _ivory,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  complete
                      ? Icons.check_circle
                      : i == active
                      ? Icons.play_arrow
                      : Icons.circle_outlined,
                  color: complete || i == active ? _gold : _muted,
                  semanticLabel: complete
                      ? 'Completado'
                      : i == active
                      ? 'Paso actual'
                      : 'Pendiente',
                  size: 18,
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _outing() {
    final sim = widget.sim;
    final step = sim.outingStep;
    final wood = step == OutingStep.done;
    final prep = sim.prepStep;
    final needs = wood ? sim.prepNeeds : const <String, int>{};
    final missing = needs.entries
        .map((item) => '${sim.ingredientName(item.key)} ×${item.value}')
        .join(' · ');
    final nectar = brews[nectarSlot].price;
    final returnHint = sim.outingHidden
        ? 'Cierra con la X.'
        : 'Pulsa Volver al héroe.';
    final tasks = [
      (
        step != OutingStep.walk,
        const Sigil('map', size: 26),
        wood
            ? 'Niebla despejada al explorar.'
            : 'Toca el suelo o mueve la palanca para despejar la niebla.',
      ),
      (
        wood,
        const ResourceArt('wood', size: 26),
        wood && sim.outingWood > 0
            ? 'Primer árbol · +${sim.outingWood} de madera en el almacén central.'
            : 'Toca un árbol para talarlo. La madera va al almacén central.',
      ),
      (
        sim.prepStone,
        const ResourceArt('stone', size: 26),
        sim.prepStone
            ? 'Piedra extraída de una roca.'
            : 'Toca una roca para extraer piedra.',
      ),
      (
        sim.prepDefense,
        const Sigil('shield', size: 26),
        sim.prepDefense
            ? 'Primera defensa construida.'
            : wood && prep == PrepStep.defense && needs.isNotEmpty
            ? 'Reúne lo que falta para la muralla · $missing.'
            : 'En Construir, elige una defensa. Arrastra el mapa, toca una casilla libre y pulsa Colocar. $returnHint',
      ),
      (
        sim.prepNectar,
        const FlaskArt(nectarSlot, size: 26),
        sim.prepNectar
            ? 'Preparaste tu primer Néctar en Alquimia.'
            : wood && prep == PrepStep.herbs
            ? 'Toca las flores rojas. Para el Néctar te falta reunir $missing.'
            : 'En Alquimia, elige Néctar y pulsa Preparar y equipar. Necesitas ${nectar['herb']} hierbas y ${nectar['dew']} rocío sagrado.',
      ),
    ];
    final ready = tasks.every((t) => t.$1);
    final battle = [
      for (final lesson in CombatLesson.values)
        (sim.practiced(lesson), lesson.illustration(sim), lesson.instruction),
    ];
    final combatFirst = sim.threatened || ready || sim.day > 1;
    final trip = sim.dawnTrip;
    final lessons = sim.fieldLessons;
    final practice = _checklist('Resistir hasta el alba', battle, combat: true);
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: [
        Row(
          children: [
            Expanded(
              child: FittedBox(
                alignment: Alignment.centerLeft,
                fit: BoxFit.scaleDown,
                child: Text('Guía del guardián', style: _title),
              ),
            ),
            const SizedBox(width: 10),
            Rune(
              sim.outingHidden ? 'Mostrar pistas' : 'Ocultar pistas',
              () => setState(() => sim.setOutingHidden(!sim.outingHidden)),
              icon: sim.outingHidden ? Icons.visibility : Icons.visibility_off,
            ),
          ],
        ),
        if (!wood && !combatFirst)
          const Text(
            'Si caes, la llama te devuelve la vida. Tu partida solo termina si destruyen el altar.',
            style: _prose,
          ),
        if (trip != null)
          if (sim.tripComplete)
            Text(trip.arrival, style: _small)
          else if (sim.canStartTrip)
            _guideAction(trip.icon, trip.title, trip.detail, () {
              sim.startTrip();
              _close();
            })
          else
            Text(
              'Expedición pendiente · ${trip.title}. Detente de día en un lugar seguro.',
              style: _small,
            ),
        if (widget.open != null)
          for (final lesson in lessons)
            _guideAction(lesson.icon, lesson.title, lesson.detail, () {
              sim.extra['guideOpened:${lesson.id}'] = true;
              widget.open!(lesson.route, resident: lesson.resident);
            }),
        if (widget.open != null &&
            sim.extra['folk'] != null &&
            !sim.inDungeon &&
            !sim.threatened)
          _guideAction(
            'wreath',
            'Progreso',
            sim.cityRepairs.isNotEmpty
                ? 'Revisa qué servicios necesita recuperar tu refugio.'
                : sim.nextCityRank == null
                ? 'Consulta los servicios de tu reino.'
                : 'Consulta los requisitos para llegar a ${sim.nextCityRank!.label}.',
            () => widget.open!('city'),
          ),
        if (combatFirst) practice,
        _checklist(
          ready
              ? 'Preparación completada'
              : wood
              ? 'Preparar la defensa'
              : 'La primera salida',
          tasks,
        ),
        if (!combatFirst) practice,
      ],
    );
  }

  Widget _present(Chapter? chapter) {
    final answer = result;
    if (answer != null) {
      return _page(
        key: const ValueKey('outcome'),
        vision: Vision.forEntry(answer),
        voice: answer['voice'],
        title: answer['title'],
        details: [
          _answered(answer),
          const SizedBox(height: 18),
          Align(
            alignment: Alignment.centerLeft,
            child: Rune(
              'Continuar',
              _close,
              lit: true,
              art: const Sigil('flame'),
            ),
          ),
        ],
      );
    }
    if (chapter == null) {
      final last = book.entries.lastOrNull;
      final missing =
          widget.sim.night || widget.sim.inDungeon || widget.sim.bossAlive;
      return _page(
        key: const ValueKey('rest'),
        vision: last == null ? null : Vision.forEntry(last),
        voice: last?['voice'],
        title: book.ending ?? 'La llama sigue encendida',
        body: book.ending != null
            ? 'El destino de esta realidad está sellado. Cada nueva noche sigue en tus manos.'
            : missing
            ? 'Vuelve al amanecer, fuera de la mazmorra y cuando no haya un jefe activo.'
            : 'No hay nuevas visiones. Tus decisiones anteriores se conservan en las crónicas.',
        details: [
          if (last != null) ...[
            const Divider(color: _line, height: 18),
            _answered(last),
          ],
        ],
      );
    }
    return _page(
      key: ValueKey(chapter.id),
      vision: Vision.forChapter(chapter),
      voice: chapter.voice,
      title: chapter.title,
      body: chapter.body,
      details: [
        for (final pair in chapter.options.indexed)
          _option(chapter, pair.$1, pair.$2),
      ],
    );
  }

  Widget _page({
    required Key key,
    required Vision? vision,
    required String? voice,
    required String title,
    String? body,
    required List<Widget> details,
  }) {
    return LayoutBuilder(
      builder: (context, box) {
        final compact = box.maxHeight < 306 || box.maxWidth < 586;
        final caption = Text(
          voice?.toUpperCase() ?? '',
          textAlign: compact ? TextAlign.start : TextAlign.center,
          style: _small.copyWith(
            color: _gold,
            fontSize: compact ? 10 : 12,
            letterSpacing: compact ? 1 : 1.6,
            fontWeight: FontWeight.w600,
          ),
        );
        final opening = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (compact && voice != null) caption,
            Text(
              title,
              style: _title.copyWith(
                fontSize: compact ? 21 : 29,
                color: compact ? _ivory : _gold,
              ),
            ),
            if (body != null) ...[
              SizedBox(height: compact ? 3 : 9),
              Text(
                body,
                style: compact
                    ? _prose.copyWith(fontSize: 13, height: 1.23)
                    : _prose,
              ),
            ],
          ],
        );
        Widget scroll(List<Widget> children) => SingleChildScrollView(
          key: key,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight),
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: compact ? 5 : 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisAlignment: MainAxisAlignment.center,
                children: children,
              ),
            ),
          ),
        );
        if (vision == null || voice == null) {
          return scroll([opening, ...details]);
        }
        if (compact) {
          return scroll([
            Row(
              children: [
                SizedBox.square(
                  dimension: (box.maxWidth * .22).clamp(70.0, 126.0),
                  child: _portrait(vision, voice),
                ),
                const SizedBox(width: 10),
                Expanded(child: opening),
              ],
            ),
            const SizedBox(height: 7),
            ...details,
          ]);
        }
        final width = (box.maxWidth * .332).clamp(155.0, 276.0);
        return Row(
          children: [
            SizedBox(
              width: width,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: _portrait(vision, voice),
                    ),
                  ),
                  const SizedBox(height: 17),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(width: 15, child: Divider(color: _line)),
                      const SizedBox(width: 8),
                      Flexible(child: caption),
                      const SizedBox(width: 8),
                      const SizedBox(width: 15, child: Divider(color: _line)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 22),
            Expanded(
              child: scroll([opening, const SizedBox(height: 15), ...details]),
            ),
          ],
        );
      },
    );
  }

  Widget _portrait(Vision vision, String voice) => Semantics(
    label: 'Ampliar ilustración de $voice',
    button: true,
    child: GestureDetector(
      onTap: () => showDialog<void>(
        context: context,
        barrierColor: const Color(0xf4071023),
        builder: (context) => Material(
          type: MaterialType.transparency,
          child: SafeArea(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => Navigator.pop(context),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: VisionPortrait(vision, illuminated: true),
                    ),
                  ),
                  Positioned(
                    right: 8,
                    top: 6,
                    child: IconButton(
                      tooltip: 'Cerrar ilustración',
                      icon: const Icon(Icons.close, color: _gold),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          FractionallySizedBox(
            widthFactor: .91,
            heightFactor: .91,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0x66e3bd78)),
              ),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                radius: .50,
                colors: [
                  vision.color.withValues(alpha: .42),
                  vision.color.withValues(alpha: .13),
                  vision.color.withValues(alpha: 0),
                ],
                stops: const [0, .65, 1],
              ),
            ),
            child: VisionPortrait(vision, illuminated: true),
          ),
          const Align(
            alignment: Alignment.bottomRight,
            child: Icon(Icons.open_in_full, size: 15, color: _gold),
          ),
        ],
      ),
    ),
  );

  Widget _option(Chapter chapter, int i, Decision option) {
    final compact = MediaQuery.sizeOf(context).height < 360;
    final color = option.affinity < 0
        ? _lilac
        : option.affinity > 0
        ? _gold
        : _muted;
    final icon = option.affinity == 0
        ? const Sigil('star', size: 25)
        : ResourceArt(option.affinity < 0 ? 'void' : 'divine', size: 25);
    return Padding(
      padding: EdgeInsets.only(bottom: compact ? 4 : 7),
      child: BronzeButton(
        Row(
          children: [
            icon,
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    option.title,
                    style: _prose.copyWith(
                      fontSize: compact ? 13 : 14,
                      height: compact ? 1.2 : 1.38,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    option.effect(widget.sim.affinity),
                    style: _small.copyWith(color: color),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, size: 20, color: _gold),
          ],
        ),
        () => _commit(chapter, i),
        inset: EdgeInsets.symmetric(
          horizontal: 12,
          vertical: compact ? 6.5 : 8,
        ),
      ),
    );
  }

  Widget _answered(Data entry) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        entry['decision'],
        style: _prose.copyWith(color: _gold, fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 5),
      Text(entry['result'], style: _prose),
      const SizedBox(height: 8),
      Text(entry['effect'], style: _small.copyWith(color: _gold)),
    ],
  );

  Widget _history() {
    final items = book.entries.reversed.toList();
    final memories = [
      if (widget.sim.lastWatch.isNotEmpty)
        (
          'watch',
          'shield',
          'Guardia · Noche ${widget.sim.lastWatchDay}',
          widget.sim.lastWatch,
        ),
      if (widget.sim.fallenGuards.isNotEmpty)
        ('guards', 'shield', 'Guardias caídos', widget.sim.fallenGuards),
      if (widget.sim.fallenCompanions.isNotEmpty)
        ('companions', 'paw', 'Compañeros caídos', widget.sim.fallenCompanions),
    ];
    if (items.isEmpty && memories.isEmpty)
      return const Center(
        child: Text('Tus decisiones se registrarán aquí.', style: _prose),
      );
    return ListView.builder(
      padding: const EdgeInsets.only(top: 8, bottom: 20),
      itemCount: items.length + memories.length,
      itemBuilder: (context, i) {
        if (i < memories.length) {
          final (id, icon, label, lines) = memories[i];
          return ExpansionTile(
            key: PageStorageKey('fallen-$id'),
            leading: Sigil(icon, size: 40),
            title: Text(label, style: _prose.copyWith(color: _gold)),
            subtitle: Text(
              id == 'watch'
                  ? 'Estado al amanecer y puestos libres'
                  : 'En memoria de quienes protegieron el altar',
              style: _small,
            ),
            iconColor: _gold,
            collapsedIconColor: _gold,
            tilePadding: EdgeInsets.zero,
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final line in id == 'watch' ? lines : lines.reversed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 7),
                  child: Text(line, style: _prose),
                ),
            ],
          );
        }
        final e = items[i - memories.length];
        return ExpansionTile(
          key: PageStorageKey(e['id']),
          leading: SizedBox.square(
            dimension: 48,
            child: VisionPortrait(Vision.forEntry(e)),
          ),
          iconColor: _gold,
          collapsedIconColor: _gold,
          tilePadding: EdgeInsets.zero,
          childrenPadding: const EdgeInsets.only(bottom: 16),
          title: Text(
            'Día ${e['day']}  ·  ${e['title']}',
            style: _prose.copyWith(color: _gold),
          ),
          subtitle: Text(e['decision'], style: _small),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(e['voice'], style: _small),
            const SizedBox(height: 5),
            Text(e['body'], style: _prose),
            const Divider(color: _line, height: 16),
            _answered(e),
          ],
        );
      },
    );
  }
}

const _fieldNotes = {
  'wolf': 'Compañero de caza. Puede vigilar el altar.',
  'eagle': 'Compañera alada que patrulla junto a su domador.',
  'lion': 'Compañero que combate de cerca.',
  'cerberus': 'Guardián tricéfalo de los santuarios.',
  'phoenix': 'Criatura alada nacida del fuego.',
  'skeleton': 'Guerrero de primera línea. Vulnerable al daño divino.',
  'archer': 'Dispara desde lejos. Acércate para cortarle el paso.',
  'harpy': 'Vuela sobre los muros. Vulnerable al daño divino.',
  'golem': 'Resiste flechas y veneno. Usa hielo.',
  'healer': 'Cura a sus aliados. Vulnerable al Vacío.',
  'warlock': 'Hechicero que resiste el daño del Vacío.',
  'ram': 'Asedia las murallas y las defensas.',
  'sapper': 'Sabotea la producción y desactiva trampas.',
  'summoner': 'Convoca guerreros durante el asedio.',
  'bomber': 'Explota al alcanzar su objetivo.',
  'runner': 'Avanza deprisa hacia el altar.',
  'hydra': 'Se regenera al atacar. Vulnerable al fuego.',
  'minotaur': 'Carga hasta el punto marcado. Sal del círculo.',
};

/// Can occupy a whole scrolling tab or flow inside a longer statistics page.
class Bestiary extends StatelessWidget {
  final List<String> seen;
  const Bestiary({super.key, required this.seen});
  @override
  Widget build(BuildContext context) {
    final known = seen.where(Unit.names.containsKey).toSet();
    if (known.isEmpty)
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Text('Aún no has descubierto criaturas.', style: _small),
      );
    return LayoutBuilder(
      builder: (context, box) {
        final width = box.maxWidth.isFinite ? box.maxWidth : 320.0;
        final count = (width / 245).floor().clamp(1, 4);
        final cell = (width - 8 * (count - 1)) / count;
        final list = Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final id in known)
              Container(
                width: cell,
                padding: const EdgeInsets.symmetric(
                  vertical: 10,
                  horizontal: 8,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xb91a304d),
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(color: _line),
                ),
                child: Row(
                  children: [
                    if (cell > 175) ...[
                      SizedBox.square(dimension: 50, child: petPortrait(id, 0)),
                      const SizedBox(width: 6),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            Unit.names[id]!,
                            style: _prose.copyWith(
                              fontWeight: FontWeight.w600,
                              color: _gold,
                            ),
                          ),
                          const SizedBox(height: 3),
                          if (Siege.byType[id] case final siege?) ...[
                            Text(siege.advice, style: _small),
                            Text(
                              siege.spoils,
                              style: _small.copyWith(color: _gold),
                            ),
                          ] else
                            Text(_fieldNotes[id] ?? '', style: _small),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
        final padded = Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: list,
        );
        return box.hasBoundedHeight
            ? SingleChildScrollView(child: padded)
            : padded;
      },
    );
  }
}
