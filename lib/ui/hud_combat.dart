part of 'hud.dart';

extension _CombatControls on _GameHudState {
  /// One row of actions and an arc of spells. Keep their *square* hit boxes
  /// separate, including at the corners of the round controls.
  Widget _combat(bool threatened) {
    final brewColor = switch (sim.brewSlot) {
      1 => const Color(0xff8ce78e),
      2 => hudCyan,
      3 => const Color(0xffffa554),
      4 => hudGold,
      5 => hudTwilight,
      6 => hudCyan,
      _ => hudRose,
    };
    return SizedBox(
      width: 260,
      height: 146,
      child: Stack(
        children: [
          if (!threatened)
            Positioned(
              right: _pinnedSpells ? 200 : 95,
              bottom: _pinnedSpells ? 114 : 66,
              child: HudAction(
                _pinnedSpells ? 'Ocultar hechizos' : 'Mostrar hechizos',
                _pinnedSpells ? Icons.expand_more : Icons.menu_book,
                _toggleSpells,
                tooltip: true,
                height: _pinnedSpells ? 32 : 44,
              ),
            ),
          if (threatened || _pinnedSpells)
            for (int i = 0; i < math.min(sim.abilities.length, 4); i++)
              Positioned(
                right: const [77.0, 132.0, 187.0, 10.0][i],
                bottom: const [88.0, 76.0, 63.0, 88.0][i],
                child: _Rune(
                  label: sim.abilities[i],
                  color: const [
                    hudGold,
                    hudCyan,
                    Color(0xFFB8E680),
                    hudGold,
                  ][i],
                  size: i == 3 ? 58 : 48,
                  cooldown: i < sim.cooldowns.length ? sim.cooldowns[i] : 0,
                  percent: i == 3 ? sim.ultimate : null,
                  action: () => _cast(i),
                ),
              ),
          Positioned(
            key: const ValueKey('block-slot'),
            right: 149,
            bottom: 2,
            child: _DodgeGesture(
              sim: sim,
              child: _Rune(
                label: 'Bloquear',
                color: hudCream,
                size: 56,
                action: sim.block,
                cooldown: sim.blockCooldown,
                hint: 'Desliza para esquivar',
                badge: const Icon(
                  Icons.open_with_rounded,
                  color: hudCyan,
                  size: 16,
                  shadows: [Shadow(blurRadius: 4)],
                ),
              ),
            ),
          ),
          Positioned(
            right: 208,
            bottom: 2,
            child: _Rune(
              label: 'Poción',
              color: brewColor,
              flask: sim.brewSlot,
              size: 50,
              action: _drink,
              cooldown: sim.brewDelay,
              hint: '${sim.brewName} · ${sim.brewCount}',
              badge: Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                decoration: BoxDecoration(
                  color: hudInk,
                  border: Border.all(color: brewColor),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${sim.brewCount}',
                  style: hudLetter(11, brewColor, true),
                ),
              ),
            ),
          ),
          Positioned(
            key: const ValueKey('charge-slot'),
            right: 91,
            bottom: 2,
            child: _ChargeButton(sim, () => _strike(charged: true)),
          ),
          Positioned(
            key: const ValueKey('weapon-slot'),
            right: 2,
            bottom: 0,
            child: _WeaponButton(sim, _strike),
          ),
        ],
      ),
    );
  }
}

/// Competes with the shield's tap recognizer. One drag can never both block
/// and dash, or dash twice if the finger remains down through the cooldown.
class _DodgeGesture extends StatefulWidget {
  const _DodgeGesture({required this.sim, required this.child});
  final Simulation sim;
  final Widget child;

  @override
  State<_DodgeGesture> createState() => _DodgeGestureState();
}

class _DodgeGestureState extends State<_DodgeGesture> {
  Offset? _start;

  @override
  Widget build(BuildContext context) => GestureDetector(
    dragStartBehavior: DragStartBehavior.down,
    onPanStart: (e) => _start = e.localPosition,
    onPanUpdate: (e) {
      final start = _start;
      if (start == null) return;
      final delta = e.localPosition - start;
      if (delta.distance < 11) return;
      _start = null;
      // Snap on screen, before undoing isometric foreshortening.
      const arc = math.pi / 4;
      final dir = _isoDirection(
        Offset.fromDirection((delta.direction / arc).round() * arc),
      );
      widget.sim.dodge(dir.dx, dir.dy);
    },
    child: widget.child,
  );
}

/// Separate from the instant basic attack. Only the pointer that began this
/// charge can release it. Cancelling, opening a panel or pausing discards it.
class _ChargeButton extends StatefulWidget {
  const _ChargeButton(this.sim, this.release);
  final Simulation sim;
  final VoidCallback release;

  @override
  State<_ChargeButton> createState() => _ChargeButtonState();
}

class _ChargeButtonState extends State<_ChargeButton> {
  int? _finger;

  @override
  void dispose() {
    widget.sim.cancelCharge();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sim = widget.sim;
    final charged = sim.chargeReady;
    final color = charged
        ? hudCream
        : sim.charging
        ? hudCyan
        : hudGold;
    final label = charged ? 'Suelta' : 'Cargar';
    return Semantics(
      key: const ValueKey('charge-attack'),
      button: true,
      label: 'Ataque cargado',
      value: '${(sim.chargeProgress * 100).round()}%',
      hint: sim.charging
          ? 'Pulsa para soltar'
          : 'Pulsa para cargar. Consume ${Combat.chargeCost} de energía al acertar.',
      onTap: () {
        if (sim.charging) {
          widget.release();
        } else {
          sim.beginCharge();
        }
      },
      excludeSemantics: true,
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (e) {
          if (_finger == null && sim.beginCharge()) _finger = e.pointer;
        },
        onPointerCancel: (e) {
          if (e.pointer != _finger) return;
          _finger = null;
          sim.cancelCharge();
        },
        onPointerUp: (e) {
          if (e.pointer != _finger) return;
          _finger = null;
          widget.release();
        },
        child: Container(
          width: 56,
          height: 56,
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                charged ? const Color(0xffd28129) : const Color(0xff793b27),
                hudInk,
              ],
            ),
            border: Border.all(color: color, width: 1.6),
            boxShadow: [
              if (charged)
                const BoxShadow(color: Color(0xfffbb64a), blurRadius: 11),
              const BoxShadow(
                color: Color(0x96000000),
                offset: Offset(0, 2),
                blurRadius: 3,
              ),
            ],
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: CircularProgressIndicator(
                  value: sim.chargeProgress,
                  strokeWidth: 2.5,
                  color: color,
                ),
              ),
              const Positioned(top: 1, child: SkillArt('Furia', size: 31)),
              Positioned(
                bottom: 5,
                child: Text(label, style: hudLetter(11, hudCream, true)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One pointer down, one attempt. There is no delayed callback that could
/// attack when the finger is released, the menu closes or a cooldown ends.
class _WeaponButton extends StatelessWidget {
  const _WeaponButton(this.sim, this.strike);
  final Simulation sim;
  final VoidCallback strike;

  @override
  Widget build(BuildContext context) {
    final weapon = weaponArtIndex(sim);
    final progress = sim.attackProgress;
    final ready = sim.attackCooldown == 0 && !sim.disarmed;
    final target = ready ? sim.attackTarget : null;
    final finish = target != null && sim.canFinish(target);
    return Semantics(
      key: const ValueKey('basic-attack'),
      button: true,
      label: 'Atacar',
      value: sim.disarmed
          ? 'Desarme temporal'
          : !ready
          ? 'Recargando'
          : target == null
          ? classes[weapon]
          : '${classes[weapon]} · ${target.title} al alcance',
      enabled: ready,
      onTap: ready ? strike : null,
      excludeSemantics: true,
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (_) => strike(),
        child: SizedBox.square(
          dimension: 86,
          child: AnimatedScale(
            scale: ready ? 1 : .94,
            duration: const Duration(milliseconds: 65),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0xffffecaa),
                          Color(0xffb5772e),
                          Color(0xff764118),
                          Color(0xfff6c470),
                        ],
                      ),
                      border: Border.all(
                        color: const Color(0xff372616),
                        width: 1.5,
                      ),
                      boxShadow: [
                        if (target != null)
                          const BoxShadow(
                            color: Color(0xfffeb648),
                            blurRadius: 10,
                            spreadRadius: 1.5,
                          ),
                        const BoxShadow(
                          color: Color(0x92000a17),
                          blurRadius: 6,
                          offset: Offset(0, 3),
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned.fill(
                  child: Padding(
                    padding: const EdgeInsets.all(5),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: const Color(0xff221c24),
                          width: 2,
                        ),
                        gradient: RadialGradient(
                          center: const Alignment(0, -.18),
                          radius: .58,
                          colors: [
                            target != null
                                ? const Color(0xffd88228)
                                : ready
                                ? const Color(0xff8d6239)
                                : const Color(0xff3b4b5d),
                            const Color(0xff101b30),
                            const Color(0xff050e21),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: Padding(
                    padding: const EdgeInsets.all(7.5),
                    child: CircularProgressIndicator(
                      value: progress,
                      strokeWidth: 2,
                      color: ready ? const Color(0xfff5d386) : hudCyan,
                      backgroundColor: const Color(0xff454655),
                    ),
                  ),
                ),
                Positioned(
                  top: 8,
                  child: Opacity(
                    opacity: ready ? 1 : .55,
                    child: ItemArt(weapon, size: 54),
                  ),
                ),
                Positioned(
                  bottom: 13,
                  child: Text(
                    sim.disarmed
                        ? 'Desarme'
                        : finish
                        ? 'Remata'
                        : sim.riposteReady
                        ? 'Réplica'
                        : 'Atacar',
                    style: hudLetter(13, finish ? hudRose : hudCream, true),
                  ),
                ),
                if (sim.comboCount > 0)
                  Positioned(
                    bottom: 3,
                    child: Row(
                      children: [
                        for (int i = 0; i < 3; i++)
                          Icon(
                            Icons.diamond_rounded,
                            size: 10,
                            color: i < sim.comboCount ? hudCream : hudInk,
                            shadows: const [Shadow(blurRadius: 3)],
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
