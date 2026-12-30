part of 'hero_sheet.dart';

/// Each fork contains peers. Lines show specializations, not prerequisites.
/// The player still acquires skills through the three level-up choices.
class _SkillTree extends StatefulWidget {
  const _SkillTree(this.sim);
  final Simulation sim;
  @override
  State<_SkillTree> createState() => _SkillTreeState();
}

class _SkillTreeState extends State<_SkillTree> {
  static const _tones = {
    'Guerrero': Color(0xFFFFA487),
    'Hechicero': Color(0xFF7DCBFF),
    'Ingeniero': Color(0xFFFFBD74),
    'Divinidad': hudGold,
    'Corrupción': hudTwilight,
    'Domador': Color(0xFF96E2AE),
  };
  final _branches = <String, List<String>>{};
  final _ranks = <String, int>{};
  late String _focus;

  @override
  void initState() {
    super.initState();
    final skills = widget.sim.skillsMetadata;
    for (final entry in skills.entries) {
      final key = entry.value.split(' · ').first;
      _branches.putIfAbsent(key, () => []).add(entry.key);
    }
    final learned = (widget.sim.extra['learned'] as List).whereType<String>();
    for (final name in learned.where(skills.containsKey)) {
      _ranks[name] = (_ranks[name] ?? 0) + 1;
    }
    _focus = _ranks.keys.firstOrNull ?? skills.keys.first;
  }

  bool _blocked(String branch) =>
      branch == 'Divinidad' && widget.sim.affinity < 0 ||
      branch == 'Corrupción' && widget.sim.affinity > 0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final compact = box.maxHeight < 310;
      final branchNames = _branches.keys.toList();
      final columns = (branchNames.length / 2).ceil();
      return Row(
        children: [
          Expanded(flex: 27, child: _description(compact)),
          _divide,
          Expanded(
            flex: 73,
            child: Stack(
              alignment: Alignment.center,
              children: [
                const Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        radius: .78,
                        colors: [Color(0x3D4278AA), Color(0x00172F52)],
                      ),
                    ),
                  ),
                ),
                const Divider(height: 1, color: _metal),
                Column(
                  children: [
                    for (final top in [true, false])
                      Expanded(
                        child: Row(
                          children: [
                            for (int i = 0; i < columns; i++)
                              Expanded(
                                child:
                                    i + (top ? 0 : columns) < branchNames.length
                                    ? _branch(
                                        branchNames[i + (top ? 0 : columns)],
                                        top,
                                        compact,
                                      )
                                    : const SizedBox.shrink(),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
                Sigil('star', size: compact ? 28 : 39),
              ],
            ),
          ),
        ],
      );
    },
  );

  Widget _description(bool compact) {
    final parts = widget.sim.skillsMetadata[_focus]!.split(' · ');
    final branch = parts.first;
    final color = _tones[branch] ?? hudCyan;
    final blocked = _blocked(branch);
    final rank = _ranks[_focus] ?? 0;
    final mastery = masteries[branch]!;
    final mastered = widget.sim.mastered(branch);
    return _column([
      _fit(Text('Árbol de habilidades', style: hudTitle(compact ? 20 : 24))),
      SizedBox(height: compact ? 5 : 14),
      DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            colors: [color.withAlpha(110), color.withAlpha(0)],
          ),
        ),
        child: Center(child: SkillArt(_focus, size: compact ? 54 : 90)),
      ),
      const SizedBox(height: 5),
      _fit(Text('$_focus · rango $rank', style: hudTitle(21, color))),
      const SizedBox(height: 4),
      Text(
        parts.last,
        style: hudLetter(14, hudCream),
        textAlign: TextAlign.center,
      ),
      const SizedBox(height: 7),
      Text(
        mastered ? 'Maestría activa' : '${mastery.$1} + ${mastery.$2}',
        style: hudLetter(13, mastered ? hudCyan : hudGold, true),
        textAlign: TextAlign.center,
      ),
      Text(
        mastery.$3,
        style: hudLetter(12, hudCream),
        textAlign: TextAlign.center,
      ),
      Divider(
        color: _metal,
        height: compact ? 12 : 24,
        indent: 10,
        endIndent: 10,
      ),
      Text(
        blocked
            ? 'Esta rama no aparece entre las mejoras con tu afinidad actual.'
            : 'Elige una de tres mejoras al subir de nivel. Repetir una habilidad aumenta su rango.',
        style: hudLetter(12, blocked ? hudTwilight : hudMuted),
        textAlign: TextAlign.center,
      ),
    ], key: ValueKey(_focus));
  }

  Widget _branch(String name, bool top, bool compact) {
    final skills = _branches[name]!;
    final color = _tones[name] ?? hudCyan;
    final blocked = _blocked(name);
    final active = skills.contains(_focus);
    final label = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Text(
        blocked ? '$name · afinidad opuesta' : name,
        style: blocked
            ? hudLetter(compact ? 11 : 13, color, true)
            : hudTitle(compact ? 16 : 20, color),
        textAlign: TextAlign.center,
      ),
    );
    return Column(
      children: [
        if (top) label,
        Expanded(
          child: CustomPaint(
            painter: _Fork(top, color, skills.length, active),
            child: Column(
              children: [
                if (!top) const Spacer(flex: 1),
                Expanded(
                  flex: 4,
                  child: Row(
                    children: [
                      for (final skill in skills)
                        Expanded(
                          child: _node(skill, color, compact, blocked, top),
                        ),
                    ],
                  ),
                ),
                if (top) const Spacer(flex: 1),
              ],
            ),
          ),
        ),
        if (!top) label,
      ],
    );
  }

  Widget _node(String name, Color color, bool compact, bool blocked, bool top) {
    final selected = name == _focus;
    final rank = _ranks[name] ?? 0;
    final learned = rank > 0;
    final caption = _fit(
      Text(
        name,
        style: hudLetter(
          compact ? 11 : 13,
          selected
              ? hudGold
              : learned
              ? hudCream
              : hudMuted,
          selected || learned,
        ),
      ),
    );
    return _Selectable(
      label: '$name · rango $rank${blocked ? " · afinidad opuesta" : ""}',
      selected: selected,
      action: () => setState(() => _focus = name),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
        child: Column(
          mainAxisAlignment: top
              ? MainAxisAlignment.end
              : MainAxisAlignment.start,
          children: [
            if (top) caption,
            Flexible(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: AspectRatio(
                  aspectRatio: 1,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: selected
                            ? hudGold
                            : color.withAlpha(learned ? 210 : 95),
                        width: selected ? 2 : 1,
                      ),
                      gradient: RadialGradient(
                        colors: [
                          Color.lerp(
                            _inset,
                            color,
                            selected
                                ? .58
                                : learned
                                ? .33
                                : .1,
                          )!,
                          const Color(0xFF071224),
                        ],
                      ),
                      boxShadow: selected || learned
                          ? [
                              BoxShadow(
                                color: color.withAlpha(selected ? 100 : 55),
                                blurRadius: selected ? 10 : 6,
                              ),
                            ]
                          : null,
                    ),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        FractionallySizedBox(
                          widthFactor: .78,
                          heightFactor: .78,
                          child: Opacity(
                            opacity: learned || selected
                                ? 1
                                : blocked
                                ? .38
                                : .72,
                            child: FittedBox(child: SkillArt(name, size: 60)),
                          ),
                        ),
                        if (learned || blocked)
                          Align(
                            alignment: Alignment.bottomRight,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: const Color(0xFF0A1223),
                                border: Border.all(color: color),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 1,
                                ),
                                child: learned
                                    ? Text(
                                        '$rank',
                                        style: hudLetter(11, color, true),
                                      )
                                    : Icon(
                                        Icons.lock_outline,
                                        size: 12,
                                        color: color,
                                      ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (!top) caption,
          ],
        ),
      ),
    );
  }
}

/// Draw from the center of the tree toward the children nearest the spine.
class _Fork extends CustomPainter {
  const _Fork(this.top, this.color, this.count, this.active);
  final bool top, active;
  final Color color;
  final int count;

  @override
  void paint(Canvas c, Size size) {
    final x = size.width / 2;
    final y = size.height * .12;
    final line = Paint()
      ..color = color.withAlpha(active ? 230 : 140)
      ..strokeWidth = active ? 1.8 : 1.2
      ..style = PaintingStyle.stroke;
    c.save();
    if (top) {
      c.translate(0, size.height);
      c.scale(1, -1);
    }
    c.drawLine(Offset(x, 0), Offset(x, y), line);
    for (var i = 0; i < count; i++) {
      final end = size.width * (i + .5) / count;
      final path = Path()
        ..moveTo(x, y)
        ..lineTo(end + (x - end).sign * 5, y)
        ..lineTo(end, y + 5)
        ..lineTo(end, size.height * .25);
      c.drawPath(path, line);
    }
    c.drawCircle(Offset(x, y), 2, line..style = PaintingStyle.fill);
    c.restore();
  }

  @override
  bool shouldRepaint(_Fork old) =>
      top != old.top ||
      color != old.color ||
      count != old.count ||
      active != old.active;
}
