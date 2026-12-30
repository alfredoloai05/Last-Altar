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

  /// Residents work on the front apron of their own building. They are visual
  /// actors, so they never block routes, attract attacks or grant kill credit.
  void _settlers(Canvas c, Rect view) {
    if (sim.extra['folk'] == null || preview != null) return;
    final homes = <Structure>[
      for (final s in sim.structures)
        if (s.type == 'house' && s.hp > 0)
          for (var i = 0; i <= s.level; i++) s,
    ];
    final offsets = <Structure, int>{};
    final near = view.inflate(60);
    var index = 0;
    for (final who in sim.residents) {
      if (!sim.sheltered(who) || index >= homes.length) continue;
      final station = sim.workplace(who);
      final working = station != null && sim.shift(station) != 0;
      final home = homes[index++];
      if (sim.night && !(working && station.type == 'barracks')) continue;
      final place = working ? station : home;
      final anchor = _project(place.x, place.y);
      if (!near.contains(anchor)) continue;
      final lane = offsets.update(place, (v) => v + 1, ifAbsent: () => 0);
      // At busy doorways, draw a pair rather than stacking six silhouettes.
      if (lane > 1) continue;
      final phase = _t * .87 + who.index * 2.3;
      final swing = math.sin(phase);
      final walking = swing.abs() < .82 && !sim.night;
      final pos = anchor.translate(
        // Keep the centre of every pose outside the building's diamond.
        (lane == 0 ? -36 : 36) + swing * 5,
        13 + lane * 2 + 2 * math.cos(phase * 2),
      );
      final frame = walking
          ? (_frame + who.index) % 8
          : ((_t * 3).floor() + who.index) % 8;
      _layers.add((
        depth: pos.dy,
        paint: () {
          _residentHits.add((
            rect: Rect.fromCenter(
              center: pos.translate(0, -13),
              width: 30,
              height: 36,
            ),
            who: who,
          ));
          _shadow(c, pos, 16);
          _atlas.stamp(
            c,
            ('villager', who, frame, walking),
            pos,
            (b) => _hero(
              b,
              _look(_attire(who), 0, false),
              frame,
              0,
              false,
              idle: !walking,
              particles: false,
            ),
            mirror: math.cos(phase) < 0,
            scale: .61,
            alpha: pos.distance < 17 ? .45 : 1,
          );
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
