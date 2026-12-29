part of 'scene.dart';

/// Scenery around the original temenos. These props never affect navigation or
/// yields. Construction clears them and interactable objects take precedence.
const _temenos = <(int, int), String>{
  (-6, 1): 'portico',
  (-5, 0): 'ruin',
  (-4, 6): 'ruin',
  (-3, 6): 'stela',
  (-2, -6): 'stela',
  (-2, -5): 'ruin',
  (2, -6): 'portico',
  (4, -6): 'ruin',
  (1, 7): 'stela',
  (0, 7): 'ruin',
  (6, -1): 'ruin',
  (6, 0): 'stela',
  (-2, 2): 'brazier',
  (2, -2): 'brazier',
  (6, 6): 'portico',
  (4, 4): 'ruin',
};

const _ornaments = {'portico', 'stela', 'ruin', 'brazier', 'brush'};

void _shrub(_Brush b, int x, int y, int v, {int radius = 8}) {
  final a = v.isEven ? 0x3c6237 : 0x385837;
  b.oval(x, y, radius + 4, 3, 0x30482a);
  for (var i = 0; i < 4; i++) {
    final z = _hash(i, 7, v);
    final dx = x + z % (radius * 2) - radius;
    final dy = y - i - 1;
    b.oval(dx, dy, radius - 1, 4, 0x233b30);
    b.oval(dx + 1, dy - 1, radius - 2, 3, a);
    for (var j = 0; j < 18; j++) {
      final m = _hash(j, z, v);
      final u = dx + (m >> 4) % (2 * radius) - radius;
      final k = dy - 5 + m % 6;
      final color = switch (m % 5) {
        0 => 0x638333,
        1 => 0x426938,
        2 => 0x96a341,
        3 => 0x294a32,
        _ => 0x567f33,
      };
      b.box(u, k, m % 2 + 1, 1, color);
      if (m % 23 == 0) b.box(u, k - 1, 2, 2, 0xffc85f);
    }
  }
}

void _garland(_Brush b, int x, int y, int length, int seed) {
  for (var i = 0; i < length; i++) {
    final k = _hash(i, seed);
    final u = x + (math.sin(i * .37) * 2).round();
    b.box(u, y + i, 2, 1, 0x324029);
    if (k % 3 != 0) {
      b.box(u + k % 5 - 3, y + i - 1, 3, 2, 0x407341);
      b.box(u + k % 5 - 3, y + i - 1, 2, 1, k % 4 == 0 ? 0xd2c34c : 0x97ae4b);
    }
  }
}

void _relic(_Brush b, String kind, int v, int f) {
  switch (kind) {
    case 'brush':
      _shrub(b, 0, 0, v, radius: 5 + v);
    case 'brazier':
      _base(b, 0, 0, 7, 3, _ash);
      _base(b, 0, -3, 5, 3, _marble);
      b.box(-2, -27, 4, 23, 0x583b33);
      b.box(-1, -27, 1, 21, _gold);
      for (final i in [-25, -20, -10]) b.box(-3, i, 6, 2, _bronze);
      b.oval(0, -27, 6, 3, _bronze);
      b.oval(0, -28, 6, 2, _gold);
      _flame(b, 0, -29, 9, 0, f);
    case 'ruin':
    case 'stela':
    case 'portico':
      final whole = kind == 'portico', low = kind == 'ruin';
      _shrub(b, -11, -3, v);
      _base(b, 0, 0, low ? 13 : 19, 3, 0x988b80);
      _base(b, 0, -3, low ? 11 : 17, 3, 0xc4bdb3);
      if (whole) {
        _column(b, 16, -12, 50);
        _column(b, -16, 3, 50);
        for (var i = 0; i < 3; i++) {
          int x = -24 + i * 16;
          int y = -46 - i * 8;
          b.polygon([x, y, x + 16, y - 8, x + 16, y - 17, x, y - 9], 0x796d6d);
          b.polygon([
            x,
            y - 1,
            x + 15,
            y - 8,
            x + 15,
            y - 15,
            x,
            y - 8,
          ], 0xcbbaa2);
          b.polygon([
            x,
            y - 8,
            x + 16,
            y - 16,
            x + 9,
            y - 19,
            x - 7,
            y - 11,
          ], 0xf8e6c5);
          b.stroke(x + 2, y - 4, x + 12, y - 9, _ash);
          b.stroke(x, y - 2, x + 14, y - 9, _gold);
          b.stroke(x - 2, y - 10, x + 9, y - 15, 0xfff6ea);
          if (i == 0)
            b.polygon([x - 7, y - 11, x, y - 8, x, y, x - 7, y - 3], 0x9a9386);
        }
        for (var i = 0; i < 8; i++) {
          final x = i * 5 - 22, y = -55 - i * 2;
          _garland(b, x, y, 4 + _hash(i, v) % 17, i);
        }
      } else {
        _column(b, 0, -5, low ? 17 + v * 4 : 47 + v * 4, broken: low || v == 1);
        _garland(b, -7, low ? -22 : -45, low ? 13 : 29, v + 2);
      }
      for (var i = 0; i < 9; i++) {
        final k = _hash(v, i);
        final x = k % 42 - 21, y = (k >> 8) % 9 + 1;
        _base(b, x, y, 2 + k % 5, 3 + k % 3, i.isOdd ? 0xbfb4a4 : 0x8f8784);
      }
      _shrub(b, 12, 7, v, radius: 6);
      _shrub(b, -16, 4, v + 1, radius: 5);
  }
}

/// The room border is solid terrain. Columns, volcanic seams and the torch
/// fixtures remain attached to their cells at any camera angle.
void _crypt(_Brush b, int variant, int frame) {
  final stone = variant.isEven ? 0x555066 : 0x464560;
  for (var i = 0; i < 4; i++) {
    _base(b, 0, -8 * i, 32, 8, _mix(stone, _ink, i * .05));
    for (final m in [true, false]) {
      b.flip(m, () {
        for (var j = 3; j < 31; j += 13) {
          final x = j + i % 2 * 5;
          b.box(x, 8 - x ~/ 2 - i * 8, 1, 8, 0x2f2d40);
          b.box(x + 1, 8 - x ~/ 2 - i * 8, 1, 2, 0x7c7586);
        }
      });
    }
  }
  _base(b, 0, -32, 32, 2, 0x867386);
  _base(b, 0, -34, 31, 3, 0x4b4963);
  _base(b, 0, -37, 23, 2, 0x67607b);
  if (variant == 0) {
    _base(b, 0, -39, 12, 3, _bronze);
    b.oval(0, -43, 12, 5, _gold);
    b.oval(0, -44, 10, 4, _ink);
    _flame(b, 0, -43, 15, 0, frame);
  } else {
    b.stroke(-12, -7, -7, -8, 0x776f80);
    b.stroke(-7, -8, -3, 0, 0x242432);
    b.stroke(-3, 0, 1, 2, 0x393445);
    if (variant == 3) {
      b.gem(0, -7, 7, 0x1e1e31);
      b.gem(0, -7, 4, 0xb780ce);
      b.gem(0, -7, 2, 0x6f3c8c);
    }
  }
}
