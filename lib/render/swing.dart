part of 'scene.dart';

/// Impact and motion share the lifetime of one input. The blade trails follow
/// the hand while the sparks stay where the enemy was hit.
extension _WeaponMotion on AltarScene {
  // The two inward tips indicate the one enemy a tap would hit. Leave the
  // body and the ground telegraphs clear, including under large bosses.
  void _markTarget(Canvas c, Unit u, Offset foot) {
    final offset = u.boss ? 33.0 : 15.0;
    final color = sim.attackCooldown == 0 ? 0xffffad35 : 0xff72dbea;
    final x = foot.dx.roundToDouble(), y = foot.dy.roundToDouble() + 1;
    for (final sign in [-1, 1]) {
      final tip = x + sign * offset;
      for (int i = 0; i < 5; i++) {
        final cx = tip + sign * i;
        _brush.color = const Color(0xff301722);
        c.drawRect(Rect.fromLTRB(cx - 1, y - i - 1, cx + 2, y + i + 2), _brush);
      }
      for (int i = 0; i < 5; i++) {
        final cx = tip + sign * i;
        _brush.color = i < 2 ? const Color(0xfffff5cc) : Color(color);
        c.drawRect(Rect.fromLTRB(cx, y - i, cx + 1, y + i + 1), _brush);
      }
    }
  }

  void _swing(
    Canvas c,
    HeroStrike hit,
    Offset rider,
    bool mirror,
    double angle,
  ) {
    final progress = (1 - hit.life / hit.total).clamp(0.0, 1.0);
    final frame = (progress * 9).floor();
    if (frame >= 8) return;
    final thrust = hit.weapon == 'Lanza' || hit.weapon == 'Puños';
    final heavy = hit.critical || hit.combo == 3 || hit.weapon == 'Martillo';
    final violet = hit.type == 'void';
    final reverse = hit.combo == 2;
    final scale = switch (hit.weapon) {
      'Puños' => .55,
      'Dagas dobles' => .8,
      _ => heavy ? 1.13 : 1.0,
    };
    c.save();
    c.translate(rider.dx, rider.dy - 19);
    if (mirror) c.scale(-1, 1);
    c.rotate(angle);
    if (reverse) c.scale(1, -1);
    if (heavy && _particles) {
      _glow(c, const Offset(36, 0), 31, violet ? 0x7da941ff : 0x7df6982c);
    }
    void trail(Offset offset, double size, double opacity) {
      _atlas.stamp(
        c,
        ('swing', thrust, violet, heavy, frame),
        offset,
        (b) => _bladeTrail(b, frame, thrust, violet, heavy),
        w: 120,
        h: 96,
        foot: 48,
        scale: size,
        alpha: opacity * (frame < 5 ? 1 : (8 - frame) / 4),
      );
    }

    trail(Offset.zero, scale, 1);
    if (hit.weapon == 'Dagas dobles') {
      trail(const Offset(-7, 6), scale * .9, .8);
    }
    c.restore();
  }

  void _impact(Canvas c, HeroStrike hit, Offset point, double t) {
    if (!hit.landed || t < .18) return;
    final f = (t - .18) / .82;
    final heavy = hit.critical || hit.combo == 3 || hit.weapon == 'Martillo';
    final violet = hit.type == 'void';
    final tone = violet ? 0xe595ff : 0xffb53d;
    final glow = violet ? 0x9bce4aff : 0x9bff871f;
    final power = (1 - f) * (heavy ? 1.35 : 1);
    final b = _Brush(c);
    c.save();
    c.translate(point.dx.roundToDouble(), point.dy.roundToDouble());
    if (_particles) {
      _glow(c, Offset.zero, 27 * power, glow);
      for (int i = 0; i < (heavy ? 11 : 7); i++) {
        final k = _hash(i, hit.combo);
        final angle = k % 628 / 100;
        final radius = 6 + (11 + k % 19) * f;
        final x = (radius * math.cos(angle)).round();
        final y = (radius * math.sin(angle) + 9 * f * f).round();
        final r = (3 * power).round();
        b.stroke(
          x,
          y,
          x + (r * math.cos(angle)).round(),
          y + (r * math.sin(angle)).round(),
          tone,
          power > .55 ? 2 : 1,
        );
        if (power > .25) b.dot(x, y, 0xffffec);
      }
    }
    final r = (power * power * 12).round();
    if (r > 0) {
      b.gem(0, 0, r ~/ 2 + 2, tone);
      b.star(0, 0, r + 1, tone);
      b.star(0, 0, r, 0xffffec);
      if (heavy && r > 5) {
        for (final sign in [-1, 1]) {
          b.stroke(-r ~/ 2, -sign * r ~/ 2, r ~/ 2, sign * r ~/ 2, 0xffffec);
        }
      }
    }
    c.restore();
  }
}

/// Native pixel frames. Each arc widens behind the moving tip, then breaks
/// into two thin streaks as the sword returns to rest.
void _bladeTrail(_Brush b, int frame, bool thrust, bool violet, bool heavy) {
  final rim = violet
      ? 0x7133d5
      : heavy
      ? 0xcb421c
      : 0xc67528;
  final body = violet
      ? 0xc173ff
      : heavy
      ? 0xff942c
      : 0xffcb52;
  final shine = violet ? 0xf2ccff : 0xfff6b2;
  const core = 0xfffffe;
  if (thrust) {
    final end = const [20, 32, 46, 54, 54, 55, 56, 57][frame];
    final start = end - const [8, 11, 18, 26, 24, 17, 12, 7][frame];
    b.polygon([start, 0, end - 8, -3, end, 0, end - 8, 3], body);
    b.stroke(start + 2, 0, end, 0, core);
    for (final dir in [-1, 1]) {
      b.stroke(start - 4, dir * 5, end - 7, dir * 4, shine);
    }
    return;
  }
  final (tail, tip) = const [
    (-1.28, -.85),
    (-1.37, -.38),
    (-1.38, .12),
    (-1.28, .54),
    (-1.05, .91),
    (-.65, 1.15),
    (-.08, 1.26),
    (.45, 1.30),
  ][frame];
  final radius = 35 + frame * .94;
  void ribbon(double r, double width, double from, double to, int tone) {
    final points = <int>[];
    const n = 20;
    for (int i = 0; i <= 2 * n; i++) {
      final u = i <= n ? i / n : (2 * n - i) / n;
      final angle = from + (to - from) * u;
      final length = r - (i <= n ? 0 : width * math.sin(math.pi * u) * u);
      points.add((length * math.cos(angle)).round());
      points.add((length * math.sin(angle)).round());
    }
    b.polygon(points, tone);
  }

  final width = heavy ? 16.0 : 11.0;
  ribbon(radius + 1, width + 4, tail, tip, rim);
  ribbon(radius, width + 1, tail, tip, body);
  ribbon(radius - 1, width * .75, tail, tip, shine);
  ribbon(radius - 1, width * .46, tail + .12, tip, core);
  if (frame >= 1 && frame <= 6) {
    ribbon(radius + 4, 2.5, tail + .30, tip - .08, shine);
    ribbon(radius - 11, 3, tail, tip - .35, body);
    final x = (radius * math.cos(tip)).round();
    final y = (radius * math.sin(tip)).round();
    b.star(x, y, heavy ? 4 : 2, core);
  }
}
