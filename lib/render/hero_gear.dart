part of 'scene.dart';

/// Both grips follow the hand pixels in the body animation. Only the
/// equipment changes here, so the same swing works on foot or on horseback.
void _heroGear(
  _Brush b,
  _Look style,
  int x,
  int y,
  int offX,
  int offY,
  int strike,
  bool guarding,
  int frame,
  int? pitch,
  bool reverse,
) {
  final metal = style.stage < 0 ? 0xd49bff : style.outfit.metal;
  if (guarding) {
    _aspis(b, x - 1, math.max(-18, y + 1), style, metal, true);
    return;
  }
  if (style.weapon == 'Espada y escudo') {
    _aspis(b, offX, offY, style, metal, false);
  }
  // Rest, wind-up, contact, follow-through, recovery. The spear thrusts
  // along its axis while the edges and the hammer swing down through it.
  var (dx, dy) = switch (style.weapon) {
    'Lanza' => const [
      (4, -16),
      (10, -12),
      (16, -2),
      (16, 0),
      (12, -10),
    ][strike],
    'Bastón' => const [
      (3, -16),
      (1, -16),
      (11, -12),
      (9, -13),
      (5, -15),
    ][strike],
    _ => const [(7, -14), (3, -16), (16, -3), (14, 8), (12, -10)][strike],
  };
  if (pitch != null) {
    final arc = style.weapon == 'Lanza'
        ? 0.0
        : const [0.0, -1.1, 0.0, .85, -.6][strike] * (reverse ? -1 : 1);
    final angle = (pitch * math.pi / 6 + arc).clamp(-1.7, 1.7);
    dx = (16 * math.cos(angle)).round();
    dy = (16 * math.sin(angle)).round();
  }
  final hilt = _Grip(b, x, y, dx, dy, metal);
  switch (style.weapon) {
    case 'Puños':
      // Leave the knuckles visible above the short strip of linen.
      for (final (cx, cy) in [(offX, offY), (x, y)]) {
        b.box(cx - 1, cy + 1, 3, 1, style.outfit.stone);
        b.dot(cx - 1, cy + 1, style.outfit.shade);
      }
    case 'Arco':
      _recurve(b, x, y, strike, metal);
    case 'Lanza':
      hilt.spear();
    case 'Martillo':
      hilt.hammer();
    case 'Dagas dobles':
      hilt.blade(short: true);
      _Grip(
        b,
        offX,
        offY,
        -12,
        strike == 2 ? 10 : -10,
        metal,
      ).blade(short: true);
    case 'Bastón':
      hilt.staff(frame);
    case 'Poder divino':
      _thunderbolt(b, x, y, strike, frame);
    default:
      hilt.blade(corrupt: style.weapon == 'Hoja corrupta');
  }
}

/// Local coordinates along and across a weapon, snapped to the native pixel
/// grid. The axis length is approximately 16 for each key pose.
class _Grip {
  const _Grip(this.b, this.x, this.y, this.dx, this.dy, this.metal);
  final _Brush b;
  final int x, y, dx, dy, metal;

  int _x(int u, int v) => x + ((u * dx - v * dy) / 16).round();
  int _y(int u, int v) => y + ((u * dy + v * dx) / 16).round();

  void _mark(int u, int v, int color) => b.dot(_x(u, v), _y(u, v), color);

  void _edge(int u, int v, int endU, int endV, int color) =>
      b.stroke(_x(u, v), _y(u, v), _x(endU, endV), _y(endU, endV), color);

  void _face(int color, List<int> uv) {
    final points = <int>[];
    for (var i = 0; i < uv.length; i += 2) {
      points.add(_x(uv[i], uv[i + 1]));
      points.add(_y(uv[i], uv[i + 1]));
    }
    b.polygon(points, color);
  }

  void _pole(int base, int tip) {
    // The hand has already been painted. Leave the knuckles in front.
    for (final (start, end) in [(base, -1), (2, tip)]) {
      _face(_ink, [start, -2, end, -2, end, 2, start, 2]);
      _edge(start + 1, 0, end, 0, 0x904931);
      _edge(start + 1, -1, end, -1, 0xe59a54);
    }
    _edge(base + 1, -1, base + 1, 0, metal);
    _edge(2, -1, 2, 0, metal);
    _edge(-2, -1, -2, 0, metal);
  }

  void blade({bool short = false, bool corrupt = false}) {
    final tip = short ? 12 : 19;
    final middle = short ? 8 : 13;
    final shine = corrupt ? 0xffc7ff : 0xf9ffff;
    final steel = corrupt ? 0x8e41d5 : 0x94b5d2;
    final steelEdge = corrupt ? 0x462467 : 0x43567c;
    _pole(-5, 4);
    _face(_ink, [2, -2, middle, -3, tip + 1, 0, middle, 3, 2, 2]);
    _face(steelEdge, [3, -1, middle, -2, tip, 0, middle, 2, 3, 1]);
    _face(steel, [3, -1, middle, -2, tip, 0, 3, 0]);
    _edge(4, -1, middle, -2, shine);
    _edge(middle, -2, tip, 0, shine);
    _edge(4, 0, middle, 0, steel);
    if (corrupt) {
      // Obsidian barbs fork out from the violet fissure.
      for (final k in [6, 11]) {
        _face(_ink, [k, 1, k + 4, 5, k + 3, 1]);
        _edge(k, 1, k + 2, 3, _violet);
      }
      _edge(6, 0, 10, -1, shine);
      _mark(13, 1, shine);
    }
    final arm = short ? 3 : 5;
    _face(_ink, [2, -arm, 5, -arm, 4, -1, 4, 1, 5, arm, 2, arm, 1, 0]);
    for (final v in [-arm + 1, arm - 1]) {
      _edge(2, 0, 4, v, _bronze);
      _edge(3, 0, 4, v, metal);
      _mark(4, v, _spark);
    }
    b.gem(_x(3, 0), _y(3, 0), 2, corrupt ? _violet : metal);
    _mark(3, 0, shine);
  }

  void spear() {
    _pole(-13, 17);
    _face(_ink, [14, -3, 19, -3, 27, 0, 19, 3, 14, 3, 16, 0]);
    _face(0x738aaa, [16, -2, 19, -2, 25, 0, 19, 2, 16, 2]);
    _face(0xd3f1ff, [16, -2, 19, -2, 25, 0, 16, 0]);
    _edge(17, -1, 24, 0, 0xffffff);
    _edge(15, -1, 15, 1, metal);
    _edge(13, -1, 13, 1, _bronze);
    _edge(11, -1, 11, 1, metal);
    _mark(15, -1, _spark);
  }

  void hammer() {
    _pole(-6, 17);
    _face(_ink, [
      10,
      -8,
      17,
      -8,
      18,
      -6,
      17,
      -3,
      18,
      0,
      17,
      3,
      18,
      6,
      17,
      8,
      10,
      8,
      10,
      4,
      11,
      2,
      11,
      -2,
      10,
      -4,
    ]);
    _face(0x3f506d, [11, -7, 16, -7, 17, 0, 16, 7, 11, 7, 12, 0]);
    _face(0x8496ab, [14, -7, 16, -7, 17, 0, 16, 7, 14, 7]);
    for (final side in [-1, 1]) {
      _edge(11, side * 6, 16, side * 6, metal);
      _edge(12, side * 4, 16, side * 4, _ink);
      _mark(16, side * 6, _spark);
    }
    _edge(16, -5, 16, -1, 0xd4effa);
    b.gem(_x(14, 0), _y(14, 0), 3, _ink);
    b.gem(_x(14, 0), _y(14, 0), 2, metal);
    _mark(14, 0, _spark);
  }

  void staff(int frame) {
    _pole(-14, 15);
    for (final side in [-1, 1]) {
      _face(_ink, [12, 0, 15, side * 5, 21, side * 6, 18, side * 2, 16, 0]);
      _edge(14, 0, 16, side * 4, _bronze);
      _edge(15, 0, 17, side * 4, metal);
      _edge(17, side * 4, 20, side * 5, metal);
      _mark(20, side * 5, _spark);
    }
    final flicker = const [0, 1, 2, 1, 0, 0, 1, 0][frame];
    _face(0xe24221, [15, 0, 19, -3, 24 + flicker, -1, 21, 0, 22, 2, 18, 3]);
    b.gem(_x(19, 0), _y(19, 0), 3, 0xffa92e);
    _edge(17, 0, 21 + flicker, 0, _spark);
    _mark(24 + flicker, 2, metal);
    _mark(18, 0, 0xffffff);
  }
}

void _recurve(_Brush b, int x, int y, int strike, int metal) {
  final nock = x - const [5, 10, 2, 4, 5][strike];
  final tip = x - (strike == 1 ? 4 : 2);
  for (final side in [-1, 1]) {
    final end = y + side * 13;
    final bend = y + side * 6;
    b.stroke(nock, y, tip, end, 0xb4cee0);
    b.stroke(x - 1, y + side * 3 - 1, x - 1, bend - 1, _ink, 3);
    b.stroke(x - 1, bend - 1, tip - 1, end - 1, _ink, 3);
    b.stroke(x, y + side * 2, x, bend, 0xb96432);
    b.stroke(x, bend, tip, end, 0xe1a555);
    b.stroke(x, y + side * 3, x, y + side * 5, metal);
    b.stroke(tip, end, tip + 2, end + side, metal);
    b.dot(tip + 2, end + side, _spark);
  }
  if (strike == 2 || strike == 3) return;
  final point = nock + 18;
  b.stroke(nock, y + 1, point, y + 1, _ink);
  b.stroke(nock, y, point, y, _marble);
  b.stroke(nock, y - 1, nock + 3, y - 1, 0xd7593c);
  b.polygon([point - 3, y - 3, point + 2, y, point - 3, y + 3], _ink);
  b.stroke(point - 2, y - 1, point, y, _spark);
  b.dot(point - 2, y + 1, 0x81bce9);
}

void _thunderbolt(_Brush b, int x, int y, int strike, int frame) {
  final cx = x + (strike == 2 ? 7 : 3);
  final cy = y - 8 - const [0, 0, 1, 1, 2, 2, 1, 0][frame];
  b.gem(cx, cy, 6, 0x713b26);
  b.gem(cx, cy, 5, 0xe47726);
  b.gem(cx, cy, 4, _gold);
  b.polygon([
    cx + 2,
    cy - 8,
    cx - 4,
    cy + 1,
    cx,
    cy + 1,
    cx - 2,
    cy + 7,
    cx + 4,
    cy - 2,
    cx + 1,
    cy - 2,
  ], 0xfffee1);
  b.dot(cx + 6, cy - 3, _spark);
  b.dot(cx - 5, cy + 4, _gold);
  if (frame == 0 || strike == 2) b.star(cx + 5, cy + 4, 2, _spark);
}

/// A raised rim in two metals, with shield devices shared by the fortresses.
void _aspis(_Brush b, int x, int y, _Look style, int metal, bool raised) {
  final suit = style.outfit;
  final field = style.stage < 0 ? 0x592088 : suit.dye;
  final rx = raised ? 10 : 9;
  b.oval(x - 1, y, rx + 1, 11, _ink);
  b.oval(x - 1, y + 1, rx, 9, suit.shade);
  b.oval(x, y, rx, 10, _ink);
  b.oval(x, y, rx - 1, 9, suit.shade);
  b.oval(x, y - 1, rx - 1, 8, metal);
  b.oval(x, y, rx - 2, 8, _ink);
  b.oval(x, y, rx - 3, 7, _mix(field, _ink, .55));
  b.oval(x - 1, y - 1, rx - 4, 6, field);
  if (suit == _Livery.original) {
    b.stroke(x - 4, y + 3, x, y - 4, metal);
    b.stroke(x, y - 4, x + 4, y + 3, metal);
    b.stroke(x - 2, y + 2, x, y - 2, _spark);
    b.gem(x, y + 2, 2, metal);
  } else {
    suit.seal(b, x, y);
  }
  for (final side in [-1, 1]) {
    b.dot(x + side * (rx - 2), y, _spark);
    b.dot(x, y + side * 8, _spark);
  }
  b.stroke(x - 5, y - 7, x - 3, y - 8, 0xfffbe2);
}
