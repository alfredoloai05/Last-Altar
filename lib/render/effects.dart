part of 'scene.dart';

const _ascensionDuration = 1.6;

/// Every light and hit is derived from the current frame or simulation shot.
/// There are no timers retaining entities after a run ends.
extension _Effects on AltarScene {
  void _ring(Canvas c, Offset p, double radius, int color) {
    c.drawOval(
      Rect.fromCenter(center: p, width: radius * 2, height: radius),
      _line
        ..color = Color(color)
        ..strokeWidth = 1.25,
    );
  }

  void _glow(Canvas c, Offset p, double r, int color) {
    final shader = _lightPalette.putIfAbsent(
      color,
      () => ui.Gradient.radial(Offset.zero, 1, [
        Color(color),
        Color(color & 0x00ffffff),
      ]),
    );
    c.save();
    c.translate(p.dx, p.dy);
    c.scale(r);
    c.drawCircle(Offset.zero, 1, _shading..shader = shader);
    c.restore();
  }

  void _gem(Canvas c, Offset p, int color) {
    c.save();
    c.translate(p.dx, p.dy);
    c.rotate(math.pi / 4);
    c.drawRect(
      const Rect.fromLTWH(-4, -4, 8, 8),
      _brush..color = const Color(0xee1f2132),
    );
    c.drawRect(const Rect.fromLTWH(-3, -3, 6, 6), _brush..color = Color(color));
    c.drawRect(
      const Rect.fromLTWH(-2, -2, 2, 2),
      _brush..color = const Color(0xfffffdc9),
    );
    c.restore();
  }

  void _embers(Canvas c, Offset p, int tone, int count) {
    for (var i = 0; i < count; i++) {
      final k = _hash(i, 71);
      final q = (_t * (.53 + k % 7 * .05) + i * .33) % 1;
      final x = (k % 19 - 9) * (1 + q) + math.sin(q * 7 + i) * 4;
      final y = -q * (22 + (k >> 4) % 24);
      c.drawRect(
        Rect.fromLTWH(p.dx + x, p.dy + y, 1.5, 1.5 + q * 2),
        _brush
          ..color = Color((((1 - q) * 236).round() << 24) | (tone & 0xffffff)),
      );
    }
  }

  void _atmosphere(Canvas c, Rect view) {
    if (sim.inDungeon) {
      c.drawRect(view, _brush..color = const Color(0x33120e38));
      _glow(c, Offset.zero, 170, 0x65f79a38);
      return;
    }
    _horizonLight(c, view);
    final altar = _project(0, 0);
    final began = _ascension;
    if (began != null && _particles && view.inflate(96).contains(altar)) {
      // Behind the structures and residents, even when the hero stands
      // directly between the camera and the flame.
      final t = (_t - began) / _ascensionDuration;
      final pulse = math.sin(t * math.pi);
      final hearth = _Architecture(
        'altar',
        _masonry('altar', sim.structures.first.level, _rank),
        _tier,
      );
      final focus = altar + hearth.light;
      _ring(c, altar, 24 + 62 * t, ((pulse * 202).round() << 24) | 0xffda66);
      _glow(c, focus, 1 + 77 * pulse, 0xcaffc856);
      for (final side in [-1, 1]) {
        _embers(
          c,
          focus.translate(side * 35 * pulse, -18 * t),
          0xffe080,
          (14 * pulse).round(),
        );
      }
    }
    if (sim.night) {
      if (view.inflate(145).contains(altar)) {
        _glow(
          c,
          altar,
          134 + (sim.flameLevel - 2) * 18 + 5 * math.sin(_t * 6),
          _tier < 0
              ? 0x965f2cba
              : sim.flameLevel >= 4
              ? 0xadff6e32
              : 0x9fffb730,
        );
      }
      _glow(c, Offset.zero, 84, 0x5e67c1de);
      if (_particles) {
        for (final b in sim.structures) {
          if (!villagePlans.containsKey(b.type) || b.hp <= 0) continue;
          final p = _project(b.x, b.y).translate(0, -15);
          if (!view.inflate(54).contains(p)) continue;
          _glow(c, p, 41 + 3 * math.sin(_t * 4 + b.y), 0x83ffae4b);
        }
      }
    }
  }

  void _activeAuras(Canvas c) {
    if (sim.respawn > 0) return;
    final shield = sim.barrier > 0;
    final fury = sim.arcaneMight > 0;
    if (!shield && !fury && sim.brewRegen <= 0) return;
    final tint = shield
        ? 0xffffd05c
        : fury
        ? 0xffff7249
        : 0xff59ffab;
    final radius = 22 + 2 * math.sin(_t * 4);
    _ring(c, Offset.zero, radius, tint);
    if (!_particles) return;
    _glow(c, const Offset(0, -12), 40, (0x5a000000 | (tint & 0xffffff)));
    for (int i = 0; i < 3; i++) {
      final t = _t * 1.8 + i * (2 * math.pi / 3);
      _gem(c, Offset(math.cos(t) * radius, math.sin(t) * radius * .5), tint);
    }
  }

  void _finish(Canvas c, Rect view) {
    if (_particles) {
      if (preview == null &&
          !sim.night &&
          !sim.inDungeon &&
          !_wilds.sky.wet &&
          _wilds.sky != Weather.fog) {
        _sunRays(c, view);
      }
      for (int i = 0; i < 30; i++) {
        final k = _hash(i, sim.seed);
        final y =
            (k % 500 - _t * (4 + k % 7) - sim.y * 16) % view.height + view.top;
        final x =
            (k % 1900 + 13 * math.sin(i + _t * .4) - sim.x * 32) % view.width +
            view.left;
        final a = (90 + 70 * math.sin(_t * 2 + i)).round();
        c.drawRect(
          Rect.fromLTWH(x, y, 2, 2),
          _brush..color = Color((a << 24) | _wilds.mote),
        );
      }
    }
    final opacity = sim.hp / sim.maxHp < .24 && sim.respawn <= 0;
    c.save();
    c.translate(view.center.dx, view.center.dy);
    c.scale(view.width * .72, view.height * .72);
    final vignette = opacity
        ? 0xbba81018
        : sim.inDungeon
        ? 0xff000220
        : sim.night
        ? 0x9f000624
        : 0x5f0c1026;
    _shading.shader = _lightPalette.putIfAbsent(
      vignette,
      () => ui.Gradient.radial(
        Offset.zero,
        1,
        [Color(vignette & 0xffffff), Color(vignette)],
        [.42, 1],
      ),
    );
    c.drawRect(const Rect.fromLTWH(-1, -1, 2, 2), _shading);
    c.restore();
  }

  void _health(Canvas c, Offset p, double fraction, double width, int tone) {
    _labels.add(() {
      final left = p.dx - width / 2;
      c.drawRect(
        Rect.fromLTWH(left - 1, p.dy - 1, width + 2, 4),
        _brush..color = const Color(0xee181527),
      );
      c.drawRect(
        Rect.fromLTWH(left, p.dy, width * fraction.clamp(0, 1), 2),
        _brush..color = Color(tone),
      );
    });
  }

  void _warning(Canvas c, Shot s) {
    final p = _project(s.tx, s.ty);
    const radius = 2 * 32 * math.sqrt2;
    final f = (1 - s.life / s.total).clamp(0.0, 1.0);
    final oval = Rect.fromCenter(center: p, width: radius * 2, height: radius);
    c.drawOval(oval, _brush..color = const Color(0x5cff223d));
    c.drawOval(
      oval,
      _line
        ..strokeWidth = 2
        ..color = const Color(0xffff4940),
    );
    c.drawArc(
      oval.deflate(3),
      -math.pi * .5,
      f * math.pi * 2,
      false,
      _line..color = const Color(0xffffd77e),
    );
    _ring(c, p, radius * (1 - f), 0xfffe9067);
    c.drawRect(
      Rect.fromLTWH(p.dx - 2, p.dy - 12, 4, 13),
      _brush..color = const Color(0xffffebbc),
    );
    c.drawRect(Rect.fromLTWH(p.dx - 2, p.dy + 3, 4, 4), _brush);
  }

  void _effect(Canvas c, Shot s, Rect view) {
    final source = s.source;
    final boss = source != null && source.boss
        ? _Boss.byType[source.type]
        : null;
    if (boss != null && s.type == 'fire') {
      _bossImpact(c, s, boss, view);
      return;
    }
    final kind = source == null ? null : _Invader.byType[source.type];
    final from = _project(s.x, s.y);
    if (kind == _Invader.bomber && source != null) {
      if (view.inflate(65).contains(from)) {
        _detonation(
          c,
          from,
          source.dirX < source.dirY,
          (1 - s.life / s.total).clamp(0.0, 1.0),
        );
      }
      return;
    }
    final muzzle =
        !s.byHero &&
            source == null &&
            s.x == s.x.truncate() &&
            s.y == s.y.truncate()
        ? _muzzles[(s.x.toInt(), s.y.toInt())]
        : boss?.muzzle(s) ?? kind?.muzzle(s);
    final start = from + (muzzle ?? const Offset(0, -19));
    final end = kind == _Invader.summoner && s.type == 'void'
        ? start
        : _project(s.tx, s.ty).translate(0, -17);
    final bounds = Rect.fromPoints(start, end).inflate(58);
    if (!view.overlaps(bounds)) return;
    final color = switch (s.type) {
      'heal' => 0xff66ffc9,
      'fire' => 0xffff7536,
      'void' => 0xffc768ff,
      'poison' => 0xff94ef63,
      'ice' => 0xff56e9ff,
      'divine' => 0xffffd648,
      'arrow' => 0xfff4ded3,
      _ => 0xfffff3b8,
    };
    final f = (1 - s.life / s.total).clamp(0.0, 1.0);
    if (s is HeroStrike && s.melee) {
      _impact(c, s, end, f);
      return;
    }
    final contact = s is HeroStrike ? s.contactFraction : .625;
    final progress = (f / contact).clamp(0.0, 1.0);
    final delta = end - start;
    final melee = s.type == 'hit';
    if (melee) {
      final arc = Rect.fromCenter(
        center: end,
        width: 30 + f * 14,
        height: 22 + f * 12,
      );
      c.drawArc(
        arc,
        -2.7 + f * 3,
        1.95,
        false,
        _line
          ..strokeWidth = 4 * (1 - f)
          ..color = const Color(0xffffeb9a),
      );
    } else if (progress < 1 && delta.distanceSquared > 1) {
      if (s is HeroStrike) {
        _heroProjectile(c, s, start, end, progress, color);
        return;
      }
      final magical = s.type != 'arrow';
      final arc = s.type == 'fire'
          ? 33.0
          : s.type == 'arrow'
          ? 12.0
          : 0.0;
      Offset at(double t) =>
          (start + delta * t).translate(0, -4 * arc * t * (1 - t));
      final head = at(progress), tail = at(math.max(0, progress - .27));
      c.drawLine(
        tail,
        head,
        _line
          ..strokeWidth = magical ? 3 : 1.5
          ..color = Color(color),
      );
      if (magical && _particles) _glow(c, head, 14, color & 0x88ffffff);
      c.drawCircle(
        head,
        magical ? 3 : 1.5,
        _brush..color = const Color(0xfffffddf),
      );
    }
    if (progress >= 1 || delta.distanceSquared <= 1 || melee) {
      if (s is HeroStrike && !s.landed) return;
      final a = melee || delta.distanceSquared <= 1
          ? f
          : ((f - contact) / (1 - contact)).clamp(0.0, 1.0);
      final radius = 3 + a * (melee ? 10 : 17);
      final ink = Color((color & 0xffffff) | (((1 - a) * 255).round() << 24));
      if (s.type == 'heal') {
        final target = end.translate(-1, -12 * a);
        c.drawRect(
          Rect.fromLTWH(target.dx, target.dy - 5, 3, 13),
          _brush..color = ink,
        );
        c.drawRect(Rect.fromLTWH(target.dx - 5, target.dy, 13, 3), _brush);
      } else if (s.type == 'fire' ||
          s.type == 'void' ||
          s.type == 'ice' ||
          s.type == 'divine') {
        c.drawCircle(
          end,
          radius,
          _line
            ..color = ink
            ..strokeWidth = 2.5,
        );
      }
      if (_particles) {
        for (var i = 0; i < 8; i++) {
          final ang = math.pi * i * .25;
          final dir = Offset(math.cos(ang), math.sin(ang));
          c.drawLine(
            end + dir * (radius * .55),
            end + dir * radius,
            _line
              ..color = ink
              ..strokeWidth = 1.45,
          );
        }
      }
    }
  }
}
