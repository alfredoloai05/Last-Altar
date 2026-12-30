part of 'scene.dart';

// Transient, screen-only state. Nothing here enters a save file or advances
// the simulation RNG. World-space footprints survive normal camera panning.
class _Wilds {
  Weather sky = Weather.clear;
  double wind = 0, sun = 0, daylight = 0;
  Offset? last;
  bool left = true;
  final prints = <({Offset at, double born, double yaw, bool hoof})>[];
  final startled = <(int, int), ({double born, double dir})>{};

  void prepare(Simulation sim, double t) {
    sky = sim.weather;
    daylight = sim.extra['particles'] == false
        ? (sim.dayProgress * 60).floor() / 60
        : sim.dayProgress;
    sun = sim.night || sim.inDungeon ? .06 : (.5 - daylight) * .47;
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
    if (land != 'forest' && land != 'grass') return;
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
    if (!sim.night && _wilds.daylight < .14) {
      final tint = ((1 - _wilds.daylight / .14) * 24).round();
      c.drawRect(view, _brush..color = Color((tint << 24) | 0xffb565));
    }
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
