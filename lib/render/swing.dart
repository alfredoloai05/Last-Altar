part of 'scene.dart';

extension CombatPicking on AltarScene {
  /// The hit area extends from the enemy's feet to its head. Keep taps on
  /// nearby terrain working even when zoomed out or a unit is hidden by fog.
  Unit? enemyAt(Offset local) {
    final p = (local - _origin) / _scale;
    Unit? best;
    var score = double.infinity;
    for (final u in sim.units) {
      if (u.hp <= 0 || u.friendly || !sim.revealed(u.x.round(), u.y.round())) {
        continue;
      }
      final foot = _project(u.x, u.y);
      final dx = (p.dx - foot.dx).abs(), dy = foot.dy - p.dy;
      final width = u.boss ? _Boss.byType[u.type]?.width ?? 40 : 17.0;
      final height = _spriteHeight(u);
      if (dx > width || dy < -4 || dy > height + 3) continue;
      final d = dx * dx + (dy - height * .48).abs() * 6;
      if (d < score) {
        score = d;
        best = u;
      }
    }
    return best;
  }
}

double _spriteHeight(Unit u) => u.boss
    ? _Boss.byType[u.type]?.height ?? 87
    : u.flying
    ? 55
    : _Invader.byType[u.type]?.height ?? 42;

/// Impact and motion share the lifetime of one input. The blade trails follow
/// the hand while the sparks stay where the enemy was hit.
extension _WeaponMotion on AltarScene {
  void _showMark(Canvas c, Unit u, Offset p) {
    final focus = p.translate(0, -_spriteHeight(u) - 14 + math.sin(_t * 5) * 2);
    _labels.add(() => _gem(c, focus, 0xff5ef6ef));
  }

  // Hold the contact pose for a few frames on a heavy blow. Controls,
  // simulation and enemy attack warnings continue to run in real time.
  double _swingProgress(HeroStrike swing) {
    final t = (1 - swing.life / swing.total).clamp(0.0, 1.0);
    if (!swing.heavy || !swing.landed || t < .29) return t;
    if (t < .43) return .29;
    return .29 + (t - .43) * .71 / .57;
  }

  void _chargeHalo(Canvas c) {
    final progress = sim.chargeProgress;
    final ready = sim.chargeReady;
    final color = ready ? 0xffffdb77 : 0xff87eeff;
    final size = 31 - 12 * progress;
    _ring(c, Offset.zero, size, color);
    if (_particles) {
      _glow(
        c,
        const Offset(0, -18),
        22 + 15 * progress,
        ready ? 0xaff89427 : 0x8079e9ff,
      );
    }
    for (int i = 0; i < 3; i++) {
      final a = _t * 5 + i * math.pi * 2 / 3;
      _gem(c, Offset(math.cos(a) * size, math.sin(a) * size / 2), color);
    }
  }

  void _dodgeTrail(Canvas c) {
    final t = sim.dodgeProgress;
    final tail = _project(sim.x - sim.dodgeX, sim.y - sim.dodgeY) * (2.2 * t);
    final k = math.sin(t * math.pi);
    for (int i = 0; i < 5; i++) {
      final spot = Offset(0, -6.0 - i * 6);
      c.drawLine(
        spot + tail * (.52 + (i * 3 % 5) * .12),
        spot + tail * .08,
        _line
          ..color = Color(
            ((k * 210).round() << 24) | (i.isEven ? 0x77d8fc : 0xfaffff),
          )
          ..strokeWidth = i == 2 ? 3 : 1.6,
      );
    }
  }

  // The two inward tips indicate the one enemy a tap would hit. Leave the
  // body and the ground telegraphs clear, including under large bosses.
  void _markTarget(Canvas c, Unit u, Offset foot) {
    final offset = u.boss ? _Boss.byType[u.type]?.width ?? 40.0 : 15.0;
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
    final progress = _swingProgress(hit);
    final frame = (progress * 9).floor();
    if (frame >= 8) return;
    final edge = _WeaponEdge.of(hit.weapon);
    final heavy = hit.heavy;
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
      _glow(c, const Offset(36, 0), 31, 0x75000000 | edge.body);
    }
    void trail(Offset offset, double size, double opacity) {
      _atlas.stamp(
        c,
        ('swing', edge, heavy, frame),
        offset,
        (b) => _bladeTrail(b, frame, edge, heavy),
        w: 120,
        h: 96,
        foot: 48,
        scale: size,
        alpha: opacity * (frame < 5 ? 1 : (8 - frame) / 4),
      );
    }

    if (edge == _WeaponEdge.spear) {
      final length =
          (_project(hit.tx, hit.ty) - _project(hit.x, hit.y)).distance;
      c.scale((length / 52).clamp(1.0, 2.3), 1);
    }
    trail(Offset.zero, scale, 1);
    if (edge == _WeaponEdge.knives) {
      c.scale(1, -1);
      c.rotate(.18);
      trail(const Offset(-4, 1), scale * .92, .85);
    }
    c.restore();
  }

  void _impact(Canvas c, HeroStrike hit, Offset point, double t) {
    if (!hit.landed || t < hit.contactFraction) return;
    final f = (t - hit.contactFraction) / (1 - hit.contactFraction);
    final heavy = hit.heavy;
    final edge = _WeaponEdge.of(hit.weapon);
    final tone = edge.body;
    final glow = 0x9b000000 | edge.body;
    if (_particles) _weaponContact(c, edge, point, f, heavy);
    final power = (1 - f) * (heavy ? 1.35 : 1);
    if (hit.charged || hit.combo == 3) {
      final hammer = hit.weapon == 'Martillo';
      if (hammer || hit.weapon == 'Espada' || hit.weapon == 'Hoja corrupta') {
        final center = hammer ? point.translate(0, 17) : _project(hit.x, hit.y);
        final radius = (hammer ? 108 : 79) * math.sqrt(f);
        _ring(c, center, radius, (((1 - f) * 230).round() << 24) | tone);
        if (_particles) {
          _ring(
            c,
            center,
            radius * .88,
            (((1 - f) * 170).round() << 24) | 0xfff0b5,
          );
        }
      }
    }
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

extension _CombatEchoes on AltarScene {
  void _combatEchoes(Canvas c, Rect view) {
    if (sim.impacts.isEmpty) return;
    final labels = <Offset>[];
    for (final hit in sim.impacts) {
      if (hit.room != sim.room) continue;
      final p = _project(hit.x, hit.y);
      if (!view.inflate(hit.boss ? 170 : 94).contains(p)) continue;
      final age = sim.elapsed - hit.time - hit.delay;
      final t = (age / (CombatImpact.lifetime - hit.delay)).clamp(0.0, 1.0);
      final corpse = hit.corpse;
      if (corpse != null && t < .7) {
        final fallen = hit.boss ? _Boss.byType[corpse] : null;
        _layers.add((
          depth: p.dy - .5,
          paint: () => fallen != null
              ? _bossCollapse(c, fallen, p, hit.mirror, t / .7)
              : _dissolve(c, _Invader.byType[corpse], hit, p, t / .7),
        ));
      }
      if (hit.damage == 0 || age < 0) continue;
      if (hit.execution) _labels.add(() => _finisher(c, p, t, hit.mirror));
      final side = hit.boss
          ? (p.dx < 0 ? -46.0 : 46.0)
          : hit.hero
          ? -18.0
          : 0.0;
      var label = p.translate(side, -49 - 35 * math.sqrt(t));
      // Separate simultaneous hits on a single target. Avoid an unreadable
      // tower of numbers in a large crowd.
      bool occupied(Offset point) => labels.any(
        (q) => (point.dx - q.dx).abs() < 32 && (point.dy - q.dy).abs() < 16,
      );
      if (occupied(label)) label = label.translate(0, -18);
      if (occupied(label)) label = label.translate(0, -18);
      if (occupied(label)) continue;
      labels.add(label);
      _labels.add(() => _floatDamage(c, hit, label, t));
    }
  }

  void _dissolve(
    Canvas c,
    _Invader? kind,
    CombatImpact hit,
    Offset p,
    double t,
  ) {
    final foot = kind == _Invader.harpy ? p.translate(0, -33 + 20 * t) : p;
    final center = foot.translate((hit.mirror ? 1 : -1) * 6 * t, 0);
    final edge = -61 + 74 * t;
    if (kind != null) {
      c.save();
      c.clipRect(
        Rect.fromLTWH(center.dx - 42, center.dy + edge, 84, 82),
        doAntiAlias: false,
      );
      _stampInvader(c, kind, 0, center, hit.mirror, alpha: .84 * (1 - t));
      c.restore();
    }
    if (!_particles) return;
    for (int i = 0; i < 13; i++) {
      final n = _hash(i, hit.damage);
      final x = (n % 25 - 12) * (1 + t);
      final y = edge - ((n ~/ 8) % 43) * t;
      final side = (2 + n % 3) * (1 - t);
      final tone = hit.execution
          ? 0xffb441
          : i.isEven
          ? 0x9deef7
          : 0xffeac2;
      c.drawRect(
        Rect.fromLTWH(center.dx + x, center.dy + y, side, side),
        _brush..color = Color((((1 - t) * 240).round() << 24) | tone),
      );
    }
  }

  void _floatDamage(Canvas c, CombatImpact hit, Offset point, double t) {
    final tone = hit.hero
        ? 0xff7971
        : hit.execution
        ? 0xffad50
        : hit.exposed
        ? 0xa3fff5
        : hit.critical
        ? 0xffdc57
        : switch (hit.element) {
            'fire' => 0xff9351,
            'ice' => 0x72edff,
            'divine' => 0xffea8a,
            'void' => 0xe4a1ff,
            'arrow' => 0xaeffba,
            _ => 0xfff6d1,
          };
    final marks = [
      if (hit.hero) 10,
      if (hit.execution) 12,
      if (hit.exposed) 13,
      for (final code in hit.damage.toString().codeUnits) code - 48,
      if (hit.critical) 11,
    ];
    final opacity = ((1 - t) * 3).clamp(0.0, 1.0);
    final size =
        ((hit.critical || hit.execution || hit.exposed ? 1.34 : 1.06) +
            .22 * (1 - 4 * t).clamp(0.0, 1.0)) /
        math.sqrt(_scale);
    for (int i = 0; i < marks.length; i++) {
      final glyph = marks[i];
      // Cache individual digits, never a floating damage value or enemy id.
      _atlas.stamp(
        c,
        ('damage', glyph, tone),
        point.translate((i - (marks.length - 1) / 2) * 8 * size, 0),
        (b) => _paintDigit(b, glyph, tone),
        scale: size,
        alpha: opacity,
        w: 12,
        h: 16,
        foot: 8,
      );
    }
  }
}

void _paintDigit(_Brush b, int glyph, int tone) {
  const font = [
    [7, 5, 5, 5, 7],
    [2, 6, 2, 2, 7],
    [7, 1, 7, 4, 7],
    [7, 1, 7, 1, 7],
    [5, 5, 7, 1, 1],
    [7, 4, 7, 1, 7],
    [7, 4, 7, 5, 7],
    [7, 1, 1, 2, 2],
    [7, 5, 7, 5, 7],
    [7, 5, 7, 1, 7],
    [0, 0, 7, 0, 0],
    [2, 2, 2, 0, 2],
    [7, 7, 2, 7, 5],
    [2, 5, 5, 5, 2],
  ];
  for (final border in [1, 0]) {
    final side = 2 + border * 2;
    for (int row = 0; row < 5; row++) {
      for (int col = 0; col < 3; col++) {
        if (font[glyph][row] & (4 >> col) == 0) continue;
        b.box(
          2 * col - 3 - border,
          2 * row - 5 - border,
          side,
          side,
          border == 1 ? 0x160e20 : tone,
        );
      }
    }
  }
}

/// Native pixel frames. Each arc widens behind the moving tip, then breaks
/// into two thin streaks as the sword returns to rest.
void _bladeTrail(_Brush b, int frame, _WeaponEdge edge, bool heavy) {
  final rim = edge.rim, body = edge.body, shine = _mix(body, 0xffffff, .58);
  const core = 0xfffffe;
  if (edge == _WeaponEdge.spear || edge == _WeaponEdge.fist) {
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

  final width = edge == _WeaponEdge.knives
      ? 7.0
      : heavy
      ? 16.0
      : 11.0;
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
