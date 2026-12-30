part of 'scene.dart';

enum _BossPose { ready, stepA, stepB, attack, windup, charged, impact, fury }

// Sheet coordinates are in pixels. The extended weapons and coils require
// different horizontal cuts in each row. Pin movement to the feet or coil.
enum _Boss {
  minotaur(
    .41,
    222,
    0xffff963b,
    [225, 446, 654, 219, 423, 668],
    [96, 320, 544, 745, 108, 327, 535, 769],
    [204, 206, 207, 204, 440, 440, 437, 440],
    Offset(122, 326),
    Offset(346, 327),
  ),
  hydra(
    .43,
    222,
    0xff8bf64a,
    [210, 442, 664, 217, 433, 669],
    [101, 325, 548, 755, 106, 325, 532, 769],
    [214, 206, 214, 214, 439, 439, 433, 439],
    Offset(121, 373),
    Offset(348, 361),
  ),
  medusa(
    .39,
    222,
    0xffbeff42,
    [209, 439, 662, 213, 433, 663],
    [105, 323, 541, 758, 103, 326, 537, 777],
    [214, 209, 212, 214, 439, 439, 439, 439],
    Offset(120, 322),
    Offset(345, 316),
  ),
  hades(
    .46,
    222,
    0xff59faff,
    [215, 434, 646, 209, 426, 671],
    [117, 338, 558, 764, 116, 340, 535, 794],
    [200, 201, 203, 197, 433, 434, 430, 433],
    Offset(120, 330),
    Offset(350, 300),
  ),
  titan(
    .535,
    219,
    0xffffcb47,
    [219, 441, 659, 218, 443, 670],
    [96, 321, 542, 753, 106, 330, 554, 780],
    [211, 212, 213, 207, 436, 437, 436, 437],
    Offset(114, 319),
    Offset(344, 327),
  ),
  abyss(
    .51,
    222,
    0xfff456ff,
    [219, 431, 662, 204, 441, 663],
    [105, 325, 564, 779, 106, 324, 554, 775],
    [210, 206, 208, 207, 431, 432, 430, 431],
    Offset(131, 327),
    Offset(341, 320),
  );

  const _Boss(
    this.scale,
    this.divider,
    this.color,
    this.cuts,
    this.x,
    this.y,
    this.windupCore,
    this.chargedCore,
  );

  final double scale, divider;
  final int color;
  final List<int> cuts, x, y;
  final Offset windupCore, chargedCore;
  static final byType = {for (final boss in values) boss.name: boss};
  String get asset => '$name.webp';
  bool get doubleStrike => this == titan || this == abyss;

  Rect crop(_BossPose pose) {
    final col = pose.index % 4;
    final second = pose.index >= 4;
    final cut = (second ? 3 : 0) + col;
    return Rect.fromLTRB(
      col == 0 ? 0 : cuts[cut - 1].toDouble(),
      second ? divider : 0,
      col == 3 ? 888 : cuts[cut].toDouble(),
      second ? 444 : divider,
    );
  }

  Offset pivot(_BossPose pose) =>
      Offset(x[pose.index].toDouble(), y[pose.index].toDouble());

  // Coordinates of the drawing, independent of the target's later movement.
  Offset? muzzle(Shot s) {
    final side = s.tx - s.x < s.ty - s.y ? -1.0 : 1.0;
    return switch (this) {
      hydra => Offset(side * 48, -42),
      medusa => Offset(side * 41, -57),
      hades => Offset(side * 50, -51),
      _ => null,
    };
  }
}

extension _BossBattle on AltarScene {
  _BossPose _bossPose(Unit u, _Boss kind, Shot? shot) {
    if (u.wind > 0) {
      final total = shot?.type == 'warn' ? shot!.total : (u.enraged ? .9 : 1.5);
      return u.wind > total * .62 ? _BossPose.windup : _BossPose.charged;
    }
    if (shot != null && shot.type != 'warn') {
      if (shot.type == 'fire') return _BossPose.impact;
      return _BossPose.attack;
    }
    if (u.state == 'attack' && u.cd > 0 && u.cd < .17) return _BossPose.windup;
    final motion = _strides[u] ??= _Gait();
    final step = motion.sample(
      _t,
      u.x,
      u.y,
      sim.inDungeon,
      cadence: kind == _Boss.titan ? 1.42 : 1.95,
    );
    final idle = u.enraged ? _BossPose.fury : _BossPose.ready;
    return switch (step) {
      1 => _BossPose.stepA,
      3 => _BossPose.stepB,
      _ => idle,
    };
  }

  void _boss(Canvas c, Unit u, Offset p, _Boss kind) {
    if (_landscapes == null) return;
    final shot = _attacks[u];
    final pose = _bossPose(u, kind, shot);
    final src = kind.crop(pose);
    final pivot = kind.pivot(pose);
    final size = kind.scale;
    final hovering = kind == _Boss.abyss;
    final height = (kind.y.first + 3) * size + (hovering ? 12 : 0);
    final width = kind.doubleStrike || kind == _Boss.hydra ? 80.0 : 58.0;
    var mirror = u.dirX < u.dirY;
    if (u.wind > 0) {
      mirror = u.tx - u.x < u.ty - u.y;
      _aimLeft[u] = mirror;
    } else if (shot != null && (shot.x != shot.tx || shot.y != shot.ty)) {
      mirror = shot.tx - shot.x < shot.ty - shot.y;
      _aimLeft[u] = mirror;
    } else if (u.state == 'attack' || u.state == 'charge') {
      mirror = _aimLeft[u] ?? mirror;
    }
    final pulse = math.sin(_t * 6);
    final stance = p.translate(0, hovering ? -11 + math.sin(_t * 2.4) * 3 : 1);
    final coversHero =
        sim.respawn <= 0 &&
        p.dy > 0 &&
        p.dy < height - 5 &&
        p.dx.abs() < width * .55;
    _layers.add((
      depth: p.dy,
      paint: () {
        _shadow(c, p, width);
        _ring(
          c,
          p,
          width * .45,
          u.poison > 0
              ? 0xffa3ec53
              : u.slow > 0
              ? 0xff70efff
              : u.enraged
              ? 0xffff4f31
              : 0xcafa7052,
        );
        if (u.enraged || hovering) {
          _glow(
            c,
            stance.translate(0, -height * .43),
            width * .96 + 5 * pulse,
            u.enraged ? 0xb6ff3022 : 0x929422ed,
          );
        }
        if (u.enraged && _particles) {
          _embers(c, stance.translate(-width * .27, -6), 0xff5839, 4);
          _embers(c, stance.translate(width * .27, -7), 0xff9a48, 4);
        }

        // A single visible boss can use its native sheet directly without
        // adding a second set of large textures to the scene's sprite atlas.
        c.save();
        c.translate(stance.dx, stance.dy);
        c.scale(mirror ? -size : size, size);
        c.translate(-pivot.dx, -pivot.dy);
        c.drawImageRect(
          images.fromCache(kind.asset),
          src,
          src,
          _bossInk..color = Color(coversHero ? 0x80ffffff : 0xffffffff),
        );
        c.restore();

        if (u.wind > 0) {
          final core = pose == _BossPose.windup
              ? kind.windupCore
              : kind.chargedCore;
          final local = (core - pivot) * size;
          final focus = stance.translate(
            mirror ? -local.dx : local.dx,
            local.dy,
          );
          _exposed(c, focus, kind, pose == _BossPose.charged);
        }
        if (u.boss || u.hp < u.maxHp) {
          _health(
            c,
            p.translate(0, -height - 5),
            u.hp / u.maxHp,
            width,
            u.wind > 0
                ? 0xffffda68
                : u.enraged
                ? 0xffff5133
                : 0xffdf4458,
          );
        }
      },
    ));
  }

  void _exposed(Canvas c, Offset focus, _Boss kind, bool charged) {
    final pulse = math.sin(_t * 10);
    _glow(
      c,
      focus,
      (charged ? 22 : 15) + pulse * 3,
      0xb0000000 | (kind.color & 0xffffff),
    );
    c.save();
    c.translate(focus.dx, focus.dy);
    c.rotate(math.pi * .25);
    final edge = (charged ? 8.5 : 7.0) + pulse;
    for (var i = 0; i < 4; i++) {
      c.rotate(math.pi * .5);
      c.drawRect(
        Rect.fromLTWH(edge - 4, -edge, 5.4, 1.4),
        _brush..color = const Color(0xffffed9a),
      );
      c.drawRect(Rect.fromLTWH(edge, -edge, 1.4, 5.4), _brush);
    }
    c.restore();
  }
}

extension _BossSignals on AltarScene {
  // The area strike has radius two in world space. Its projection is a
  // 2:1 ellipse. Keep the edge fixed while the inner ring counts down.
  static const _radius = 2 * 32 * math.sqrt2;

  void _warnAttack(Canvas c, Shot shot) {
    // A restored shot contains coordinates but no live source reference.
    final source =
        shot.source ??
        sim.units
            .where(
              (u) =>
                  u.boss &&
                  u.wind > 0 &&
                  u.x == shot.x &&
                  u.y == shot.y &&
                  u.tx == shot.tx &&
                  u.ty == shot.ty,
            )
            .firstOrNull;
    if (source == null) {
      // A trap warning starts and ends on its own tile.
      if (shot.x == shot.tx && shot.y == shot.ty) _warning(c, shot);
      return;
    }
    if (source.hp <= 0 || source.wind <= 0) return;
    final kind = _Boss.byType[source.type];
    if (kind == null) return;
    _attacks[source] = shot;
    final progress = (1 - source.wind / shot.total).clamp(0.0, 1.0);
    final target = _project(shot.tx, shot.ty);
    final origin = _project(shot.x, shot.y);
    if (kind.doubleStrike && (origin - target).distanceSquared > 1) {
      _dangerZone(c, origin, progress);
    }
    _dangerZone(c, target, progress);
    for (final (x, y) in source.flanks) {
      _dangerZone(c, _project(x, y), progress);
    }
  }

  void _dangerZone(Canvas c, Offset center, double progress) {
    final oval = Rect.fromCenter(
      center: center,
      width: _radius * 2,
      height: _radius,
    );
    c.drawOval(
      oval,
      _brush..color = Color.fromARGB(67 + (progress * 50).round(), 238, 22, 42),
    );
    c.drawOval(
      oval,
      _line
        ..strokeWidth = 3.5
        ..color = const Color(0xd0461122),
    );
    c.drawOval(
      oval,
      _line
        ..strokeWidth = 1.8
        ..color = const Color(0xffff5849),
    );
    c.drawArc(
      oval.deflate(3.1),
      -math.pi * .5,
      2 * math.pi * progress,
      false,
      _line
        ..strokeWidth = 2.15
        ..color = const Color(0xffffdb75),
    );
    _ring(c, center, _radius * (1 - progress), 0xbfffaa72);
    for (var i = 0; i < 8; i++) {
      final a = i * math.pi / 4 - math.pi * .5;
      _gem(
        c,
        center.translate(_radius * math.cos(a), _radius * .5 * math.sin(a)),
        i / 8 < progress ? 0xfffffc78 : 0xffff5135,
      );
    }
  }

  // Damage is immediate. Draw at the recorded impact point independently
  // of the hero moving away or the Minotaur having finished its charge.
  void _bossImpact(Canvas c, Shot s, _Boss kind, Rect view) {
    final start = _project(s.x, s.y);
    final end = _project(s.tx, s.ty);
    if (!view.overlaps(Rect.fromPoints(start, end).inflate(150))) return;
    final t = (1 - s.life / s.total).clamp(0.0, 1.0);
    final fade = (255 * (1 - t)).round();
    final tone = kind.color & 0xffffff;
    final tint = tone | (fade << 24);
    final edge = _radius * math.sqrt(t);
    _glow(c, end, 5 + 47 * (1 - t), 0x9a000000 | tone);
    _ring(c, end, edge, tint);
    if (_particles) {
      for (var i = 0; i < 14; i++) {
        final a = i * math.pi / 7;
        final r = edge * (.72 + .08 * (i % 4));
        final q = end.translate(
          math.cos(a) * r,
          math.sin(a) * r * .5 - math.sin(math.pi * t) * (8 + 5 * (i % 5)),
        );
        final size = 1 + (1 - t) * (2 + i % 3);
        c.drawRect(
          Rect.fromCenter(center: q, width: size, height: size * 1.4),
          _brush..color = Color(tint),
        );
      }
    }
    if (start == end) return;
    final side = end.dx < start.dx ? -1.0 : 1.0;
    switch (kind) {
      case _Boss.minotaur:
        if (t < .5 && _particles) {
          for (var i = -1; i <= 1; i++) {
            final lane = Offset(0, -22 + i * 9.0);
            c.drawLine(
              Offset.lerp(start, end, t * 2)! + lane,
              end + lane,
              _line
                ..color = Color(tint)
                ..strokeWidth = 2,
            );
          }
        }
      case _Boss.medusa:
        if (t < .42) {
          final eyes = start.translate(side * 18, -55);
          final target = end.translate(0, -16);
          c.drawLine(
            eyes,
            target,
            _line
              ..strokeWidth = 6
              ..color = const Color(0x71aaff26),
          );
          c.drawLine(
            eyes,
            target,
            _line
              ..strokeWidth = 1.8
              ..color = const Color(0xfffbffbb),
          );
        }
      case _Boss.hydra:
        _glow(c, start.translate(0, -34), 35 * (1 - t) + 3, 0xb787ff47);
        if (_particles) _embers(c, start.translate(0, -26), tone, 7);
      case _Boss.hades:
        if (_particles) _embers(c, start, tone, 12);
      case _Boss.titan:
        if (_particles)
          _glow(c, end.translate(0, -9), 52 * (1 - t) + 2, 0xe1ffda68);
      case _Boss.abyss:
        _ring(c, end, _radius * (1 - t), tint);
    }
  }
}
