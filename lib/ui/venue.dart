import 'package:material_ui/material_ui.dart';

/// The four locations in the atlas share a single decoded image.
enum Venue {
  alchemy,
  spells,
  runes,
  market,
  flame,
  world,
  eclipse,
  forge;

  Widget illustration({Alignment focus = Alignment.center}) {
    if (index >= 4) {
      final name = switch (this) {
        Venue.flame => 'hearth',
        Venue.world => 'horizon',
        Venue.forge => 'forge',
        _ => 'eclipse',
      };
      return Image.asset(
        'assets/$name.webp',
        fit: BoxFit.cover,
        alignment: focus,
        excludeFromSemantics: true,
      );
    }
    return FittedBox(
      fit: BoxFit.cover,
      alignment: focus,
      clipBehavior: Clip.hardEdge,
      child: SizedBox(
        width: 700,
        height: 348,
        child: ClipRect(
          child: OverflowBox(
            minWidth: 1408,
            maxWidth: 1408,
            minHeight: 704,
            maxHeight: 704,
            alignment: Alignment(index.isEven ? -1 : 1, index < 2 ? -1 : 1),
            child: Transform.translate(
              offset: Offset(index.isEven ? -2 : 2, index < 2 ? -2 : 2),
              child: Image.asset(
                'assets/sanctums.webp',
                excludeFromSemantics: true,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Darken under labels, leave the right side of each vignette visible.
class IllustratedPanel extends StatelessWidget {
  const IllustratedPanel(
    this.venue,
    this.child, {
    super.key,
    this.focus = const Alignment(.55, 0),
    this.banner = false,
  });
  final Venue venue;
  final Alignment focus;
  final Widget child;
  final bool banner;
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(5),
    child: Stack(
      fit: StackFit.expand,
      children: [
        ExcludeSemantics(child: venue.illustration(focus: focus)),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: banner
                  ? const [
                      Color(0xec061329),
                      Color(0x96091629),
                      Color(0x25091527),
                    ]
                  : const [
                      Color(0xf7061325),
                      Color(0xde091628),
                      Color(0x14091527),
                    ],
              stops: const [0, .40, .85],
            ),
          ),
        ),
        if (!banner)
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x04081427),
                  Color(0x45061323),
                  Color(0xf4081324),
                ],
                stops: [0, .32, .86],
              ),
            ),
          ),
        child,
      ],
    ),
  );
}
