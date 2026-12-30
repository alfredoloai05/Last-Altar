part of 'hud.dart';

extension _FirstNightGuide on _GameHudState {
  Widget _campaignGuide(bool threatened) {
    const empty = SizedBox.shrink();
    if (sim.message.isNotEmpty || sim.gathering) return empty;
    if (threatened) {
      final lesson = sim.combatLesson;
      if (lesson == null) return empty;
      final learned = CombatLesson.values.where(sim.practiced).length;
      return _hint(
        key: 'combat-guide',
        art: lesson.illustration(sim),
        title:
            '${lesson.title}  ·  ${learned + 1}/${CombatLesson.values.length}',
        detail: lesson.prompt(sim),
      );
    }

    // A manually pinned objective is independent of the tutorial switch.
    // During a fight, only the existing combat lessons may use this space.
    final pinned = sim.pinnedVow;
    if (pinned != null) {
      final ready = sim.earned(pinned);
      final (label, route) = sim.vowAction(pinned);
      return _hint(
        key: 'pinned-goal',
        art: Sigil(ready ? 'chest' : pinned.icon, size: 28),
        title: '${pinned.task}  ·  ${sim.vowCounter(pinned)}',
        detail: ready
            ? '$label · ${sim.vowPrize(pinned)}'
            : '${sim.vowZone(pinned)} · ${sim.vowPrize(pinned)}',
        action: () {
          if (route == 'play') {
            _toolMode(sim.prepPlan, fromGuide: true);
          } else {
            _panel(route);
          }
        },
        unpin: _unpinGoal,
      );
    }
    if (sim.outingHidden) return empty;

    // The first dawn stands on its own even if the day was cut short.
    final trip = sim.dawnTrip;
    if (trip != null && sim.day == 2 && !sim.tripComplete) {
      if (!sim.canStartTrip) return empty;
      return _hint(
        key: 'dawn-trip',
        art: Sigil(trip.icon, size: 28),
        title: trip.title,
        detail: trip.detail,
        action: _beginTrip,
      );
    }
    if (sim.showOuting) return _outingHint();
    if (sim.showPreparation) return _preparationHint();
    if (sim.moving) return empty;
    // Opening a lesson silences its hint. The action is still available in
    // the journal until the player actually performs it.
    for (final lesson in sim.fieldLessons) {
      final key = 'guideOpened:${lesson.id}';
      if (sim.extra[key] == true) continue;
      return _hint(
        key: 'lesson-${lesson.id}',
        art: Sigil(lesson.icon, size: 28),
        title: lesson.title,
        detail: lesson.detail,
        action: () {
          sim.extra[key] = true;
          _panel(lesson.route, resident: lesson.resident);
        },
      );
    }
    return empty;
  }

  Widget _outingHint() {
    final walk = sim.outingStep == OutingStep.walk;
    return _hint(
      key: 'outing-guide',
      art: walk
          ? const Sigil('map', size: 28)
          : const ResourceArt('wood', size: 28),
      title: walk ? 'Explora los alrededores' : 'Recoge madera  ·  0/1',
      detail: walk
          ? 'Toca el suelo y disipa la niebla.'
          : 'Toca un árbol para talarlo.',
    );
  }

  String _quantities(Map<String, int> amounts) => amounts.entries
      .map((e) {
        final name = switch (e.key) {
          'dew' => 'Rocío',
          'herb' when e.value == 1 => 'Hierba',
          _ => sim.ingredientName(e.key),
        };
        return '$name ×${e.value}';
      })
      .join('  ·  ');

  Widget _preparationHint() {
    switch (sim.prepStep) {
      case PrepStep.stone:
        return _hint(
          art: const ResourceArt('stone', size: 28),
          title: 'Extrae piedra  ·  0/1',
          detail: 'Toca una roca para picarla.',
        );
      case PrepStep.defense:
        final plan = sim.prepPlan;
        final needs = sim.prepNeeds;
        if (needs.isNotEmpty) {
          final wood = needs.containsKey('wood');
          return _hint(
            art: ResourceArt(wood ? 'wood' : 'stone', size: 28),
            title: 'Reúne para la muralla',
            detail: _quantities(needs),
          );
        }
        return _hint(
          art: _buildingThumb(plan, size: 30),
          title: 'Abrir plano · ${_blueprints[plan]}',
          detail: _quantities(sim.cost(plan)),
          action: () => _toolMode(plan, fromGuide: true),
        );
      case PrepStep.herbs:
        return _hint(
          art: const ResourceArt('herb', size: 28),
          title: 'Busca ${_quantities(sim.prepNeeds).toLowerCase()}',
          detail: 'Toca las flores rojas.',
        );
      case PrepStep.nectar:
        return _hint(
          art: const FlaskArt(nectarSlot, size: 30),
          title: 'Preparar Néctar',
          detail: _quantities(brews[nectarSlot].price),
          action: () => _panel('nectar'),
        );
      case PrepStep.done:
        return const SizedBox.shrink();
    }
  }

  Widget _hint({
    String key = 'preparation-guide',
    required Widget art,
    required String title,
    required String detail,
    VoidCallback? action,
    VoidCallback? unpin,
  }) {
    // Resource hints let taps on the landscape pass through. The dismiss
    // target is separate from the action so closing never opens a panel.
    final face = HudTablet(
      highlight: action != null,
      padding: const EdgeInsets.fromLTRB(9, 6, 46, 6),
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          art,
          const SizedBox(width: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 184),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title, style: hudLetter(13, hudGold, true)),
                  Text(detail, style: hudLetter(12)),
                ],
              ),
            ),
          ),
          if (action != null)
            const Icon(Icons.chevron_right, color: hudGold, size: 19),
        ],
      ),
    );
    return Stack(
      key: ValueKey(key),
      alignment: Alignment.centerRight,
      children: [
        if (action == null)
          IgnorePointer(child: face)
        else
          Semantics(
            button: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: action,
              child: face,
            ),
          ),
        IconButton(
          tooltip: unpin == null ? 'Ocultar pistas' : 'Quitar objetivo',
          icon: const Icon(Icons.close, size: 18, color: hudMuted),
          onPressed: unpin ?? _hideGuide,
        ),
      ],
    );
  }
}
