part of 'scene.dart';

enum _Host {
  legion,
  oracles,
  siege,
  beasts;

  String get asset => '$name.webp';
}

// Each row is an animation. Uneven crops preserve the spear, bow and wings.
// Pivots follow the feet, except for the harpy, which turns around its chest.
enum _Invader {
  skeleton(
    _Host.legion,
    .303,
    0,
    163,
    [0, 154, 305, 476, 620, 810],
    [74, 224, 382, 544, 695],
    153,
  ),
  archer(
    _Host.legion,
    .302,
    163,
    327,
    [0, 149, 301, 464, 623, 810],
    [72, 222, 378, 530, 689],
    312,
  ),
  sapper(
    _Host.legion,
    .293,
    327,
    484,
    [0, 146, 302, 464, 621, 810],
    [69, 225, 380, 546, 697],
    471,
  ),
  healer(
    _Host.oracles,
    .31,
    0,
    157,
    [0, 154, 315, 477, 647, 810],
    [68, 232, 395, 558, 710],
    145,
  ),
  warlock(
    _Host.oracles,
    .31,
    157,
    315,
    [0, 151, 312, 470, 631, 810],
    [71, 231, 392, 550, 705],
    307,
  ),
  summoner(
    _Host.oracles,
    .307,
    315,
    486,
    [0, 154, 313, 472, 634, 810],
    [65, 225, 390, 547, 706],
    477,
  ),
  golem(
    _Host.siege,
    .35,
    0,
    160,
    [0, 163, 316, 485, 642, 810],
    [80, 239, 393, 565, 706],
    156,
  ),
  ram(
    _Host.siege,
    .351,
    160,
    326,
    [0, 164, 323, 484, 632, 810],
    [71, 230, 389, 555, 704],
    317,
  ),
  bomber(
    _Host.siege,
    .26,
    326,
    486,
    [0, 159, 319, 479, 639, 810],
    [76, 239, 398, 551, 720],
    478,
  ),
  runner(
    _Host.beasts,
    .227,
    0,
    171,
    [0, 199, 397, 611, 797, 992],
    [100, 305, 509, 711, 900],
    161,
  ),
  harpy(
    _Host.beasts,
    .219,
    171,
    397,
    [0, 174, 380, 618, 797, 992],
    [104, 295, 505, 705, 907],
    300,
  );

  const _Invader(
    this.group,
    this.scale,
    this.top,
    this.bottom,
    this.cuts,
    this.pivots,
    this.baseline,
  );
  final _Host group;
  final double scale, top, bottom, baseline;
  final List<int> cuts, pivots;
  String get asset => group.asset;
  static final byType = {for (final kind in values) kind.name: kind};

  Rect crop(int pose) => Rect.fromLTRB(
    this == harpy && pose == 3 ? 605 : cuts[pose].toDouble(),
    top,
    cuts[pose + 1].toDouble(),
    bottom,
  );

  double get height => (baseline - top) * scale;

  // Only the release frame fires a projectile. A summon is centered on
  // the caster, even when the caster has since moved.
  Offset? muzzle(Shot s) {
    final sign = s.tx - s.x < s.ty - s.y ? -1.0 : 1.0;
    return switch (this) {
      archer => Offset(sign * 21, -26),
      healer => Offset(sign * 21, -30),
      warlock => Offset(sign * 25, -32),
      summoner =>
        s.type == 'void' ? const Offset(0, -40) : Offset(sign * 20, -38),
      _ => null,
    };
  }

  void bake(_Brush b, ui.Image sheet, int pose) {
    final src = crop(pose);
    b.c.scale(2 * scale);
    final anchor = Offset(pivots[pose].toDouble(), baseline);
    b.c.translate(-anchor.dx, -anchor.dy);
    // The tips of the middle two wingbeats interlock, so the cut runs
    // between them rather than slicing either wing straight across.
    if (this == harpy && (pose == 2 || pose == 3)) {
      final side = pose == 2 ? src.left : src.right;
      b.c.clipPath(
        Path()
          ..moveTo(side, top)
          ..lineTo(618, top)
          ..lineTo(618, 310)
          ..lineTo(607, 333)
          ..lineTo(607, bottom)
          ..lineTo(side, bottom)
          ..close(),
        doAntiAlias: false,
      );
    }
    b.c.drawImageRect(
      sheet,
      src,
      src,
      Paint()
        ..isAntiAlias = false
        ..filterQuality = FilterQuality.medium,
    );
  }
}

extension _Invasion on AltarScene {
  void _stampInvader(
    Canvas c,
    _Invader kind,
    int pose,
    Offset center,
    bool mirror, {
    double alpha = 1,
  }) {
    if (_landscapes == null) return;
    _atlas.stamp(
      c,
      (kind, pose),
      center,
      (b) => kind.bake(b, images.fromCache(kind.asset), pose),
      w: 144,
      h: 144,
      foot: kind == _Invader.harpy ? 68 : 16,
      mirror: mirror,
      scale: .5,
      alpha: alpha,
    );
  }

  int _invasionPose(_Invader kind, Unit u, Shot? shot) {
    if (kind == _Invader.harpy) {
      if (shot != null) return 4;
      const wingbeats = [0, 1, 2, 3, 2, 1];
      final phase = (_t * (u.slow > 0 ? 6 : 12)).floor();
      return wingbeats[phase % wingbeats.length];
    }
    if (shot != null) {
      if (kind == _Invader.runner) return shot.life > shot.total * .4 ? 2 : 3;
      return shot.life > shot.total * .28 ? 4 : 0;
    }

    // Anticipate a second swing, but never delay the simulation's first hit.
    if (u.state == 'attack' && u.cd > 0 && u.cd < .19) {
      return kind == _Invader.runner ? 1 : 3;
    }
    if (kind == _Invader.summoner &&
        u.pattern < 4 &&
        u.special > 0 &&
        u.special < .22)
      return 3;

    final stride = _strides[u] ??= _Gait();
    final step = stride.sample(
      _t,
      u.x,
      u.y,
      sim.inDungeon,
      cadence: kind == _Invader.runner ? 2.35 : 2.9,
    );
    if (kind == _Invader.runner) return step;
    if (kind == _Invader.bomber && step == 2) return 3;
    return const [0, 1, 0, 2, 0][step];
  }

  void _invader(Canvas c, Unit u, Offset p, _Invader kind) {
    if (u.intent case final intent?) {
      // Read the same destination and clock as the simulation. The marker
      // remains visible without particles or camera motion.
      final end = _project(u.tx, u.ty);
      const radius = 32 * 1.41421356237 * Threat.radius;
      _ring(c, end, radius, 0xff431920);
      _ring(c, end, radius - 2, intent.color);
      _ring(
        c,
        end,
        (radius - 2) * (u.wind / intent.duration).clamp(0, 1),
        intent.color,
      );
      _labels.add(() {
        _gem(c, p.translate(0, -_spriteHeight(u) - 6), intent.color);
        if (intent == Threat.sabotage)
          _gem(c, end.translate(0, -52), intent.color);
      });
    }
    final shot = _attacks[u];
    final pose = _invasionPose(kind, u, shot);
    // Keep aiming at the last target while reloading. The movement vector
    // is used for combat rules and must never be overwritten by the renderer.
    var mirror = u.dirX < u.dirY;
    if (shot != null && (shot.tx != shot.x || shot.ty != shot.y)) {
      mirror = shot.tx - shot.x < shot.ty - shot.y;
      _aimLeft[u] = mirror;
    } else if (u.state == 'attack') {
      mirror = _aimLeft[u] ?? mirror;
    }
    final flying = kind == _Invader.harpy;
    final strike = shot != null && shot.type == 'hit'
        ? math.sin(math.pi * shot.life / shot.total)
        : 0.0;
    final center = p.translate(
      (mirror ? -4 : 4) * strike,
      flying ? -33 + math.sin(_t * 4) * 2.5 + 10 * strike : 0,
    );
    final width = switch (kind) {
      _Invader.golem || _Invader.ram => 38.0,
      _Invader.runner => 32.0,
      _Invader.harpy => 19.0,
      _ => 25.0,
    };
    _layers.add((
      depth: p.dy + (flying ? 24 : 0),
      paint: () {
        _shadow(c, p, width);
        if (u.poison > 0 || u.slow > 0) {
          _ring(c, p, width * .58, u.poison > 0 ? 0xffa3ec53 : 0xff70efff);
        }
        if (kind == _Invader.bomber) {
          final fuse = p.translate(mirror ? -13 : 13, -26);
          _glow(c, fuse, 10 + math.sin(_t * 15) * 2, 0x98ff8d22);
        }
        final behind =
            center.dy > 0 &&
            center.dy < kind.height - 9 &&
            center.dx.abs() < width * .52 &&
            sim.respawn <= 0;
        _stampInvader(c, kind, pose, center, mirror, alpha: behind ? .60 : 1);
        if (shot != null && shot.type == 'heal') {
          _glow(c, center.translate(mirror ? -21 : 21, -30), 12, 0xad55ffac);
        }
        if (u.hp < u.maxHp)
          _health(
            c,
            // A health bar above a foreground foe would cover the hero's face.
            behind ? p.translate(0, 9) : center.translate(0, -kind.height - 4),
            u.hp / u.maxHp,
            22,
            0xfff56050,
          );
      },
    ));
  }

  // The bomber is removed on impact. Its short-lived area strike owns
  // the final frame and the flash at the original point of impact.
  void _detonation(Canvas c, Offset p, bool mirror, double t) {
    if (t < .15) _stampInvader(c, _Invader.bomber, 4, p, mirror);
    final focus = p.translate(0, -15);
    final flare = math.sin(math.pi * math.sqrt(t));
    _glow(c, focus, 5 + 54 * flare, 0xdfff4f08);
    _glow(c, focus, 3 + 31 * flare, 0xffffda55);
    if (!_particles) return;
    for (var i = 0; i < 13; i++) {
      final a = i * 2.4;
      final k = (i % 4 + 4) * 8 * math.sqrt(t);
      final point = focus.translate(
        math.cos(a) * k,
        math.sin(a) * k * .64 + 38 * t * t - 21 * t,
      );
      final side = (1 - t) * (i % 3 + 3);
      c.drawRect(
        Rect.fromCenter(center: point, width: side, height: side),
        _brush..color = Color(i.isEven ? 0xffffbd38 : 0xffff7412),
      );
    }
  }
}
