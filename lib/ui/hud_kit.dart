import 'package:material_ui/material_ui.dart';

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
  Widget build(BuildContext context) => DecoratedBox(
    decoration: ShapeDecoration(
      shape: BeveledRectangleBorder(
        borderRadius: BorderRadius.circular(6),
        side: BorderSide(
          width: highlight ? 1.6 : 1,
          color: bright || highlight ? hudGold : const Color(0xBDB49152),
        ),
      ),
      shadows: [
        const BoxShadow(
          color: Color(0x73000000),
          blurRadius: 4,
          offset: Offset(0, 2),
        ),
        if (highlight) const BoxShadow(color: Color(0x5BEFBB4F), blurRadius: 8),
      ],
      color: background,
      gradient: background == null
          ? LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: bright
                  ? const [Color(0xFFFFE6A3), Color(0xFFE8B551)]
                  : const [Color(0xDF142744), Color(0xEE071326)],
            )
          : null,
    ),
    child: Padding(padding: padding, child: child),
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
    Widget button = Semantics(
      button: true,
      label: label,
      enabled: tap != null,
      selected: selected,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: tap,
        child: Opacity(
          opacity: tap != null ? 1 : .52,
          child: SizedBox(
            width: tooltip ? height : null,
            height: height,
            child: Padding(
              padding: const EdgeInsets.all(2),
              child: HudTablet(
                bright: emphasis,
                highlight: selected,
                padding: EdgeInsets.symmetric(horizontal: tooltip ? 3 : 7),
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
                                Icon(
                                  icon,
                                  size: tooltip ? 21 : 17,
                                  color: color,
                                ),
                            if (!tooltip) ...[
                              const SizedBox(width: 5),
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
              ),
            ),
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
      border: Border.all(color: const Color(0x956F7C8F), width: .6),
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
              Color.lerp(shade, Colors.white, .35)!,
              shade,
              Color.lerp(shade, Colors.black, .20)!,
            ],
          ),
        ),
        child: const SizedBox.expand(),
      ),
    ),
  );
}
