part of 'hud.dart';

extension _CombatControls on _GameHudState {
  /// Keep the right thumb on the basic attack. Abilities form an arc above it
  /// and the two defensive items stay together, next to the attack button.
  Widget _combat() {
    return SizedBox(
      width: 231,
      height: 146,
      child: Stack(
        children: [
          for (int i = 0; i < math.min(sim.abilities.length, 4); i++)
            Positioned(
              right: const [77.0, 132.0, 183.0, 10.0][i],
              bottom: const [76.0, 65.0, 53.0, 88.0][i],
              child: _Rune(
                label: sim.abilities[i],
                color: const [hudGold, hudCyan, Color(0xFFB8E680), hudGold][i],
                size: i == 3 ? 58 : 48,
                cooldown: i < sim.cooldowns.length ? sim.cooldowns[i] : 0,
                percent: i == 3 ? sim.ultimate : null,
                action: () => sim.cast(i),
              ),
            ),
          Positioned(
            right: 96,
            bottom: 3,
            child: _Rune(
              label: 'Bloquear',
              color: hudCream,
              size: 56,
              action: sim.block,
              cooldown: sim.blockCooldown,
            ),
          ),
          Positioned(
            right: 157,
            bottom: 0,
            child: _Rune(
              label: 'Poción',
              color: hudRose,
              size: 48,
              action: sim.potion,
            ),
          ),
          Positioned(right: 2, bottom: 0, child: _WeaponButton(sim, _strike)),
        ],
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
    final index = classes.indexOf(sim.extra['weapon'] ?? 'Puños');
    final weapon = index >= 0 && index < 10 ? index : 0;
    final progress = sim.attackProgress;
    final ready = sim.attackCooldown == 0;
    final target = ready ? sim.attackTarget : null;
    return Semantics(
      key: const ValueKey('basic-attack'),
      button: true,
      label: 'Atacar',
      value: !ready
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
                  child: Text('Atacar', style: hudLetter(13, hudCream, true)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
