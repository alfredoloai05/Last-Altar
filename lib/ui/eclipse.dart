part of 'title_menu.dart';

/// Sky and fire live in the illustration's own 1847 × 851 coordinate system.
/// Each oscillator completes an integer number of cycles in eight seconds.
class _Light extends CustomPainter {
  _Light(this.phase) : super(repaint: phase);
  final Animation<double> phase;
  static const _orbit = math.pi * 2;
  static const _sun = Offset(322, 138);
  static const _embers = Color(0xffffdf83);

  @override
  void paint(Canvas canvas, Size size) {
    final t = phase.value;
    final angle = t * _orbit;
    _corona(canvas, angle);
    _mist(canvas, angle);
    _rocks(canvas, angle);

    // A single localized, slow wave of light on the storm and marble,
    // without a screen-wide flash or abrupt changes in exposure.
    final strike = math.max(0.0, 1 - (t - .58).abs() / .11);
    final charge = Curves.easeInOut.transform(strike);
    if (charge > 0) {
      _glow(
        canvas,
        const Offset(955, 71),
        245,
        const Color(0xffb575ff).withValues(alpha: charge * .56),
      );
      _glow(
        canvas,
        const Offset(1120, 219),
        153,
        const Color(0xff8b5dff).withValues(alpha: charge * .42),
      );
      _glow(
        canvas,
        const Offset(615, 194),
        335,
        const Color(0xffdaacff).withValues(alpha: charge * .29),
      );
      _glow(
        canvas,
        const Offset(210, 360),
        290,
        const Color(0xffa872ff).withValues(alpha: charge * .23),
      );
    }
    _glow(
      canvas,
      const Offset(648, 228),
      61 + 16 * math.sin(angle * 2) + 44 * charge,
      const Color(0x7fd968ff),
    );
    _glow(
      canvas,
      const Offset(544, 336),
      80 + 18 * math.sin(angle * 2 - 1) + 21 * charge,
      const Color(0x51ef5bff),
    );
    _fire(canvas, t, angle);
  }

  void _glow(Canvas c, Offset center, double radius, Color tint) {
    final rect = Rect.fromCircle(center: center, radius: radius);
    c.drawCircle(
      center,
      radius,
      Paint()
        ..blendMode = BlendMode.plus
        ..shader = RadialGradient(
          colors: [tint, tint.withValues(alpha: 0)],
        ).createShader(rect),
    );
  }

  void _corona(Canvas c, double time) {
    // Only the visible arc. The lower half is behind the titan's hair.
    final radius = 207 + 10 * math.sin(time);
    final halo = Rect.fromCircle(center: _sun, radius: radius);
    final band = 136 / radius;
    final amount = .29 + .13 * math.sin(time * 2);
    c.drawArc(
      halo,
      2.59,
      3.24,
      true,
      Paint()
        ..blendMode = BlendMode.plus
        ..shader = RadialGradient(
          colors: [
            const Color(0x00bc1aff),
            const Color(0xffed56fd).withValues(alpha: amount * .6),
            const Color(0xffffba73).withValues(alpha: amount),
            const Color(0x00ec4aff),
          ],
          stops: [band - .22, band - .025, band + .06, 1],
        ).createShader(halo),
    );
    final p = Paint()..isAntiAlias = false;
    for (int i = 0; i < 24; i++) {
      final pos = (i * .61803398875 + time / _orbit) % 1;
      final a = 2.59 + 3.24 * pos;
      final distance = 143 + 9 * math.sin(time * 3 + i * 15);
      final point = _sun + Offset.fromDirection(a, distance);
      final x = _pixel(point.dx), y = _pixel(point.dy);
      final energy =
          math.sin(math.pi * pos) * (.51 + .49 * math.sin(time * 4 + i));
      p.color = const Color(0xfffff1c7).withValues(alpha: energy);
      c.drawRect(Rect.fromLTWH(x, y, 3, 3), p);
      if (i % 6 == 0) {
        c.drawRect(Rect.fromLTWH(x - 6, y, 15, 3), p);
        c.drawRect(Rect.fromLTWH(x, y - 8, 3, 19), p);
      }
    }
  }

  // Hand-stepped cloud banks. Separate distances have different wind speeds.
  static final _veil = Path()
    ..moveTo(0, 0)
    ..relativeLineTo(19, 0)
    ..relativeLineTo(0, -3)
    ..lineTo(37, -3)
    ..lineTo(37, -8)
    ..lineTo(51, -8)
    ..lineTo(51, -6)
    ..lineTo(66, -6)
    ..lineTo(66, -12)
    ..lineTo(75, -12)
    ..lineTo(75, -16)
    ..lineTo(99, -16)
    ..lineTo(99, -14)
    ..lineTo(108, -14)
    ..lineTo(108, -9)
    ..lineTo(138, -9)
    ..lineTo(138, -5)
    ..lineTo(160, -5)
    ..lineTo(160, -3)
    ..lineTo(190, -3)
    ..lineTo(190, 0)
    ..lineTo(165, 0)
    ..lineTo(165, 2)
    ..lineTo(105, 2)
    ..lineTo(105, 4)
    ..lineTo(54, 4)
    ..lineTo(54, 2)
    ..lineTo(32, 2)
    ..lineTo(32, 0)
    ..close();
  void _mist(Canvas c, double time) {
    final p = Paint()..isAntiAlias = false;
    for (final (x, y, scale, depth) in const [
      (812, 446, 1.25, 1),
      (967, 477, 1.5, 1),
      (505, 654, .86, 1),
      (268, 707, 1.38, 2),
      (163, 759, 1.55, 2),
      (867, 554, 1.32, 2),
      (351, 740, 1.07, 3),
      (12, 672, .93, 3),
    ]) {
      final phase = (time / _orbit + x * .377) % 1;
      final opacity = math.sin(phase * math.pi);
      c.save();
      c.translate(
        _pixel(x + (phase - .5) * 105 * depth),
        _pixel(y + 4 * math.sin(time + x)),
      );
      c.scale(scale * (.62 + .09 * depth), scale * .84);
      // A transparent falloff is important where the cloud crosses the
      // tops of the ruins. Two slightly offset silhouettes share a shader.
      p.shader = RadialGradient(
        radius: .49,
        colors: [
          const Color(0xffda9eff).withValues(alpha: opacity * .20),
          const Color(0xffb17ada).withValues(alpha: opacity * .12),
          const Color(0x009f81d9),
        ],
      ).createShader(const Rect.fromLTWH(0, -38, 190, 76));
      c.drawPath(_veil, p);
      c.translate(21, 4);
      c.scale(.72, .65);
      c.drawPath(_veil, p);
      c.restore();
    }
  }

  // Marble splinters follow the floating architecture in the distance.
  static final _stone = Path()
    ..moveTo(-8, -7)
    ..lineTo(4, -10)
    ..lineTo(9, -6)
    ..lineTo(7, 5)
    ..lineTo(2, 11)
    ..lineTo(-6, 9)
    ..lineTo(-10, 3)
    ..close();
  static final _rim = Path()
    ..moveTo(-8, -7)
    ..lineTo(4, -10)
    ..lineTo(9, -6)
    ..lineTo(-3, -3)
    ..lineTo(-7, 6)
    ..lineTo(-10, 3)
    ..close();
  void _rocks(Canvas c, double time) {
    final p = Paint()..isAntiAlias = false;
    for (final (x, y, scale) in const [
      (892, 245, .71),
      (887, 276, .36),
      (960, 355, .52),
      (1043, 195, .44),
      (1080, 262, .9),
      (1000, 299, .25),
      (179, 599, .64),
      (300, 545, .37),
      (262, 623, .42),
      (572, 435, .46),
      (605, 490, .32),
      (82, 552, .41),
    ]) {
      final a = time + x;
      c.save();
      c.translate(
        _pixel(x + 10 * math.cos(a)),
        _pixel(y + scale * 36 * math.sin(a)),
      );
      c.rotate(x + .45 * math.sin(a));
      c.scale(scale);
      c.drawPath(_stone, p..color = const Color(0xff2d1c52));
      c.drawPath(_rim, p..color = const Color(0xff935fc7));
      c.restore();
    }
  }

  double _pixel(double x) => (x / 2).roundToDouble() * 2;

  void _fire(Canvas c, double t, double angle) {
    final flame = math.sin(angle * 7) + .4 * math.sin(angle * 13);
    _glow(c, const Offset(946, 633), 121 + 21 * flame, const Color(0x88ff8d1b));
    _glow(c, const Offset(889, 693), 87 + 10 * flame, const Color(0x39ff8b2a));
    // Build each tongue from ascending bands of hot gas. The base clings to
    // the bowl and only the tip bends with the wind.
    final p = Paint()..isAntiAlias = false;
    for (final (x, y, rows, r) in const [
      (924, 663, 9, 8),
      (957, 660, 12, 11),
      (941, 661, 18, 16),
    ]) {
      final count =
          rows +
          (3 * math.sin(angle * 6 + x) + 1.8 * math.cos(angle * 9 + r)).round();
      for (int j = 0; j < count; j++) {
        final u = j / count;
        final wind = 20 + 14 * math.sin(angle * 2);
        final sway =
            math.sin(u * 8 - angle * 5 + x) * 8 +
            math.sin(u * 13 - angle * 8) * 3;
        final center = _pixel(x + wind * u * u + sway * u);
        final half = _pixel(1 + r * (1 - u));
        final top = y - j * 4.0;
        c.drawRect(
          Rect.fromLTWH(center - half, top, half * 2, 4),
          p..color = u > .6 ? const Color(0xd5ffa32e) : const Color(0xfffee34e),
        );
        if (u < .72)
          c.drawRect(
            Rect.fromLTWH(center - half * .5, top, half, 4),
            p..color = const Color(0xfffff6b3),
          );
      }
    }
    for (int i = 0; i < 24; i++) {
      final rise = (i * .382 + t * (2 + i % 3)) % 1;
      final x =
          945 +
          22 * math.cos(i * 7) +
          rise * (100 + 44 * math.sin(angle * 2 + i));
      final y = 645 - rise * (120 + 22 * (i % 5));
      p.color = _embers.withValues(alpha: .9 * math.sin(math.pi * rise));
      c.drawRect(Rect.fromLTWH(_pixel(x), _pixel(y), 3, 4), p);
    }
  }

  @override
  bool shouldRepaint(_Light old) => phase != old.phase;
}
