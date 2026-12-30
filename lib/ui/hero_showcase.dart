part of 'hero_sheet.dart';

/// The preview changes only the portrait. Workshop.equip is the sole writer
/// of equipped slots and derived stats, including when a weapon breaks.
Data _lookForPreview(Data appearance, Data item) {
  final int id = item['id'];
  if (item['equipped'] == true || item['life'] == 0 || id > 10)
    return appearance;
  return {
    ...appearance,
    if (id < 10) 'weapon': classes[id],
    if (id == 10)
      'bag': [
        {...item, 'equipped': true},
      ],
  };
}

class _FittingRoom extends StatelessWidget {
  const _FittingRoom(this.sim, this.item, this.slots, {this.status});
  final Widget? status;
  final Simulation sim;
  final Data? item;
  final List<Widget> slots;

  @override
  Widget build(BuildContext context) {
    final selected = item;
    final look = selected == null
        ? sim.extra
        : _lookForPreview(sim.extra, selected);
    final trying = !identical(look, sim.extra);
    final tint = trying
        ? _tones[selected!['rank']]
        : sim.affinity < 0
        ? hudTwilight
        : hudGold;
    return _Gallery(
      background: 'assets/horizon.webp',
      alignment: const Alignment(-.3, 0),
      color: tint,
      child: Column(
        children: [
          const SizedBox(height: 7),
          _fit(
            Text(
              '${sim.extra['name'] ?? 'Guardián'} · Nv. ${sim.level}',
              style: hudTitle(21, hudCream),
            ),
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (_, box) {
                final size = math.min(box.maxHeight, box.maxWidth);
                return Center(
                  child: SizedBox.square(
                    dimension: size,
                    child: Stack(
                      alignment: Alignment.bottomCenter,
                      children: [
                        Image.asset(
                          'assets/hero_dais.webp',
                          width: size * .92,
                          height: size * .26,
                          cacheWidth: 520,
                        ),
                        Positioned.fill(
                          bottom: size * .055,
                          child: HeroPortrait(
                            appearance: look,
                            affinity: sim.affinity,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          status ?? _caption(trying ? 'Vista previa' : 'En uso', tint),
          const SizedBox(height: 3),
          Row(children: [for (final slot in slots) Expanded(child: slot)]),
          const SizedBox(height: 6),
        ],
      ),
    );
  }
}

Widget _caption(String label, Color tone) => _fit(
  Text(
    label,
    style: hudLetter(12, tone, true).copyWith(
      letterSpacing: .8,
      shadows: const [
        Shadow(color: Colors.black, blurRadius: 4, offset: Offset(0, 1)),
      ],
    ),
  ),
);

class _Gallery extends StatelessWidget {
  const _Gallery({
    required this.background,
    required this.child,
    required this.color,
    this.alignment = Alignment.center,
  });
  final String background;
  final Color color;
  final Alignment alignment;
  final Widget child;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    position: DecorationPosition.foreground,
    decoration: BoxDecoration(border: Border.all(color: color.withAlpha(130))),
    child: Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          background,
          fit: BoxFit.cover,
          alignment: alignment,
          excludeFromSemantics: true,
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xf2060f22),
                Color(0x4002132b),
                Color(0x22021026),
                Color(0xfc071020),
              ],
              stops: [0, .25, .58, .94],
            ),
          ),
        ),
        child,
      ],
    ),
  );
}

class _ForgeAnvil extends StatelessWidget {
  const _ForgeAnvil(this.recipe, this.created, this.slot);
  final String slot;
  final int recipe;
  final int created;
  @override
  Widget build(BuildContext context) => _Gallery(
    background: 'assets/forge.webp',
    color: hudGold,
    child: LayoutBuilder(
      builder: (_, bounds) {
        final size = math.min(bounds.maxHeight * .36, bounds.maxWidth * .68);
        return Stack(
          fit: StackFit.expand,
          children: [
            Positioned(
              top: 9,
              left: 6,
              right: 6,
              child: _fit(Text(classes[recipe], style: hudTitle(24, hudCream))),
            ),
            Center(
              child: Transform.translate(
                offset: Offset(0, -bounds.maxHeight * .15),
                child: _Reveal(
                  key: ValueKey((recipe, created)),
                  tone: const Color(0xffffba44),
                  child: ItemArt(recipe, size: size),
                ),
              ),
            ),
            Positioned(
              bottom: 9,
              left: 5,
              right: 5,
              child: _caption('$slot · ${ranks.first}', hudGold),
            ),
          ],
        );
      },
    ),
  );
}

/// A single, short highlight for a new selection, successful improvement or
/// craft. No per-slot tickers running in the inventory grid.
class _Reveal extends StatelessWidget {
  const _Reveal({super.key, required this.tone, required this.child});
  final Color tone;
  final Widget child;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 450),
    tween: Tween(begin: 0, end: 1),
    builder: (_, t, art) {
      final glow = math.sin(t * math.pi);
      return DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            radius: .5,
            colors: [
              tone.withValues(alpha: .45 + glow * .45),
              tone.withAlpha(0),
            ],
          ),
        ),
        child: Transform.scale(scale: 1 + glow * .12, child: art),
      );
    },
    child: child,
  );
}

class _Comparison extends StatelessWidget {
  const _Comparison({required this.current, required this.delta});
  final Data current;
  final int delta;
  @override
  Widget build(BuildContext context) {
    final tone = delta < 0
        ? hudRose
        : delta > 0
        ? hudCyan
        : hudMuted;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 3),
      padding: const EdgeInsets.only(left: 5, right: 7, top: 3, bottom: 3),
      decoration: BoxDecoration(
        color: _inset,
        border: Border(left: BorderSide(color: tone, width: 2)),
      ),
      child: Row(
        children: [
          ItemArt(current['id'], size: 30),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _fit(
                  Text(
                    current['life'] == 0 ? 'En uso · Rota' : 'En uso',
                    style: hudLetter(11, hudMuted),
                  ),
                ),
                _fit(
                  Text(
                    '${classes[current['id']]} +${current['power']}',
                    style: hudLetter(13, hudCream, true),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 5),
          Flexible(
            child: _fit(
              Text(
                '${delta > 0 ? '+' : ''}$delta potencia',
                style: hudLetter(13, tone, true),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
