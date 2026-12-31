part of 'scene.dart';

// The day clock freezes in interiors. No AI is scheduled for a distant
// settlement and camera movement never touches a unit or campaign RNG.
extension _RegionalArt on AltarScene {
  void _roadPilgrim(Canvas c, int x, int y) {
    if (sim.threatened) return;
    final road = <Cell>[(x, y)];
    final phase =
        (sim.dayLength - sim.phaseLeft + _hash(x, y, sim.seed) % 11) % 16;
    // A few visible stones are enough for a walk to and from the gate.
    // Walk strictly on the local road. A blocked route stops at the gate.
    for (int step = 0; step < 5; step++) {
      final (a, b) = road.last;
      final next = [(a + 1, b), (a, b + 1), (a - 1, b), (a, b - 1)]
          .where(
            (n) =>
                !road.contains(n) &&
                sim.revealed(n.$1, n.$2) &&
                !_occupied.contains(n) &&
                sim.terrain(n.$1, n.$2) == 'road' &&
                sim.feature(n.$1, n.$2).isEmpty,
          )
          .firstOrNull;
      if (next == null) break;
      road.add(next);
    }
    final back = phase > 8;
    final progress = reduceMotion
        ? 0.0
        : math.min(8.0 - (phase - 8).abs(), (road.length - 1).toDouble());
    final i = progress.floor();
    final here = road[i], next = road[math.min(i + 1, road.length - 1)];
    final from = _project(here.$1, here.$2), to = _project(next.$1, next.$2);
    final walk = i < road.length - 1 && !reduceMotion;
    final at = Offset.lerp(from, to, progress - i)!.translate(7, 9);
    final frame = reduceMotion ? 0 : (phase * (walk ? 8 : 2)).floor() % 8;
    _layers.add((
      depth: at.dy,
      paint: () {
        _shadow(c, at, 18);
        _atlas.stamp(
          c,
          ('pilgrim', frame, walk),
          at,
          (b) => _hero(
            b,
            _look(_attire(Settler.myron), 0, false, weapon: 'Bastón'),
            frame,
            0,
            false,
            idle: !walk,
            particles: false,
          ),
          mirror: walk && ((to.dx < from.dx) != back),
          scale: .65,
          alpha: at.distance < 20 ? .45 : 1,
        );
        // Tapping the traveller and the village leads to the same dialogue.
        _hit(at, x, y, 26, 34);
      },
    ));
  }

  bool _hunt(Canvas c, Offset p, int x, int y, int seed) {
    if (math.max(x.abs(), y.abs()) <= 14 ||
        _wilds.sky.wet ||
        _landscapes == null)
      return false;
    final time = (sim.dayLength - sim.phaseLeft + seed % 23) % 23;
    if (time < 1 || time > 6 || p.distanceSquared < 100 * 100) return false;
    final d = seed.isEven ? 1 : -1;
    for (int i = 1; i <= 2; i++) {
      final tx = x + i * d;
      if (!sim.revealed(tx, y) ||
          _occupied.contains((tx, y)) ||
          !const {'grass', 'forest'}.contains(sim.terrain(tx, y)) ||
          sim.feature(tx, y).isNotEmpty)
        return false;
    }
    final f = (time - 1) / 5;
    final flight = Offset.lerp(p, _project(x + d * 2, y), f)!;
    final startle = ((f - .26) / .50).clamp(0.0, 1.0);
    final rabbit = Offset.lerp(p, _project(x + d * 2, y), startle)!;
    final wing = (time * 6).floor() % 8;
    final air = 9 + 65 * (2 * f - 1.05) * (2 * f - 1.05);
    final catchPrey = (seed >> 14).isEven;
    if (f < (catchPrey ? .55 : .76)) {
      final pose = startle == 0 ? 0 : 2 + (time * 12).floor() % 4;
      _layers.add((
        depth: rabbit.dy,
        paint: () {
          _shadow(c, rabbit, 12);
          _atlas.stamp(
            c,
            ('fauna', false, pose),
            rabbit.translate(0, -6 * math.sin(startle * math.pi * 4).abs()),
            (b) => _animal(b, false, pose),
            w: 32,
            h: 32,
            foot: 6,
            mirror: d < 0,
          );
        },
      ));
    }
    _layers.add((
      depth: flight.dy + 80,
      paint: () {
        _shadow(c, flight, 19);
        final bird = flight.translate(0, -air);
        c.save();
        c.translate(bird.dx, bird.dy);
        c.scale(.73);
        if (catchPrey && f >= .55) {
          _atlas.stamp(
            c,
            ('fauna', false, 2),
            const Offset(0, 11),
            (b) => _animal(b, false, 2),
            w: 32,
            h: 32,
            foot: 6,
            mirror: d < 0,
          );
        }
        _stampAnimal(
          c,
          _Familiar.eagle,
          0,
          wing > 4 ? 8 - wing : wing,
          Offset.zero,
          d < 0,
        );
        c.restore();
      },
    ));
    return true;
  }

  void _localFire(Canvas c, Offset p, double opacity, bool raid) {
    if (opacity < .8) return;
    final point = p.translate(0, raid ? -26 : -35);
    _glow(c, point, 34, 0xdfff6426);
    final frame = _particles ? (_t * 9).floor() % 6 : 0;
    _atlas.stamp(
      c,
      ('wildfire', frame),
      point,
      (b) {
        for (int i = -3; i <= 3; i++) {
          final x = i * 5;
          final h = 7 + (3 - i.abs()) * 3 + ((i + 4) * 7 + frame * 3) % 9;
          final bend = (i + frame) % 5 - 2;
          b.polygon([
            x - 5,
            5,
            x - 3,
            -h ~/ 3,
            x + bend,
            -h,
            x + 5,
            -h ~/ 4,
            x + 5,
            5,
          ], 0xe24c1d);
          b.polygon([x - 4, 5, x - 1, -h ~/ 2, x + 4, 4], 0xff9921);
          b.box(x - 2, 0, 3, 5, 0xffef9b);
        }
      },
      w: 50,
      h: 50,
      foot: 10,
      scale: raid ? .62 : .89,
    );
    if (_particles) _embers(c, point, 0xffc663, 6);
  }
}
