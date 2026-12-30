import 'package:material_ui/material_ui.dart';

import 'bronze.dart';
import 'relics.dart';

const hudInk = Color(0xF20B172C);
const hudGold = Color(0xFFEBC67C);
const hudCream = Color(0xFFFFF0D1);
const hudMuted = Color(0xFFB7C5D3);
const hudCyan = Color(0xFF72E2DD);
const hudRose = Color(0xFFFF9790);
const hudTwilight = Color(0xFFE3B8FF);

TextStyle hudLetter(
  double size, [
  Color color = hudCream,
  bool strong = false,
]) => TextStyle(
  color: color,
  fontSize: size,
  height: 1.15,
  fontWeight: strong ? FontWeight.w700 : FontWeight.w500,
  letterSpacing: .1,
  decoration: TextDecoration.none,
);

TextStyle hudTitle(double size, [Color color = hudGold]) => hudLetter(
  size,
  color,
  true,
).copyWith(fontFamily: 'Myth', letterSpacing: .25);

/// Cut corners keep the HUD consistent with the stone and bronze UI.
class HudTablet extends StatelessWidget {
  const HudTablet(
    this.child, {
    this.bright = false,
    this.highlight = false,
    this.padding = EdgeInsets.zero,
    this.background,
  });

  final Widget child;
  final bool bright, highlight;
  final EdgeInsetsGeometry padding;
  final Color? background;

  @override
  Widget build(BuildContext context) => Bronze(
    child,
    lit: bright,
    active: highlight,
    panel: highlight && background == hudInk,
    tint: background,
    inset: padding,
  );
}

class HudAction extends StatelessWidget {
  const HudAction(
    this.label,
    IconData icon,
    this.tap, {
    this.height = 42,
    this.selected = false,
    this.emphasis = false,
    this.tooltip = false,
    this.content,
  }) : icon = icon,
       leading = null;

  const HudAction.illustrated(
    this.label,
    Widget illustration,
    this.tap, {
    this.height = 42,
    this.selected = false,
    this.emphasis = false,
    this.tooltip = false,
  }) : leading = illustration,
       icon = null,
       content = null;

  final String label;
  final IconData? icon;
  final Widget? leading;
  final VoidCallback? tap;
  final bool selected, emphasis, tooltip;
  final double height;
  final Widget? content;

  @override
  Widget build(BuildContext context) {
    final color = emphasis ? hudInk : hudGold;
    final crest = switch (icon) {
      Icons.grid_view_rounded => 'temple',
      Icons.person_outline => 'helmet',
      Icons.map_outlined => 'map',
      Icons.pets => 'paw',
      Icons.storefront_outlined => 'market',
      Icons.local_fire_department_outlined => 'ritual',
      Icons.menu_book => 'book',
      Icons.castle_outlined => 'tower',
      Icons.fence => 'wall',
      Icons.warning_amber => 'trap',
      Icons.agriculture => 'mill',
      Icons.construction || Icons.build_outlined => 'tools',
      Icons.temple_buddhist => 'altar',
      Icons.nightlight_round => 'dusk',
      Icons.help_outline => 'scroll',
      Icons.auto_awesome => 'star',
      _ => null,
    };
    Widget button = Semantics(
      button: true,
      label: label,
      enabled: tap != null,
      selected: selected,
      onTap: tap,
      excludeSemantics: true,
      child: SizedBox(
        width: tooltip ? height : null,
        height: height,
        child: Padding(
          padding: const EdgeInsets.all(2),
          child: BronzeButton(
            Center(
              widthFactor: 1,
              child:
                  content ??
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        leading ??
                            (crest != null
                                ? Sigil(crest, size: height * .62)
                                : Icon(
                                    icon,
                                    size: tooltip ? 21 : 17,
                                    color: color,
                                  )),
                        if (!tooltip) ...[
                          const SizedBox(width: 6),
                          Text(
                            label,
                            style: hudLetter(
                              13,
                              emphasis ? hudInk : hudCream,
                              true,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
            ),
            tap,
            lit: emphasis,
            active: selected,
            inset: EdgeInsets.symmetric(horizontal: tooltip ? 3 : 6),
          ),
        ),
      ),
    );
    if (tooltip) button = Tooltip(message: label, child: button);
    return button;
  }
}

class HudMeter extends StatelessWidget {
  const HudMeter(this.amount, this.total, this.shade, {this.height = 10});
  final num amount, total;
  final Color shade;
  final double height;

  @override
  Widget build(BuildContext context) => Container(
    height: height,
    decoration: BoxDecoration(
      color: const Color(0xFF050B18),
      border: Border.all(color: const Color(0xC8967949), width: .6),
    ),
    alignment: Alignment.centerLeft,
    child: FractionallySizedBox(
      widthFactor: total > 0 ? (amount / total).clamp(0.0, 1.0) : 0,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color.lerp(shade, Colors.white, .60)!,
              Color.lerp(shade, Colors.white, .24)!,
              shade,
              Color.lerp(shade, Colors.black, .43)!,
            ],
            stops: const [0, .35, .42, 1],
          ),
        ),
        child: const SizedBox.expand(),
      ),
    ),
  );
}
