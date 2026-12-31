part of 'scene.dart';

// Transient, screen-only state. Nothing here enters a save file or advances
// the simulation RNG. World-space footprints survive normal camera panning.
class _Wilds {
  final works = _ConstructionArt();
  final wash = Paint();
  Weather sky = Weather.clear;
  double wind = 0, sun = 0, daylight = 0, dawn = 0, dusk = 0;
  int mote = 0xfbf9af;
  Offset? last;
  bool left = true;
  final prints = <({Offset at, double born, double yaw, bool hoof})>[];
  final startled = <(int, int), ({double born, double dir})>{};

  void prepare(Simulation sim, double t) {
    works.begin(sim, t);
    sky = sim.weather;
    daylight = sim.extra['particles'] == false
        ? (sim.dayProgress * 60).floor() / 60
        : sim.dayProgress;
    dawn = (1 - daylight / .21).clamp(0, 1);
    dusk = ((daylight - .74) / .26).clamp(0, 1);
    sun = sim.night || sim.inDungeon ? .06 : (.5 - daylight) * .54;
    mote = sim.inDungeon
        ? 0xff984d
        : !sim.night
        ? 0xffeea5
        : switch (sim.nightEvent) {
            'Luna de sangre' || 'Frenesí' => 0xff784f,
            'Eclipse' || 'Fractura' => 0xe49bff,
            _ => 0xade7ff,
          };
    wind = switch (sky) {
      Weather.breeze => .024,
      Weather.rain => .029,
      Weather.storm => .048,
      _ => .011,
    };
    if (sim.inDungeon || sim.extra['particles'] == false || sim.respawn > 0) {
      prints.clear();
      startled.clear();
      last = null;
      return;
    }
    startled.removeWhere((_, flight) => t - flight.born > 12);
    prints.removeWhere((print) => t - print.born > 2.4);
    final now = Offset(sim.x, sim.y);
    final delta = now - (last ??= now);
    if (delta.distanceSquared > 4) {
      last = now;
      prints.clear();
      return;
    }
    if (delta.distanceSquared < .14) return;
    last = now;
    final land = sim.terrain(sim.x.round(), sim.y.round());
    if (!sky.wet && land != 'grass' && land != 'forest' && land != 'ash')
      return;
    final side = (left ? .075 : -.075) / delta.distance;
    final yaw = math.atan2((delta.dx + delta.dy) * .5, delta.dx - delta.dy);
    left = !left;
    if (prints.length >= 14) prints.removeAt(0);
    prints.add((
      at: now - delta + Offset(delta.dy, -delta.dx) * side,
      born: t,
      yaw: yaw,
      hoof: sim.mounted,
    ));
  }
}

extension _WeatherArt on AltarScene {
  void _traces(Canvas c) {
    _rubble(c);
    if (!_particles || preview != null) return;
    for (final print in _wilds.prints) {
      final p = _project(print.at.dx, print.at.dy);
      final fade = 1 - (_t - print.born) / 2.4;
      final tone = Color(
        ((fade * (_wilds.sky.wet ? 165 : 106)).round() << 24) | 0x221b24,
      );
      c.save();
      c.translate(p.dx, p.dy);
      c.rotate(print.yaw);
      if (print.hoof) {
        c.drawArc(
          const Rect.fromLTWH(-3, -2, 6, 4),
          -2.5,
          5,
          false,
          _line
            ..color = tone
            ..strokeWidth = 1.5,
        );
      } else {
        c.drawRect(const Rect.fromLTWH(-3, -1, 1.5, 2), _brush..color = tone);
        c.drawRect(const Rect.fromLTWH(-.5, -1.5, 3, 3), _brush);
      }
      c.restore();
    }
  }

  void _liveTile(Canvas c, Offset p, int x, int y, String land, int seed) {
    final sky = _wilds.sky;
    final phase = seed % 37 * .31;
    if (land == 'water') {
      if (seed % 7 == 2) _shoal(c, p, phase);
      // Broken strips of reflected sunlight, with an occasional leaping fish.
      final wave = _t * 2 + x * .5 + y * .37;
      for (var i = 0; i < 3; i++) {
        final offset = math.sin(wave + i * 1.54);
        final line = p.translate(offset * 6, i * 3 - 3.0);
        c.drawRect(
          Rect.fromLTWH(line.dx - 6, line.dy, 10 + i * 3, 1.2),
          _brush
            ..color = Color(
              ((36 + offset * 28).round() << 24) |
                  (sim.night ? 0x85bbde : 0xffefb8),
            ),
        );
      }
      final jump = (_t + phase) % 9;
      if (seed % 5 == 0 && jump < 1.5) {
        if (jump < .5) {
          final fish = p.translate(
            36 * jump - 8,
            -11 * math.sin(jump * math.pi * 2),
          );
          c.drawRect(
            Rect.fromLTWH(fish.dx, fish.dy, 5, 2),
            _brush..color = const Color(0xffc5eaec),
          );
          c.drawRect(
            Rect.fromLTWH(fish.dx - 2, fish.dy - 1, 2, 4),
            _brush..color = const Color(0xff4eb2b2),
          );
        }
        final f = jump / 1.5;
        _ring(
          c,
          p.translate(7, 0),
          f * 12,
          ((150 * (1 - f)).round() << 24) | 0xe2fefc,
        );
      }
    }
    if (sky.wet && seed % 4 == 0) {
      final ripple = (_t * 1.6 + phase) % 1;
      if (ripple < .65) {
        _ring(
          c,
          p.translate(phase - 4, 0),
          1 + ripple * 6,
          (((.65 - ripple) * 120).round() << 24) | 0xbde6fe,
        );
      }
    }
    if (land != 'forest' && land != 'grass') {
      if (seed % 9 == 0 &&
          (land == 'ash' || land == 'hades' || land == 'void')) {
        final light = switch (land) {
          'ash' => 0x86ff621b,
          'void' => 0x86c763ff,
          _ => 0x864df5ce,
        };
        _glow(c, p, 11 + 5 * math.sin(_t * 2 + phase), light);
        _embers(c, p, light, 2);
      }
      return;
    }
    if (!sky.wet && !sim.night && seed % 43 == 3) {
      _butterflies(c, p, phase, seed.isEven);
    }
    if (!sky.wet && (sim.night || sim.dayProgress > .78) && seed % 13 == 3) {
      final glow = math.sin(_t * 2.3 + phase);
      final light = p.translate(math.sin(_t + phase) * 13, -11 + glow * 6);
      _glow(c, light, 9 + glow * 3, 0x94bfe641);
      c.drawRect(
        Rect.fromLTWH(light.dx, light.dy, 2, 2),
        _brush..color = const Color(0xffefff9d),
      );
    }
    if (sim.night || sky == Weather.storm || seed % 37 != 1) return;
    final bird = (seed >> 8).isEven;
    if (!bird && (seed >> 11) % 3 == 0 && _hunt(c, p, x, y, seed)) return;
    final danger =
        p.distanceSquared < 78 * 78 ||
        sim.shots.any(
          (s) => (p - _project(s.tx, s.ty)).distanceSquared < 80 * 80,
        );
    final key = (x, y);
    if (danger && !_wilds.startled.containsKey(key)) {
      _wilds.startled[key] = (born: _t, dir: p.dx < 0 ? -1.0 : 1.0);
    }
    final flight = _wilds.startled[key];
    final age = flight == null ? 0.0 : _t - flight.born;
    if (age > 1.35) return;
    final dir = flight?.dir ?? (seed.isEven ? 1.0 : -1.0);
    final gait = ((_t + phase) * (flight == null ? 2 : 11)).floor() % 4;
    final pose = flight == null ? (gait == 0 ? 0 : 1) : gait + 2;
    final height = bird ? age * 73 : 9 * math.sin(age * 11).abs();
    final foot = p.translate(dir * age * (bird ? 110 : 70), -age * 15);
    final fade = (1.35 - age).clamp(0.0, .35) / .35;
    _layers.add((
      depth: foot.dy + (bird && age > .2 ? 90 : 0),
      paint: () {
        if (fade > .6 && height < 30) _shadow(c, foot, 13);
        _atlas.stamp(
          c,
          ('fauna', bird, pose),
          foot.translate(0, -height),
          (b) => _animal(b, bird, pose),
          w: 32,
          h: 32,
          foot: 6,
          alpha: fade,
          mirror: dir < 0,
        );
      },
    ));
  }

  void _sky(Canvas c, Rect view) {
    final sky = _wilds.sky;
    _highLight(c, view);
    if (preview != null) return;
    if (sky.wet) {
      final storm = sky == Weather.storm;
      c.drawRect(view, _brush..color = Color(storm ? 0x49102e50 : 0x301c4169));
      if (!_particles) return;
      final count = (view.width * view.height / (storm ? 1100 : 2450))
          .round()
          .clamp(65, 380);
      for (int i = 0; i < count; i++) {
        final seed = _hash(i, 2, sim.seed);
        final speed = _t * (270 + seed % 180);
        final length = storm ? 13.0 : 8.0;
        final at = Offset(
          view.left + (seed % 2900 - speed * (storm ? .42 : .19)) % view.width,
          view.top + ((seed >> 9) % 1300 + speed) % view.height,
        );
        c.drawLine(
          at,
          at.translate(storm ? -5.5 : -1.5, length),
          _line
            ..strokeWidth = seed % 3 == 0 ? 1.3 : .8
            ..color = Color(seed.isEven ? 0x71badaec : 0x40c3eaff),
        );
      }
      // A slow roll of distant lightning. No full-screen flashes.
      final pulse = (_t + sim.seed % 5) % 11;
      if (storm && pulse < 1.2) {
        _glow(
          c,
          view.topLeft.translate(view.width * .35, 0),
          view.height * (1.1 * math.sin(pulse / 1.2 * math.pi) + .01),
          0x8098b8fb,
        );
      }
      return;
    }
    if (!_particles) return;
    if (sky == Weather.fog) {
      for (int i = 0; i < 9; i++) {
        final x = (i * 328 + _t * 17) % (view.width + 560) + view.left - 280;
        final y = view.top + (i * 117 % view.height);
        c.save();
        c.translate(x, y);
        c.scale(3.6, 1);
        _glow(c, Offset.zero, 84, 0x5588b5c8);
        c.restore();
      }
    } else if (sky == Weather.breeze || sky == Weather.eclipse) {
      final ash = sky == Weather.eclipse;
      for (int i = 0; i < 16; i++) {
        final seed = _hash(i, 37, sim.seed);
        final x =
            view.left +
            ((seed >> 3) % 2000 + _t * (25 + seed % 22)) % view.width;
        final y =
            view.top +
            (seed % 900 + _t * (ash ? -18 : 16) + math.sin(_t * 2 + i) * 12) %
                view.height;
        final flip = math.sin(_t * 4 + i);
        c.drawRect(
          Rect.fromLTWH(x, y, 2 + flip.abs() * 2, 1.7),
          _brush
            ..color = Color(
              ash
                  ? 0xcbe68df7
                  : sim.season == Season.winter
                  ? 0xc8e3fbff
                  : sim.season == Season.autumn
                  ? 0xd6df6c24
                  : seed.isEven
                  ? 0xc4ffdb66
                  : 0xb5cbde73,
            ),
        );
        c.drawRect(
          Rect.fromLTWH(x + (flip < 0 ? -1 : 3), y - 1, 2, 1.5),
          _brush..color = Color(ash ? 0xccffe0ff : 0xaffff6bf),
        );
      }
    }
  }
}

void _animal(_Brush b, bool bird, int pose) {
  const shade = 0x38344a;
  if (bird) {
    b.polygon([-9, -7, -1, -5, 6, -7, 4, -1, -3, -1], shade);
    b.oval(0, -5, 6, 4, 0xa1b5cd);
    b.oval(2, -4, 4, 3, 0xffebcb);
    final y = pose == 0 ? -5 : -9;
    b.oval(5, y, 3, 3, 0xd5ecfe);
    b.dot(6, y - 1, shade);
    b.box(8, y, 2, 1, 0xf7ac45);
    if (pose <= 1) {
      b.stroke(-2, -2, -2, 0, 0xe1983f);
      b.stroke(1, -2, 1, 0, 0xe1983f);
      b.oval(-2, -6, 5, 2, 0x546687);
      b.box(-5, -7, 5, 1, 0xeae8cd);
    } else {
      final tip = const [-19, -12, 1, -7][pose - 2];
      b.polygon([2, -6, -3, tip, -11, tip - 2, -6, -4], shade);
      b.polygon([2, -6, -3, tip + 1, -9, tip, -5, -6], 0xbed6ef);
      b.stroke(-2, -6, -5, tip + 1, 0xf8ffff);
    }
  } else {
    final y = pose == 0 ? -5 : -8;
    b.oval(-1, -5, 8, 5, 0x654338);
    b.oval(-2, -6, 6, 4, 0xca8151);
    b.box(-6, -9, 6, 2, 0xe9ac70);
    b.oval(-8, -5, 2, 2, 0xfff1d4);
    b.oval(5, y, 4, 4, 0xe0a36d);
    b.oval(6, y + 2, 3, 2, 0xffdfbf);
    b.dot(7, y - 1, 0x2b2338);
    b.dot(9, y + 1, shade);
    for (final i in [0, 3]) {
      final dx = pose < 2 ? i - 3 : -7;
      b.stroke(3 + i, y - 2, dx + i + 2, y - 8, 0x915045, 3);
      b.stroke(4 + i, y - 2, dx + i + 3, y - 7, 0xffbd99);
    }
    final stride = pose == 2 || pose == 4;
    b.box(stride ? -10 : -6, -2, 5, 2, 0xf4c994);
    b.box(stride ? 4 : 2, -2, 4, 2, 0xffdbae);
  }
}

// The sky is painted twice. Shadows and reflected light fall on the ground,
// below the combat telegraphs. Only a soft rim of colour reaches the actors.
extension _SunAndMoon on AltarScene {
  void _band(
    Canvas c,
    Rect view,
    int tone,
    double strength, {
    bool right = false,
  }) {
    if (strength <= 0) return;
    // Negative keys separate the fixed directional palette from radial
    // lights. Strength is a paint multiplier, never an unbounded cache key.
    final wash = _wilds.wash
      ..shader = _lightPalette.putIfAbsent(
        -tone,
        () => ui.Gradient.linear(Offset.zero, const Offset(.7, .85), [
          Color(tone),
          Color(tone & 0xffffff),
        ]),
      )
      ..color = Color((strength.clamp(0, 1) * 255).round() << 24 | 0xffffff);
    c.save();
    c.translate(right ? view.right : view.left, view.top);
    c.scale(right ? -view.width : view.width, view.height);
    c.drawRect(const Rect.fromLTWH(0, 0, 1, 1), wash);
    c.restore();
    wash.shader = null;
  }

  void _horizonLight(Canvas c, Rect view) {
    if (sim.night) {
      final shade = switch (sim.nightEvent) {
        'Luna de sangre' => 0xb1400d28,
        'Frenesí' => 0xa834132b,
        'Eclipse' => 0xbb1e0c45,
        'Fractura' => 0xad271452,
        'Marea ósea' => 0xab052d37,
        'Niebla' => 0x9b15334c,
        _ => 0xa4071945,
      };
      c.drawRect(view, _brush..color = Color(shade));
      return;
    }
    final dawn = _wilds.dawn, dusk = _wilds.dusk;
    switch (sim.season) {
      case Season.spring:
        break;
      case Season.summer:
        _band(c, view, 0x40ffbc46, .62);
      case Season.autumn:
        _band(c, view, 0x44eb692a, .74, right: true);
      case Season.winter:
        _band(c, view, 0x608dccff, .78);
    }
    if (dawn > 0) {
      c.drawRect(
        view,
        _brush..color = Color((dawn * 45).round() << 24 | 0x493456),
      );
      _band(c, view, 0xaaff9144, dawn);
    } else if (dusk > 0) {
      c.drawRect(
        view,
        _brush..color = Color((dusk * 109).round() << 24 | 0x581c47),
      );
      _band(c, view, 0xc5ff6e26, dusk, right: true);
    }
    if (!_particles || !_shadows || preview != null) return;
    // Broad moving pools of shade, not tied to individual terrain tiles.
    final dense = _wilds.sky.wet;
    final wind = _t * (dense ? 28 : 10);
    final span = view.width + 620;
    for (var i = 0; i < 3; i++) {
      final m = view.left - 310 + (wind + i * span / 3 + sim.seed % 173) % span;
      final y = view.top + view.height * (.16 + .33 * i);
      c.save();
      c.translate(m, y);
      c.scale(2.7, 1);
      _glow(c, Offset.zero, 111, dense ? 0x68152b4d : 0x45131b4a);
      c.restore();
    }
  }

  void _highLight(Canvas c, Rect view) {
    final strength = preview == null ? 1.0 : .45;
    if (sim.night) {
      final glow = switch (sim.nightEvent) {
        'Luna de sangre' => 0xaff3241c,
        'Frenesí' => 0x88ff6725,
        'Eclipse' => 0xa09836fd,
        'Fractura' => 0x8f5554fd,
        'Marea ósea' => 0x785bffcd,
        'Niebla' => 0x826899b2,
        _ => 0x62356fae,
      };
      _band(c, view, glow, strength, right: true);
      if (sim.nightEvent == 'Eclipse') _band(c, view, 0x92372baf, strength);
      if (sim.nightEvent == 'Luna de sangre')
        _band(c, view, 0x67940023, strength);
      return;
    }
    final sun = (_wilds.sky.wet ? .25 : 1.0) * strength;
    _band(c, view, 0x78ffd678, _wilds.dawn * sun);
    _band(c, view, 0x449584db, _wilds.dawn * strength, right: true);
    _band(c, view, 0x78ffac3e, _wilds.dusk * sun, right: true);
    _band(c, view, 0x54522d98, _wilds.dusk * strength);
    if (_wilds.sky == Weather.fog) _band(c, view, 0x9dccdaec, strength);
  }

  void _sunRays(Canvas c, Rect view) {
    final warmth = _wilds.dawn + _wilds.dusk;
    final arc = math.cos(math.pi * _wilds.daylight);
    final tilt = view.height * .66 * arc;
    final drift = math.sin(_t * .24) * 16;
    final x = view.center.dx - view.width * .31 * arc + drift;
    final tone = _mix(0xfff5bd, 0xffc555, _wilds.dusk);
    for (final (offset, span, alpha) in const [
      (-.095, .015, .53),
      (-.052, .038, .84),
      (.016, .08, 1.0),
      (.14, .028, .7),
    ]) {
      final left = x + view.width * offset, w = view.width * span;
      final beam = Path()
        ..moveTo(left, view.top)
        ..lineTo(left + w, view.top)
        ..lineTo(left + tilt + w * 1.4, view.bottom)
        ..lineTo(left + tilt - w * .5, view.bottom)
        ..close();
      c.drawPath(
        beam,
        _brush..color = Color(((9 + warmth * 27) * alpha).round() << 24 | tone),
      );
    }
  }
}

extension _SmallWildlife on AltarScene {
  void _butterflies(Canvas c, Offset p, double phase, bool blue) {
    for (var i = 0; i < 2; i++) {
      final t = _t * 1.35 + phase + i * 2.4;
      final at = p.translate(
        math.sin(t) * 14,
        math.cos(t * .82) * 5 - 11 + math.sin(t * 3.3) * 3,
      );
      final pose = (math.sin(18 * t) + 1.0).round();
      _atlas.stamp(
        c,
        ('butterfly', blue, pose),
        at,
        (b) {
          final tip = pose + 2;
          final tint = blue ? 0x55cdfc : 0xff963f;
          b.box(0, -2, 1, 4, _ink);
          for (final dir in [-1, 1]) {
            b.polygon([
              0,
              0,
              dir * tip,
              -4,
              dir * (tip + 1),
              -2,
              dir * tip,
              1,
              dir,
              3,
            ], _ink);
            b.stroke(dir, 0, dir * (tip - 1), -2, tint, 1);
            b.stroke(dir, 1, dir * (tip - 1), 1, tint);
            b.dot(dir * tip, -2, _spark);
          }
        },
        w: 14,
        h: 12,
        foot: 5,
      );
    }
  }

  void _shoal(Canvas c, Offset p, double phase) {
    // Three fish cruise the sheltered centre, turning before the bank.
    for (var i = 0; i < 3; i++) {
      final t = _t * .86 + phase - i * .4;
      final fin = math.sin(t * 8).round();
      final fish = p.translate(
        math.sin(t) * 11 + i * 3 - 3,
        math.cos(t) * 2 + i * 2 - 2,
      );
      _atlas.stamp(
        c,
        ('minnow', fin),
        fish,
        (b) {
          b.oval(0, 0, 4, 2, 0x0b3b5b);
          b.box(-5, fin - 1, 2, 3, 0x115075);
          b.box(-6, fin - 2, 1, 5, 0x144362);
          b.box(-1, -2, 3, 1, 0x7de2db);
          b.dot(2, -1, 0xe2ffe3);
        },
        w: 16,
        h: 12,
        foot: 6,
        mirror: math.cos(t) < 0,
        alpha: sim.night ? .35 : .68,
      );
    }
  }
}
