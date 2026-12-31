part of 'scene.dart';

/// The portraits and the small workers in the world share one appearance.
Map<String, dynamic> _attire(Settler who) => {
  'gender': who.index.isEven ? 1 : 0,
  'skin': (who.index * 3 + 1) % 5,
  'face': (who.index * 7) % 4,
  'hair': (who.index ~/ 2) % 4,
  'outfit': (who.index + 1) % 3,
  'weapon': switch (who) {
    Settler.thais || Settler.xenia => 'Arco',
    Settler.alexis || Settler.leandro || Settler.simon => 'Lanza',
    Settler.nera ||
    Settler.doros ||
    Settler.nico ||
    Settler.isandro ||
    Settler.doria => 'Martillo',
    Settler.clio || Settler.myron || Settler.aster => 'Bastón',
    _ => 'Puños',
  },
};

Widget settlerPortrait(Settler who, {double size = 40}) => SizedBox.square(
  dimension: size,
  child: CustomPaint(painter: HeroBadge(_attire(who), 0)),
);

/// Guards are residents, not units. Both charts use the real tile, ignoring
/// the small visual offset used to keep adjacent soldiers tappable.
Iterable<({double x, double y, bool atRisk})> guardMarkers(
  Simulation sim,
) sync* {
  if (!sim.night || sim.inDungeon || sim.extra['folk'] == null) return;
  final capacity = sim.beds;
  for (final post in sim.structures) {
    if (post.type != 'barracks' || sim.shift(post, capacity: capacity) == 0) {
      continue;
    }
    final who = sim.workerAt(post)!;
    final patrol = sim.guardPosition(who);
    final x = patrol?.x ?? post.x.toDouble();
    final y = patrol?.y ?? post.y.toDouble();
    if (sim.revealed(x.round(), y.round())) {
      yield (x: x, y: y, atRisk: sim.guardRisk(who));
    }
  }
}

const _braziers = <Cell>{(-2, 2), (2, -2)};

// Positions belong to the scene. A worker's output and bed never
// depend on the route, the camera or the number of frames rendered.
typedef _Journey = ({Structure post, Structure home, int lane, int layout});
typedef _Commute = ({_Journey trip, List<Cell> path});

extension VillageScene on AltarScene {
  /// Only visible people have targets. Reading from the last painted frame
  /// keeps hit areas aligned with the same walk cycle and zoom.
  Settler? residentAt(Offset local) {
    if (sim.inDungeon || preview != null || _residentHits.isEmpty) return null;
    final p = (local - _origin) / _scale;
    for (final hit in _residentHits.reversed) {
      if (hit.rect.contains(p) && sim.sheltered(hit.who)) return hit.who;
    }
    return null;
  }

  /// A gate is only one tile wide. Separate overlapping silhouettes and their
  /// touch targets without moving the soldiers or changing their attack range.
  Offset _formation(Offset anchor, List<Offset> deployed) {
    const lanes = [
      Offset.zero,
      Offset(-20, 4),
      Offset(20, 4),
      Offset(0, -17),
      Offset(-20, -13),
      Offset(20, -13),
      Offset(0, 18),
      Offset(-20, 21),
      Offset(20, 21),
    ];
    for (final lane in lanes) {
      final p = anchor + lane;
      if (deployed.every((other) => (other - p).distanceSquared >= 16 * 16)) {
        return p;
      }
    }
    return anchor;
  }

  /// Start on a free tile at the workplace and find a doorstep at home.
  /// Enclosed, distant or unreachable posts never send people through walls.
  List<Cell> _street(_Journey trip, Set<Cell> gates) {
    bool clear(Cell p) {
      if (!sim.revealed(p.$1, p.$2)) return false;
      if (_occupied.contains(p)) return gates.contains(p);
      if (_braziers.contains(p)) return false;
      final land = sim.terrain(p.$1, p.$2);
      if (land == 'water' || land == 'rock') return false;
      final prop = sim.feature(p.$1, p.$2);
      return prop.isEmpty || prop == 'bridge';
    }

    final x = trip.post.x, y = trip.post.y;
    final doors = [
      (x, y + 1),
      (x + 1, y),
      (x - 1, y),
      (x, y - 1),
    ].where((p) => !gates.contains(p) && clear(p)).toList();
    if (doors.length <= trip.lane) return const [];
    final start = doors[trip.lane];
    final home = trip.home;
    int distance(Cell p) => (p.$1 - home.x).abs() + (p.$2 - home.y).abs();
    if (home == trip.post || distance(start) <= 1 || distance(start) > 10) {
      return [start];
    }
    final walk = nearestPath(
      start,
      clear,
      (p) => distance(p) == 1 && !gates.contains(p),
      budget: 144,
    );
    return [start, if (walk.length <= 10) ...walk];
  }

  /// Stagger the trips, with a longer pause at work and a short one at
  /// home. The campaign's daylight clock also freezes in menus and crypts.
  ({Offset pos, bool walking, bool mirror, Cell? gate})? _dayShift(
    Settler who,
    _Journey trip,
    Set<Cell> gates,
    double clock,
  ) {
    var commute = _commutes[who];
    if (commute == null || commute.trip != trip) {
      commute = (trip: trip, path: _street(trip, gates));
      _commutes[who] = commute;
    }
    final path = commute.path;
    if (path.isEmpty) return null;
    final steps = path.length - 1;
    final period = 16 + 2 * steps;
    final phase = reduceMotion ? 0.0 : (clock + who.index * 7) % period;
    final back = phase >= 16 + steps;
    final t = back ? period - phase : (phase - 12).clamp(0.0, steps.toDouble());
    final i = back ? t.ceil() - 1 : t.floor();
    final here = path[i], next = path[math.min(i + 1, steps)];
    final from = _project(here.$1, here.$2), to = _project(next.$1, next.$2);
    final walking = steps > 0 && (back || phase >= 12 && i < steps);
    final mirror = walking ? (to.dx < from.dx) != back : trip.lane == 1;
    final pos = Offset.lerp(from, to, t - i)!;
    final gate = gates.contains(here)
        ? here
        : walking && gates.contains(next)
        ? next
        : null;
    return (pos: pos, walking: walking, mirror: mirror, gate: gate);
  }

  /// One sprite per resident. At night, mobile defenders use the simulation's
  /// coordinates. Civilians and off-duty guards remain indoors.
  void _settlers(Canvas c, Rect view) {
    if (sim.extra['folk'] == null || preview != null) return;
    if (!sim.night && sim.threatened) return;
    final homes = <Structure>[];
    final posts = <String, Structure>{};
    final gates = <Cell>{};
    for (final s in sim.structures) {
      if (s.hp <= 0) continue;
      if (s.type == 'house') {
        for (var i = 0; i <= s.level; i++) {
          homes.add(s);
        }
      }
      if (s.type == 'gate') gates.add((s.x, s.y));
      if (s.worker != null) posts[s.worker!] = s;
    }
    if (homes.isEmpty) return;
    final offsets = <Structure, int>{};
    // Keep the hero and the flame readable during a rally. In this projection
    // a guard one tile behind the altar would stand right inside the fire.
    final deployed = <Offset>[
      if (sim.respawn <= 0) Offset.zero,
      _project(0, 0).translate(0, -32),
    ];
    final near = view.inflate(60);
    final catchment = near.inflate(360);
    // One cache entry per resident, discarded when the street grid changes.
    final layout = sim.night
        ? 0
        : Object.hash(sim.day, Object.hashAll(sim.structures));
    final clock = sim.dayLength - sim.phaseLeft;
    final limit = (_width * _height / 55000).round().clamp(3, 7);
    final roster = sim.residents;
    // A crowded town alternates the visible group each morning. A night
    // watch always uses the full roster in its usual formation order.
    final first = sim.night || roster.length <= limit ? 0 : sim.day - 1;
    var shown = 0;
    for (var i = 0; i < roster.length; i++) {
      if (!sim.night && shown >= limit) break;
      final who = roster[(first + i) % roster.length];
      final bed = sim.assignedBed(who);
      if (bed == null || bed <= 0 || bed > homes.length) continue;
      final station = posts[who.name];
      final home = homes[bed - 1];
      final working =
          station != null && sim.shift(station, capacity: homes.length) != 0;
      final ready = working && station.type == 'barracks';
      if (sim.night && !ready) continue;
      final wounded = sim.guardWounded(who);
      final resting = wounded && !ready;
      final role = ready ? sim.guardRole(who) : null;
      final patrol = ready && sim.night ? sim.guardPosition(who) : null;
      final Offset pos;
      final bool walking;
      final bool mirror;
      if (patrol != null) {
        final anchor = _project(patrol.x, patrol.y);
        if (!near.contains(anchor)) continue;
        final tile = (patrol.x.round(), patrol.y.round());
        if (_walls.contains(tile)) _guardPassages.add(tile);
        pos = _formation(anchor, deployed);
        deployed.add(pos);
        if (pos != anchor && patrol.x == tile.$1 && patrol.y == tile.$2) {
          _muzzles[tile] = (pos - anchor).translate(0, -16);
        }
        walking = patrol.moving;
        mirror = patrol.mirror;
      } else if (!sim.night) {
        final place = working ? station : home;
        final anchor = _project(place.x, place.y);
        if (!catchment.contains(anchor)) continue;
        final lane = offsets.update(place, (v) => v + 1, ifAbsent: () => 0);
        if (lane > 1) continue;
        final shift = _dayShift(
          who,
          (post: place, home: ready ? place : home, lane: lane, layout: layout),
          gates,
          clock,
        );
        if (shift == null || !near.contains(shift.pos)) continue;
        pos = shift.pos;
        if (deployed.any((p) => (p - pos).distanceSquared < 26 * 26)) continue;
        if (shift.gate case final gate?) _guardPassages.add(gate);
        deployed.add(pos);
        shown++;
        walking = shift.walking;
        mirror = shift.mirror;
      } else {
        final anchor = _project(station!.x, station.y);
        if (!near.contains(anchor)) continue;
        pos = anchor.translate(-36, 13);
        walking = mirror = false;
        _muzzles[(station.x, station.y)] = (pos - anchor).translate(0, -16);
      }

      final weapon = switch (role) {
        GuardRole.archer => 'Arco',
        GuardRole.infantry => 'Lanza',
        GuardRole.guardian => 'Espada y escudo',
        null => resting ? 'Puños' : null,
      };
      final animation = sim.night
          ? _t
          : reduceMotion
          ? 0.0
          : clock;
      final frame = ((animation * (walking ? 9 : 3)).floor() + who.index) % 8;
      final attack = ready && sim.night ? sim.guardStrike(who) : null;
      final strike = attack == null
          ? 0
          : 1 + (attack.progress * 4).floor().clamp(0, 3);
      _layers.add((
        depth: pos.dy + (patrol != null ? .02 : 0),
        paint: () {
          _residentHits.add((
            rect: Rect.fromCenter(
              center: pos.translate(0, -13),
              width: 30,
              height: 36,
            ),
            who: who,
          ));
          _shadow(c, pos, ready ? 21 : 16);
          _atlas.stamp(
            c,
            ('villager', who, frame, walking, weapon, strike),
            pos,
            (b) => _hero(
              b,
              _look(_attire(who), 0, false, weapon: weapon),
              frame,
              strike,
              false,
              idle: !walking,
              particles: false,
            ),
            mirror: attack?.mirror ?? mirror,
            scale: ready ? .77 : .61,
            alpha: pos.distance < 17 ? .45 : 1,
          );
          if (ready) {
            final hp = sim.guardHealth(who), max = sim.guardMaxHealth(who);
            if (max > 0 && (wounded || hp < max)) {
              _health(
                c,
                pos.translate(0, -40),
                hp / max,
                24,
                wounded ? 0xffffa555 : 0xff67e2dc,
              );
            }
          }
          if (wounded) {
            final p = pos.translate(ready ? 18 : 0, ready ? -39 : -33);
            _labels.add(() {
              final b = _Brush(c);
              final x = p.dx.round(), y = p.dy.round();
              b.box(x - 5, y - 2, 11, 5, _ink);
              b.box(x - 2, y - 5, 5, 11, _ink);
              b.box(x - 4, y - 1, 9, 3, 0xffffbd67);
              b.box(x - 1, y - 4, 3, 9, 0xffffda8e);
            });
          }
        },
      ));
    }
  }
}

/// Distinct, baked-in trade signs and silhouettes. Both construction portraits
/// and the map use the same detailing, with no extra texture downloads.
void _civicDetails(_Brush b, _Facade art, _Lighting light) {
  final night = light == _Lighting.night;
  final brass = night ? 0xc99041 : 0xffd36b;
  switch (art) {
    case _Facade.house:
      _Livery.poseidon.pennant(b, 0, -21);
      for (final col in [-15, 17]) {
        b.box(col, -10, 3, 4, _ink);
        b.box(col + 1, -9, 1, 3, night ? _spark : _bronze);
      }
    case _Facade.farm:
      for (final (x, y) in const [(-14, -8), (0, 0), (13, -7)]) {
        for (int k = -2; k <= 2; k++) {
          final h = 8 + _hash(k, x) % 5;
          b.stroke(x, y, x + k * 2, y - h, _bronze, 2);
          b.stroke(x, y, x + k * 2, y - h, brass);
          b.box(x + k * 2 - 1, y - h - 3, 3, 5, 0xbb6923);
          b.box(x + k * 2 - 1, y - h - 3, 2, 4, brass);
          b.dot(x + k * 2 - 1, y - h - 3, _spark);
        }
        b.box(x - 3, y - 4, 8, 2, 0x6c391e);
      }
    case _Facade.clinic:
      b.oval(0, -19, 10, 11, _ink);
      b.oval(0, -19, 9, 10, brass);
      b.oval(0, -19, 8, 9, 0x1c5954);
      b.stroke(0, -13, 0, -23, 0xd4ffe6, 2);
      for (final side in [-1, 1]) {
        b.stroke(0, -16, side * 4, -20, 0x76f0b3, 2);
        b.stroke(side * 4, -20, side * 5, -23, 0xbcffd6, 2);
      }
      b.gem(1, -24, 2, _spark);
    case _Facade.forge:
      b.box(10, -39, 9, 21, _ink);
      for (int row = 0; row < 5; row++) {
        b.box(11, -38 + row * 4, 7, 3, 0x665466);
        b.box(11, -38 + row * 4, 3, 3, 0x947e75);
      }
      b.box(8, -41, 13, 4, _ink);
      b.box(9, -40, 11, 2, _bronze);
      b.box(10, -40, 8, 1, brass);
      b.oval(-10, -11, 10, 10, _ink);
      b.oval(-10, -11, 9, 9, 0x70332e);
      b.oval(-10, -9, 7, 7, 0x291421);
      for (int i = -2; i <= 2; i++) {
        final top = -9 - _hash(i, 44) % 6;
        b.box(-11 + i * 2, top, 2, -4 - top, 0xff5b12);
        b.box(-11 + i * 2, top + 2, 2, -5 - top, 0xffbf39);
      }
      b.box(-19, -6, 18, 3, _ink);
      b.box(-18, -6, 16, 1, 0xbaa498);
    case _Facade.barracks:
      for (final side in [-1, 1]) {
        b.stroke(0, -6, side * 15, -33, _ink, 3);
        b.stroke(1, -6, side * 15 + 1, -33, brass);
        b.gem(side * 15 + 1, -33, 3, _marble);
      }
      b.oval(0, -14, 10, 12, _ink);
      b.oval(0, -14, 9, 11, brass);
      b.oval(0, -14, 7, 9, _Livery.ares.dye);
      _Livery.ares.seal(b, 0, -14);
    case _Facade.tavern:
      b.box(9, -24, 9, 10, _ink);
      b.box(10, -23, 7, 8, 0x70332e);
      b.box(11, -22, 5, 3, brass);
      b.box(13, -20, 1, 4, brass);
      b.box(12, -17, 3, 1, brass);
    default:
      break;
  }
}
