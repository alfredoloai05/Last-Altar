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

  /// One sprite per resident. At night, mobile defenders use the simulation's
  /// coordinates. Civilians and off-duty guards remain indoors.
  void _settlers(Canvas c, Rect view) {
    if (sim.extra['folk'] == null || preview != null) return;
    final homes = <Structure>[
      for (final s in sim.structures)
        if (s.type == 'house' && s.hp > 0)
          for (var i = 0; i <= s.level; i++) s,
    ];
    final offsets = <Structure, int>{};
    // Keep the hero and the flame readable during a rally. In this projection
    // a guard one tile behind the altar would stand right inside the fire.
    final deployed = <Offset>[
      if (sim.respawn <= 0) Offset.zero,
      if (sim.night) _project(0, 0).translate(0, -32),
    ];
    final near = view.inflate(60);
    var index = 0;
    for (final who in sim.residents) {
      if (!sim.sheltered(who) || index >= homes.length) continue;
      final station = sim.workplace(who);
      final home = homes[index++];
      final working =
          station != null && sim.shift(station, capacity: homes.length) != 0;
      final ready = working && station.type == 'barracks';
      if (sim.night && !ready) continue;
      final wounded = sim.guardWounded(who);
      final resting = wounded && !ready;
      final role = ready ? sim.guardRole(who) : null;
      final patrol = ready && sim.night ? sim.guardPosition(who) : null;
      final phase = _t * .87 + who.index * 2.3;
      final swing = math.sin(phase);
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
      } else {
        final place = working ? station : home;
        final anchor = _project(place.x, place.y);
        if (!near.contains(anchor)) continue;
        final lane = offsets.update(place, (v) => v + 1, ifAbsent: () => 0);
        // At busy doorways, draw a pair rather than stacking six silhouettes.
        if (lane > 1) continue;
        walking = !resting && swing.abs() < .82 && !sim.night;
        mirror = !sim.night && math.cos(phase) < 0;
        pos = anchor.translate(
          (lane == 0 ? -36 : 36) + (resting || sim.night ? 0 : swing * 5),
          13 + lane * 2 + (resting || sim.night ? 0 : 2 * math.cos(phase * 2)),
        );
        if (ready && sim.night) {
          _muzzles[(place.x, place.y)] = (pos - anchor).translate(0, -16);
        }
      }

      final weapon = switch (role) {
        GuardRole.archer => 'Arco',
        GuardRole.infantry => 'Lanza',
        GuardRole.guardian => 'Espada y escudo',
        null => resting ? 'Puños' : null,
      };
      final frame = walking
          ? (_frame + who.index) % 8
          : ((_t * 3).floor() + who.index) % 8;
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
