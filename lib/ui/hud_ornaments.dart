part of 'hud.dart';

/// Pixel portrait designed specifically for the compact, in-game health panel.
class _Portrait extends CustomPainter {
  const _Portrait(this.skin, this.hair, this.gender, this.face, this.affinity);
  final int skin, hair, gender, face, affinity;

  @override
  void paint(Canvas c, Size size) {
    c.scale(size.width / 20, size.height / 20);
    final p = Paint()..isAntiAlias = false;
    void px(int x, int y, int w, int h, Color color) => c.drawRect(
      Rect.fromLTWH(x.toDouble(), y.toDouble(), w.toDouble(), h.toDouble()),
      p..color = color,
    );
    const skins = [0xFFFFDFBF, 0xFFE9B68A, 0xFFD49668, 0xFFA66C4D, 0xFF714536];
    final skinBase = Color(skins[skin.clamp(0, 4)]);
    final hairBase = const Color(0xFF261D25);
    final shade = Color.lerp(skinBase, const Color(0xFF561927), .41)!;
    final light = Color.lerp(skinBase, Colors.white, .34)!;
    final aura = affinity >= 25
        ? hudGold
        : (affinity <= -25 ? hudTwilight : hudCyan);
    const outline = Color(0xFF050B16);
    const cape = Color(0xFF375A91);
    px(6, 2, 9, 15, outline);
    px(4, 4, 13, 9, outline);
    px(3, 6, 15, 6, outline);
    if (gender == 1 || hair == 3) {
      px(3, 8, 14, 9, hairBase);
      px(2, 10, 2, 7, outline);
      px(1, 14, 2, 4, hairBase);
    }
    px(5, 7, 11, 6, skinBase);
    px(7, 13, 8, 2, skinBase);
    px(8, 15, 6, 2, shade);
    px(5, 7, 3, 6, shade);
    px(5, 10, 2, 1, skinBase);
    px(7, 13, 2, 2, shade);
    px(14, 7, 2, 2, light);
    px(12, 11, 2, 1, light);
    px(5, 3, 10, 4, hairBase);
    px(7, 2, 6, 1, hairBase);
    px(4, 5, 5, 5, hairBase);
    px(7, 3, 6, 1, const Color(0xFF654738));
    px(5, 4, 3, 1, const Color(0xFF483647));
    if (hair == 0) {
      px(7, 5, 4, 3, hairBase);
      px(12, 5, 4, 2, hairBase);
      px(3, 6, 2, 3, hairBase);
    } else if (hair == 1) {
      px(3, 3, 3, 3, hairBase);
      px(2, 2, 3, 2, outline);
      px(5, 6, 2, 7, hairBase);
    } else if (hair == 2) {
      px(9, 5, 6, 2, skinBase);
      px(8, 5, 2, 1, hairBase);
    } else {
      px(7, 4, 3, 6, hairBase);
      px(15, 5, 2, 4, hairBase);
      px(8, 3, 1, 4, const Color(0xFF654738));
    }
    px(9, 8, 2, 1, outline);
    px(14, 8, 2, 1, outline);
    px(10, 9, 1, 2, outline);
    px(14, 9, 1, 2, outline);
    if (affinity.abs() >= 25) {
      px(10, 9, 1, 1, aura);
      px(14, 9, 1, 1, aura);
    }
    if (face == 1) px(9, 11, 1, 2, const Color(0xFFA14E47));
    if (face == 2) px(8, 12, 7, 2, hairBase);
    if (face == 3) px(8, 14, 6, 2, hairBase);
    px(11, 13, 2, 1, shade);
    px(4, 15, 12, 5, outline);
    px(2, 17, 16, 3, outline);
    px(3, 17, 12, 3, cape);
    px(6, 15, 5, 1, cape);
    px(14, 17, 3, 3, skinBase);
    px(6, 16, 5, 1, hudMuted);
    px(9, 17, 4, 1, const Color(0xFF9CC9EF));
    px(12, 16, 2, 2, hudGold);
    px(13, 16, 1, 1, hudCream);
    if (affinity.abs() >= 75) {
      for (int i = 3; i <= 17; i++) {
        px(i, 1, 1, 1, aura);
      }
      px(4, 0, 2, 1, aura);
      px(14, 0, 2, 1, aura);
    }
  }

  @override
  bool shouldRepaint(_Portrait old) =>
      old.skin != skin ||
      old.gender != gender ||
      old.hair != hair ||
      old.affinity != affinity ||
      old.face != face;
}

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
    if (len < 3) {
      widget.move(0, 0);
      return;
    }
    final dir = _isoDirection(delta);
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
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0x690D1A2D),
                border: Border.all(color: const Color(0xA8E7D8B4), width: 1.4),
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
  );
}

Offset _isoDirection(Offset delta) {
  final v = Offset(delta.dx + 2 * delta.dy, 2 * delta.dy - delta.dx);
  return v.distanceSquared > 0 ? v / v.distance : Offset.zero;
}

/// Radar rotates coordinates in the same direction as the isometric terrain.
class _Radar extends CustomPainter {
  const _Radar(this.sim);
  final Simulation sim;
  @override
  bool shouldRepaint(_Radar old) => true;
  @override
  void paint(Canvas c, Size size) {
    final r = size.width / 2;
    final center = Offset(r, r);
    final p = Paint();
    c.drawCircle(center, r, p..color = hudGold);
    c.drawCircle(center, r - 1.5, p..color = hudInk);
    c.save();
    c.clipPath(Path()..addOval(Rect.fromCircle(center: center, radius: r - 3)));
    Offset at(double x, double y) {
      final dx = x - sim.x, dy = y - sim.y;
      return Offset(r + (dx - dy) * 1.54, r + (dx + dy) * .77);
    }

    final tx = sim.x.round(), ty = sim.y.round();
    const palette = <String, Color>{
      'grass': Color(0xFF4A6340),
      'forest': Color(0xFF344B30),
      'marble': Color(0xFF938C79),
      'ash': Color(0xFF6C4036),
      'void': Color(0xFF52345F),
      'hades': Color(0xFF34626B),
      'water': Color(0xFF2D506D),
      'rock': Color(0xFF535365),
      'road': Color(0xFFAB9262),
      'dungeon': Color(0xFF485062),
    };
    for (int i = -20; i <= 20; i += 3) {
      for (int j = -20; j <= 20; j += 3) {
        final x = tx + i, y = ty + j;
        final pos = at(x.toDouble(), y.toDouble());
        if ((pos - center).distance > r + 4 || !sim.revealed(x, y)) continue;
        c.drawCircle(
          pos,
          3.5,
          p..color = palette[sim.terrain(x, y)] ?? const Color(0xFF39414A),
        );
      }
    }
    if (!sim.inDungeon) {
      final home = at(0, 0) - center;
      final pin = home.distance > r - 6
          ? center + home * ((r - 6) / home.distance)
          : center + home;
      c.drawRect(
        Rect.fromCenter(center: pin, width: 7, height: 7),
        p..color = hudInk,
      );
      c.drawRect(
        Rect.fromCenter(center: pin, width: 5, height: 5),
        p..color = hudGold,
      );
    }
    for (final unit in sim.units) {
      final pos = at(unit.x, unit.y);
      if ((pos - center).distanceSquared > r * r) continue;
      c.drawCircle(
        pos,
        unit.boss ? 3 : 1.6,
        p..color = unit.friendly ? hudCyan : hudRose,
      );
    }
    c.restore();
    c.drawCircle(center, 3.5, p..color = hudInk);
    c.drawCircle(center, 2.5, p..color = Colors.white);
  }
}

class _Rune extends StatelessWidget {
  const _Rune({
    required this.label,
    required this.icon,
    required this.color,
    required this.size,
    required this.action,
    this.cooldown = 0,
    this.percent,
  });
  final String label;
  final IconData icon;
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
                        color: charged ? hudCream : color.withAlpha(195),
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
                  if (label == 'Corte')
                    CustomPaint(
                      size: Size.square(size * .61),
                      painter: _Blade(
                        remaining == null ? color : color.withAlpha(88),
                      ),
                    )
                  else
                    Icon(
                      icon,
                      color: remaining == null ? color : color.withAlpha(88),
                      size: size * .56,
                    ),
                  if (remaining != null)
                    Text(remaining, style: hudLetter(16, hudCream, true)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Blade extends CustomPainter {
  const _Blade(this.color);
  final Color color;
  @override
  bool shouldRepaint(_Blade old) => old.color != color;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(size.width / 28);
    canvas.rotate(math.pi / 4);
    final p = Paint()..color = color;
    canvas.drawPath(
      Path()
        ..moveTo(-2, 6)
        ..lineTo(-3, -9)
        ..lineTo(0, -15)
        ..lineTo(3, -9)
        ..lineTo(2, 6)
        ..close(),
      p,
    );
    canvas.drawPath(
      Path()
        ..moveTo(0, 5)
        ..lineTo(0, -14)
        ..lineTo(3, -9)
        ..lineTo(2, 5)
        ..close(),
      p..color = Color.lerp(color, hudInk, .45)!,
    );
    canvas.drawRect(const Rect.fromLTWH(-6, 4, 12, 2), p..color = color);
    canvas.drawRect(const Rect.fromLTWH(-1, 6, 2, 7), p);
    canvas.drawCircle(const Offset(0, 13), 2, p);
    canvas.drawCircle(const Offset(0, 5), 1.5, p..color = hudInk);
  }
}

class _Emblem extends CustomPainter {
  const _Emblem(this.color);
  final Color color;
  @override
  bool shouldRepaint(_Emblem old) => old.color != color;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(size.width / 2, size.height / 2);
    final r = size.width / 2;
    final rect = Rect.fromCircle(center: Offset.zero, radius: r);
    final p = Paint()
      ..shader = RadialGradient(
        colors: [color.withAlpha(68), color.withAlpha(5)],
      ).createShader(rect);
    canvas.drawCircle(Offset.zero, r, p);
    p
      ..shader = null
      ..style = PaintingStyle.stroke
      ..strokeWidth = .8
      ..color = color.withAlpha(154);
    canvas.drawCircle(Offset.zero, r - 5, p);
    for (int i = 0; i < 8; i++) {
      canvas.rotate(math.pi / 4);
      final y = i.isEven ? r - 1 : r + 2;
      canvas.drawPath(
        Path()
          ..moveTo(0, -y)
          ..lineTo(-2, -r + 5)
          ..lineTo(0, -r + 8)
          ..lineTo(2, -r + 5)
          ..close(),
        p
          ..style = PaintingStyle.fill
          ..color = color,
      );
    }
    p
      ..color = hudGold
      ..strokeWidth = .8;
    for (final sign in [-1.0, 1.0]) {
      canvas.save();
      canvas.scale(sign, 1);
      canvas.drawLine(Offset(r + 8, 0), Offset(r + 35, 0), p);
      for (int i = 0; i < 3; i++) {
        final x = r + 11 + 5 * i;
        canvas.drawPath(
          Path()
            ..moveTo(x, 0)
            ..quadraticBezierTo(x + 5, -1, x + 5, -6)
            ..close(),
          p,
        );
        canvas.drawPath(
          Path()
            ..moveTo(x, 0)
            ..quadraticBezierTo(x + 5, 1, x + 5, 6)
            ..close(),
          p,
        );
      }
      canvas.restore();
    }
  }
}
