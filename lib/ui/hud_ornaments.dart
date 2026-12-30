part of 'hud.dart';

class _Joystick extends StatefulWidget {
  const _Joystick(this.move);
  final void Function(double, double) move;
  @override
  State<_Joystick> createState() => _JoystickState();
}

class _JoystickState extends State<_Joystick> {
  static const radius = 50.0, reach = 32.0;
  int? _pointer;
  Offset _thumb = Offset.zero;

  void _aim(PointerEvent e) {
    if (_pointer != e.pointer) return;
    final delta = e.localPosition - const Offset(radius, radius);
    final len = delta.distance;
    setState(() => _thumb = len > reach ? delta * (reach / len) : delta);
    const deadZone = 4.0;
    if (len <= deadZone) {
      widget.move(0, 0);
      return;
    }
    final strength = ((len - deadZone) / (reach - deadZone)).clamp(.0, 1.0);
    final dir = _isoDirection(delta) * strength;
    widget.move(dir.dx, dir.dy);
  }

  void _stop(PointerEvent e) {
    if (_pointer != e.pointer) return;
    _pointer = null;
    setState(() => _thumb = Offset.zero);
    widget.move(0, 0);
  }

  @override
  void dispose() {
    if (_pointer != null) widget.move(0, 0);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    key: const ValueKey('movement-stick'),
    container: true,
    label: 'Mover guardián',
    child: Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (e) {
        _pointer ??= e.pointer;
        _aim(e);
      },
      onPointerMove: _aim,
      onPointerUp: _stop,
      onPointerCancel: _stop,
      child: SizedBox.square(
        dimension: radius * 2,
        child: AnimatedOpacity(
          opacity: _pointer == null ? .34 : 1,
          duration: const Duration(milliseconds: 120),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0x690D1A2D),
                  border: Border.all(
                    color: const Color(0xA8E7D8B4),
                    width: 1.4,
                  ),
                ),
              ),
              for (int i = 0; i < 4; i++)
                RotatedBox(
                  quarterTurns: i,
                  child: const Align(
                    alignment: Alignment.topCenter,
                    child: Icon(
                      Icons.keyboard_arrow_up_rounded,
                      size: 22,
                      color: Color(0xB8FFEAC6),
                    ),
                  ),
                ),
              Transform.translate(
                offset: _thumb,
                child: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0x9B637188),
                    border: Border.all(
                      color: const Color(0xC0FFEBC4),
                      width: 1.5,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

Offset _isoDirection(Offset delta) {
  final v = Offset(delta.dx + 2 * delta.dy, 2 * delta.dy - delta.dx);
  return v.distanceSquared > 0 ? v / v.distance : Offset.zero;
}

class _Rune extends StatelessWidget {
  const _Rune({
    required this.label,
    required this.color,
    required this.size,
    required this.action,
    this.cooldown = 0,
    this.percent,
    this.badge,
    this.flask,
    this.hint,
  });
  final String label;
  final String? hint;
  final Widget? badge;
  final int? flask;
  final Color color;
  final double size, cooldown;
  final double? percent;
  final VoidCallback action;

  @override
  Widget build(BuildContext context) {
    final progress = percent;
    final charged = progress != null && progress >= 100;
    final remaining = cooldown > 0
        ? '${cooldown.ceil()}'
        : progress != null && !charged
        ? '${progress.floor()}%'
        : null;
    return Semantics(
      button: true,
      label: label,
      value: remaining,
      hint: hint,
      onTap: action,
      excludeSemantics: true,
      child: Tooltip(
        message: label,
        child: GestureDetector(
          onTap: action,
          behavior: HitTestBehavior.opaque,
          child: SizedBox.square(
            dimension: size,
            child: Padding(
              padding: const EdgeInsets.all(2),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          Color.lerp(hudInk, color, charged ? .7 : .28)!,
                          hudInk,
                        ],
                      ),
                      border: Border.all(
                        color: charged ? hudCream : hudGold,
                        width: 1.4,
                      ),
                      boxShadow: [
                        if (charged)
                          BoxShadow(
                            color: color.withAlpha(110),
                            blurRadius: 12,
                          ),
                        const BoxShadow(
                          color: Color(0x96000000),
                          offset: Offset(0, 2),
                          blurRadius: 3,
                        ),
                      ],
                    ),
                  ),
                  if (progress != null)
                    Positioned.fill(
                      child: CircularProgressIndicator(
                        strokeWidth: 3,
                        value: (progress / 100).clamp(0, 1),
                        color: hudGold,
                        backgroundColor: const Color(0xFF4F5364),
                      ),
                    ),
                  Positioned.fill(
                    child: Padding(
                      padding: const EdgeInsets.all(2.5),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: const Color(0x999a7542),
                            width: 1,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Opacity(
                    opacity: remaining == null ? 1 : .32,
                    child: flask == null || flask == 0
                        ? SkillArt(label, size: size * .66)
                        : FlaskArt(flask!, size: size * .66),
                  ),
                  if (remaining != null)
                    Text(remaining, style: hudLetter(16, hudCream, true)),
                  if (badge != null)
                    Positioned(bottom: 0, right: 0, child: badge!),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
