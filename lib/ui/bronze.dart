import 'package:material_ui/material_ui.dart';

/// The panels, toolbar and menu share a single bevel. Ornament is reserved
/// for the larger surfaces so small touch controls keep their full area.
class Bronze extends StatelessWidget {
  const Bronze(
    this.child, {
    super.key,
    this.inset = EdgeInsets.zero,
    this.lit = false,
    this.active = false,
    this.panel = false,
    this.tint,
  });
  final Widget child;
  final EdgeInsetsGeometry inset;
  final bool lit, active, panel;
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final raised = lit || active || panel;
    final contrast = MediaQuery.maybeOf(context)?.highContrast ?? false;
    final face = contrast
        ? const Color(0xff020918)
        : tint ?? const Color(0xf0102139);
    final colors = lit
        ? const [Color(0xffffe8a3), Color(0xffefbd63), Color(0xffce8c39)]
        : [
            Color.lerp(face, const Color(0xff4c7398), active ? .5 : .24)!,
            face,
            Color.lerp(face, const Color(0xff030919), .55)!,
          ];
    return DecoratedBox(
      decoration: ShapeDecoration(
        shape: BeveledRectangleBorder(
          borderRadius: BorderRadius.circular(panel ? 12 : 6),
        ),
        shadows: const [
          BoxShadow(
            color: Color(0x6b01040c),
            blurRadius: 5,
            offset: Offset(0, 2),
          ),
        ],
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: contrast
              ? (raised
                    ? const [Color(0xffffeda8), Color(0xffefb659)]
                    : const [Color(0xffd7ebff), Color(0xff82b3d5)])
              : raised
              ? const [Color(0xffffe5a6), Color(0xffab773f), Color(0xffedbe69)]
              : const [Color(0xff8a8a87), Color(0xff655941), Color(0xff9b8051)],
        ),
      ),
      child: Padding(
        padding: EdgeInsets.all(
          contrast
              ? 2
              : panel
              ? 1.5
              : 1,
        ),
        child: DecoratedBox(
          decoration: ShapeDecoration(
            shape: BeveledRectangleBorder(
              borderRadius: BorderRadius.circular(panel ? 11 : 5.5),
            ),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: colors,
              stops: const [0, .40, 1],
            ),
          ),
          child: CustomPaint(
            foregroundPainter: panel ? const _Filigree() : null,
            child: Padding(padding: inset, child: child),
          ),
        ),
      ),
    );
  }
}

class _Filigree extends CustomPainter {
  const _Filigree();
  @override
  void paint(Canvas canvas, Size size) {
    if (size.shortestSide < 42) return;
    final p = Paint()..color = const Color(0xffeaca87);
    for (final right in [false, true]) {
      for (final bottom in [false, true]) {
        canvas.save();
        canvas.translate(right ? size.width : 0, bottom ? size.height : 0);
        canvas.scale(right ? -1 : 1, bottom ? -1 : 1);
        canvas.drawPath(
          Path()
            ..moveTo(4, 13)
            ..lineTo(13, 4)
            ..lineTo(35, 4)
            ..lineTo(14, 5.5)
            ..lineTo(5.5, 14)
            ..lineTo(4, 35)
            ..close(),
          p,
        );
        canvas.drawPath(
          Path()
            ..moveTo(9, 12)
            ..lineTo(12, 9)
            ..lineTo(15, 12)
            ..lineTo(12, 15)
            ..close(),
          p,
        );
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(_Filigree oldDelegate) => false;
}

/// One focusable input surface for keyboard, touch and accessibility.
class BronzeButton extends StatefulWidget {
  const BronzeButton(
    this.child,
    this.onPressed, {
    super.key,
    this.lit = false,
    this.active = false,
    this.inset = EdgeInsets.zero,
  });
  final Widget child;
  final VoidCallback? onPressed;
  final bool lit, active;
  final EdgeInsetsGeometry inset;
  @override
  State<BronzeButton> createState() => _BronzeButtonState();
}

class _BronzeButtonState extends State<BronzeButton> {
  bool down = false;
  bool focused = false;
  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    return AnimatedScale(
      scale: down && enabled ? .97 : 1,
      duration: const Duration(milliseconds: 85),
      child: Opacity(
        opacity: enabled ? 1 : .55,
        child: Bronze(
          active: widget.active || down || focused,
          lit: widget.lit,
          Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: widget.onPressed,
              onHighlightChanged: (value) {
                if (mounted) setState(() => down = value);
              },
              onFocusChange: (value) {
                if (mounted) setState(() => focused = value);
              },
              customBorder: const BeveledRectangleBorder(
                borderRadius: BorderRadius.all(Radius.circular(6)),
              ),
              splashColor: const Color(0x44ffcf7b),
              child: Padding(padding: widget.inset, child: widget.child),
            ),
          ),
        ),
      ),
    );
  }
}
