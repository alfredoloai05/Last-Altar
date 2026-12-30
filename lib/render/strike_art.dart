part of 'scene.dart';

// Shared by the weapon trail and contact sparks. Cache one palette per
// silhouette instead of creating a bitmap for each rolled item.
enum _WeaponEdge {
  fist(0x957353, 0xffefbb),
  sword(0xb76816, 0xffcb52),
  shield(0x3754bd, 0x74bfff),
  spear(0x238693, 0x71ffec),
  hammer(0xa73519, 0xff832c),
  knives(0x278585, 0xb2fff4),
  voidBlade(0x642abe, 0xd484ff);

  const _WeaponEdge(this.rim, this.body);
  final int rim, body;
  static _WeaponEdge of(String weapon) => switch (weapon) {
    'Puños' => fist,
    'Espada y escudo' => shield,
    'Lanza' => spear,
    'Martillo' => hammer,
    'Dagas dobles' => knives,
    'Hoja corrupta' => voidBlade,
    _ => sword,
  };
}

extension _StrikeArt on AltarScene {
  // A single damped impulse, never additive across targets of an area hit.
  // Measured in logical screen pixels, independent of camera zoom.
  Offset get _impactOffset {
    if (reduceMotion || preview != null || sim.over) return Offset.zero;
    double amplitude = 0, phase = 0;
    for (final hit in sim.impacts) {
      if (hit.impulse <= 0 || hit.room != sim.room) continue;
      final t = (sim.elapsed - hit.time - hit.delay) / .16;
      if (t <= 0 || t >= 1) continue;
      final force = hit.impulse * (1 - t) * (1 - t);
      if (force <= amplitude) continue;
      amplitude = force;
      phase = t * math.pi * 4;
    }
    return amplitude == 0
        ? Offset.zero
        : Offset(
            math.sin(phase) * amplitude,
            -.60 * math.sin(phase * 1.5) * amplitude,
          );
  }

  void _weaponContact(
    Canvas c,
    _WeaponEdge edge,
    Offset at,
    double t,
    bool heavy,
  ) {
    final tint = edge.body | (((1 - t) * 227).round() << 24);
    switch (edge) {
      case _WeaponEdge.hammer:
        final foot = at.translate(0, 17);
        // Fissures grow along the ground plane. Chunks follow ballistic arcs.
        final radius = math.sqrt(t) * (heavy ? 60 : 38);
        for (int i = 0; i < 7; i++) {
          final a = i * math.pi * 2 / 7 + .1;
          final dir = Offset(math.cos(a), math.sin(a) * .5);
          final tip = foot + dir * (radius * (.69 + .07 * (i % 5)));
          final bend =
              Offset.lerp(foot, tip, .55)! +
              Offset(dir.dy, -dir.dx) * (i.isEven ? 5 : -5);
          final fissure = Path()
            ..moveTo(foot.dx, foot.dy)
            ..lineTo(bend.dx, bend.dy)
            ..lineTo(tip.dx, tip.dy);
          c.drawPath(
            fissure,
            _line
              ..color = Color(tint & 0xff000000 | 0x2f1920)
              ..strokeWidth = 3,
          );
          c.drawPath(
            fissure,
            _line
              ..color = Color(tint)
              ..strokeWidth = 1.2,
          );
          final chip = tip.translate(0, -4 * t * (1 - t) * (12 + 5 * (i % 4)));
          c.drawRect(
            Rect.fromCenter(
              center: chip,
              width: 5 * (1 - t),
              height: 7 * (1 - t),
            ),
            _brush..color = Color(tint),
          );
        }
      case _WeaponEdge.shield:
        final r = 8 + 19 * math.sqrt(t);
        c.drawArc(
          Rect.fromCircle(center: at, radius: r),
          math.pi * (.42 + t * .6),
          math.pi * 1.6,
          false,
          _line
            ..color = Color(tint)
            ..strokeWidth = (1 - t) * 3,
        );
        if (heavy) c.drawCircle(at, r + 4, _line..strokeWidth = 1);
      case _WeaponEdge.voidBlade:
        for (final sign in [-1, 1]) {
          final path = Path()..moveTo(at.dx, at.dy);
          for (var i = 1; i <= 13; i++) {
            final angle = sign * i * .18 + t * 3;
            final d = i * 2.0 * math.sin(t * math.pi);
            path.lineTo(
              at.dx + sign * d * math.cos(angle),
              at.dy + sign * d * math.sin(angle) - i * t,
            );
          }
          c.drawPath(
            path,
            _line
              ..color = Color(tint & 0xff000000 | 0x331456)
              ..strokeWidth = 4,
          );
          c.drawPath(
            path,
            _line
              ..color = Color(tint)
              ..strokeWidth = 1.45,
          );
        }
      case _WeaponEdge.fist:
        c.drawCircle(
          at,
          5 + t * 11,
          _line
            ..color = Color(tint)
            ..strokeWidth = (1 - t) * 2.5,
        );
      default:
        break;
    }
  }

  // A killing blow severs the dissolving spirit in two timed cuts.
  void _finisher(Canvas c, Offset p, double t, bool mirror) {
    if (t >= .63) return;
    final at = p.translate(0, -21);
    if (_particles) _glow(c, at, 32 * (1 - t), 0x66ffc342);
    for (int i = 0; i < 2; i++) {
      final f = (t - .11 * i) / .48;
      if (f < 0 || f >= 1) continue;
      final side = (i == 0) == mirror ? -1.0 : 1.0;
      final dir = Offset(side * 23, 29);
      final a = at + dir * ((f * 2 - 1).clamp(-1, 1).toDouble());
      final b = at + dir * ((f * 6 - 1).clamp(-1, 1).toDouble());
      c.drawLine(
        a,
        b,
        _line
          ..color = const Color(0xffe88522)
          ..strokeWidth = 5 * (1 - f),
      );
      c.drawLine(
        a,
        b,
        _line
          ..color = const Color(0xfffff8bd)
          ..strokeWidth = 2.3 * (1 - f),
      );
    }
  }

  void _heroProjectile(
    Canvas c,
    HeroStrike strike,
    Offset start,
    Offset end,
    double progress,
    int color,
  ) {
    final delta = end - start;
    final arc = switch (strike.type) {
      'arrow' => 12.0,
      'fire' => 33.0,
      _ => 0.0,
    };
    Offset at(double f) =>
        (start + delta * f).translate(0, -4 * arc * f * (1 - f));
    final head = at(progress);
    if (strike.type == 'divine') {
      // Bright lightning branches attach to the travelling tip, not to the
      // target's new position. No vertical full-screen flash.
      final normal = Offset(-delta.dy, delta.dx) / delta.distance;
      final bolt = Path()..moveTo(start.dx, start.dy);
      for (int i = 1; i < 10; i++) {
        final n = _hash(i, strike.combo);
        final spot =
            at(i / 10 * progress) +
            normal * ((i.isEven ? 1 : -1) * (4 + n % 9) * progress);
        bolt.lineTo(spot.dx, spot.dy);
        if (_particles && i % 3 == 0) {
          final branch = spot + delta * .09 + normal * (i.isEven ? 15 : -15);
          c.drawLine(
            spot,
            branch,
            _line
              ..color = Color(color)
              ..strokeWidth = 1.5,
          );
        }
      }
      bolt.lineTo(head.dx, head.dy);
      c.drawPath(
        bolt,
        _line
          ..color = Color(color)
          ..strokeWidth = 4,
      );
      c.drawPath(
        bolt,
        _line
          ..color = const Color(0xffffffeb)
          ..strokeWidth = 2,
      );
      return;
    }
    final arrow = strike.type == 'arrow';
    if (_particles) {
      if (!arrow || strike.charged)
        _glow(c, head, 21, 0x85000000 | (color & 0xffffff));
      for (int i = 0; i < 6; i++) {
        final trail = at(math.max(0, progress - i * .05));
        final size = (arrow ? 2.0 : 5.5) * (1 - i / 7);
        c.drawCircle(
          trail,
          size,
          _brush..color = Color(((193 - i * 28) << 24) | (color & 0xffffff)),
        );
      }
    }
    final tangent = head - at(math.max(0, progress - .05));
    c.save();
    c.translate(head.dx, head.dy);
    c.rotate(tangent.direction);
    _atlas.stamp(
      c,
      ('bolt', strike.type),
      Offset.zero,
      (b) {
        if (arrow) {
          b.stroke(-20, 0, 0, 0, _ink, 2);
          b.stroke(-20, 0, 0, 0, _marble);
          b.polygon([-6, -4, 2, 0, -6, 4, -4, 0], 0xbce4f9);
          b.stroke(-4, -1, 0, 0, 0xffffff);
          for (final sign in [-1, 1]) {
            b.stroke(-21, sign * 3, -16, 0, 0xe85435, 2);
            b.stroke(-18, sign * 3, -13, 0, 0xffd579);
          }
        } else if (strike.type == 'ice') {
          b.polygon([-10, 0, -3, -5, 10, 0, -3, 5], 0x3dc5ff);
          b.polygon([-7, 0, -3, -4, 8, 0], 0xe8ffff);
          b.stroke(-3, 4, 8, 0, 0x8effff);
        } else {
          b.polygon([
            -15,
            -4,
            -8,
            -2,
            -2,
            -6,
            5,
            -4,
            8,
            0,
            5,
            4,
            -2,
            6,
            -13,
            3,
            -9,
            1,
          ], 0xff6427);
          b.oval(1, 0, 5, 4, 0xffcb38);
          b.gem(2, 0, 3, 0xfffee3);
        }
      },
      w: 48,
      h: 24,
      foot: 12,
      scale: strike.charged ? 1.22 : 1,
    );
    c.restore();
  }
}
