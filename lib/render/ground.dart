part of 'scene.dart';

const _terrainColors = <String, int>{
  'grass': 0x728339,
  'forest': 0x62733a,
  'marble': 0xcbb891,
  'ash': 0x67433f,
  'hades': 0x27515b,
  'void': 0x523971,
  'water': 0x216e94,
  'rock': 0x5d6260,
  'road': 0x93877a,
  'dungeon': 0x3b4056,
};

void _ground(_Brush b, String t, int variant) {
  final seed = _hash(variant, t.length);
  final color = _terrainColors[t] ?? 0x858e48;
  final base = _mix(
    color,
    variant.isEven ? _ink : 0xffdf80,
    .023 * (variant % 4),
  );
  final deep = _mix(base, _ink, .27);
  final dark = _mix(base, _ink, .14);
  final edges = _mix(base, 0xffefc2, .26);
  final warm = _mix(base, 0xfade8c, .12);
  b.polygon([-34, 0, 0, -17, 34, 0, 0, 17], base);
  final paved = t == 'marble' || t == 'road' || t == 'dungeon';
  if (paved) {
    for (var i = 0; i < 4; i++) {
      for (var j = 0; j < 4; j++) {
        final x = (i - j) * 8, y = (i + j) * 4 - 12;
        final k = _hash(i, j, seed);
        final surface = switch (k % 5) {
          0 => dark,
          1 => warm,
          2 => edges,
          _ => base,
        };
        b.polygon([x - 8, y, x, y - 4, x + 8, y, x, y + 4], dark);
        b.polygon([x - 7, y - 1, x, y - 4, x + 7, y, x, y + 3], surface);
        b.stroke(x - 6, y - 1, x - 2, y - 3, edges);
        if (k % 4 == 1) b.dot(x + 3, y + 1, deep);
        if (t == 'road' && k % 6 == 0) {
          b.stroke(x - 6, y + 1, x - 2, y + 3, 0x5a663c, 2);
          b.stroke(x - 3, y, x - 2, y + 2, 0x9caa42);
          b.dot(x + 3, y + 2, 0xcbc878);
        }
      }
    }
    if (variant == 2 && t != 'road') {
      b.polygon([-14, 0, 0, -7, 14, 0, 0, 7], deep);
      b.polygon([-10, 0, 0, -5, 10, 0, 0, 5], _gold);
      b.polygon([-7, 0, 0, -3, 7, 0, 0, 3], dark);
    }
    return;
  }
  if (t == 'ash' || t == 'hades' || t == 'void') {
    final lava = switch (t) {
      'ash' => 0xff7028,
      'hades' => 0x4ef9e8,
      _ => _violet,
    };
    for (var i = 0; i < 10; i++) {
      final k = _hash(i, 42, seed);
      final y = k % 21 - 10,
          x = (k >> 7) % (44 - y.abs() * 3) - (22 - y.abs() * 3 ~/ 2);
      b.oval(x, y, 4 + k % 5, 2 + k % 3, dark);
    }
    if (variant == 1 || variant == 3) {
      final path = [-18, 4, -8, -1, -3, 0, 7, -6, 13, -4, 19, -5];
      for (var i = 0; i < path.length - 2; i += 2) {
        b.stroke(path[i], path[i + 1], path[i + 2], path[i + 3], deep, 3);
        b.stroke(path[i], path[i + 1], path[i + 2], path[i + 3], lava);
      }
    }
  }
  if (t == 'water') {
    b.polygon([-30, 0, 0, -15, 20, -5, 7, 3, -2, 3, -9, 8], dark);
    for (var i = 0; i < 26; i++) {
      final k = _hash(seed, i);
      final a = k % 15 - 7, g = (k >> 5) % 15 - 7;
      final x = (a - g) * 2 - 3, y = a + g;
      b.box(x, y, k % 7 + 1, 1, k % 2 == 0 ? 0x368fac : 0x246284);
    }
    return;
  }
  if (t == 'grass' || t == 'forest') {
    for (var i = 0; i < 16; i++) {
      final k = _hash(variant, i, seed);
      final a = k % 13 - 6, g = (k >> 12) % 13 - 6;
      final x = (a - g) * 2, y = a + g;
      final patch = k % 3 == 0 ? warm : dark;
      b.oval(x, y, 4 + k % 5, 2 + (k >> 4) % 2, _mix(base, patch, .63));
      b.box(x - 2, y, 5, 1, patch);
    }
  }
  for (var i = 0; i < 77; i++) {
    final k = _hash(variant, i, seed);
    final u = k % 15 - 7, v = (k >> 12) % 15 - 7;
    final x = (u - v) * 2, y = u + v;
    final col = switch (k % 5) {
      0 => dark,
      1 => warm,
      2 => edges,
      3 => deep,
      _ => base,
    };
    b.box(x, y, k % 4 + 1, 1, col);
    if ((t == 'forest' || t == 'grass') && k % 6 == 0) {
      b.box(x, y - 2, 1, 3, deep);
      b.dot(x - 1, y - 2, 0xb8bc54);
      b.dot(x + 2, y - 1, 0xd7cc61);
      if (k % 9 == 0) b.box(x, y - 3, 2, 1, k.isEven ? 0xffdc85 : 0xbdc9f8);
    }
  }
}

void _tree(_Brush b, int variant, {bool cypress = false}) {
  final seed = _hash(variant, 5);
  final colors = switch (variant % 3) {
    0 => [0x142c31, 0x214739, 0x35633a, 0x668737, 0x9fae49, 0xdcd570],
    1 => [0x182c33, 0x23463e, 0x315946, 0x3f7852, 0x7f9f4f, 0xbdc45d],
    _ => [0x1e3035, 0x394632, 0x657130, 0x998734, 0xd3a64b, 0xffde80],
  };
  // Exposed roots and a split trunk.
  b.polygon([
    -10,
    1,
    -4,
    -7,
    -5,
    -24,
    -13,
    -34,
    -8,
    -35,
    0,
    -24,
    9,
    -35,
    13,
    -32,
    4,
    -19,
    4,
    -6,
    10,
    0,
    1,
    -2,
    -2,
    2,
    -4,
    -1,
  ], 0x342937);
  b.polygon([
    -8,
    0,
    -3,
    -7,
    -4,
    -24,
    -9,
    -32,
    -1,
    -23,
    0,
    -11,
    2,
    -17,
    2,
    -4,
    8,
    -1,
    0,
    -3,
  ], 0x805138);
  b.stroke(-3, -17, -2, -6, 0xc98b45);
  b.stroke(-1, -14, 3, -23, 0x573138);
  final n = cypress ? 10 : 16;
  for (var i = 0; i < n; i++) {
    final k = _hash(i, seed);
    final r = cypress ? 10 - i * 7 ~/ 10 : 9 + k % 5;
    final x = cypress ? k % 5 - 2 : (k >> 4) % (37 - i) - ((37 - i) ~/ 2);
    final y = cypress ? -18 - i * 5 : -21 - i * 2;
    b.oval(x, y, r + 1, r, colors[0]);
    b.oval(x - 1, y - 1, r, r - 1, colors[1]);
    b.oval(x - 2, y - 3, r - 2, r - 2, colors[2]);
    for (var j = 0; j < 70; j++) {
      final m = _hash(i, j, seed);
      final dx = m % (2 * r - 1) - r + 1, dy = (m >> 7) % (2 * r - 1) - r + 1;
      if (dx * dx + dy * dy > r * r) continue;
      final a = (1.8 - (dx + dy * .9) / r * 1.5 + .7 * (m % 3)).toInt().clamp(
        0,
        5,
      );
      b.box(x + dx - 1, y + dy - 1, 2 + m % 4, 2, colors[a]);
      b.dot(x + dx - 2, y + dy - 2, colors[(a + 1).clamp(0, 5)]);
    }
  }
}

void _crag(_Brush b, String kind, int variant) {
  final cliff = kind == 'rock';
  final ore = kind == 'iron';
  final n = cliff ? 6 : 4;
  for (var i = 0; i < n; i++) {
    final z = _hash(i, variant);
    final x = ((z >> 6) % 31 - 15), y = -i * 2 + 4;
    final w = cliff ? 12 + z % 8 : 6 + z % 6;
    final h = (cliff ? 14 + i * 5 : 6) + z % 8;
    b.polygon([
      x - w,
      y,
      x - w + 3,
      y - h * 2 ~/ 3,
      x - 2,
      y - h,
      x + w - 4,
      y - h + 4,
      x + w,
      y - 2,
      x + 2,
      y + 3,
    ], 0x2f3341);
    b.polygon([
      x - w,
      y - 2,
      x - w + 3,
      y - h * 2 ~/ 3,
      x - 2,
      y - h,
      x + 2,
      y - h ~/ 3,
      x,
      y,
    ], 0x737687);
    b.polygon([
      x + 2,
      y - h ~/ 3,
      x + w - 4,
      y - h + 5,
      x + w,
      y - 2,
      x + 2,
      y,
    ], 0x515369);
    b.polygon([
      x - w + 3,
      y - h * 2 ~/ 3,
      x - 2,
      y - h,
      x + w - 3,
      y - h + 4,
      x + 1,
      y - h * 2 ~/ 3 + 2,
    ], 0xb4aba0);
    b.stroke(x - 3, y - h + 1, x + w - 4, y - h + 4, 0xeee1bd);
    if (ore) {
      b.box(x - 5, y - h ~/ 2, 5, 3, 0x934828);
      b.box(x - 5, y - h ~/ 2, 4, 1, 0xf5a353);
    }
  }
}

void _crystals(_Brush b, int color) {
  for (var i = 0; i < 5; i++) {
    final x = [-12, 12, 0, 7, -4][i],
        y = [0, -1, -3, 4, 5][i],
        h = [18, 24, 36, 16, 12][i];
    final d = x ~/ 2;
    b.polygon([
      x - 5,
      y,
      x + d - 5,
      y - h + 9,
      x + d,
      y - h,
      x + d + 5,
      y - h + 9,
      x + 5,
      y,
    ], _mix(color, _ink, .52));
    b.polygon([x - 5, y, x + d - 5, y - h + 9, x + d, y - h, x, y - 1], color);
    b.polygon([
      x + d - 5,
      y - h + 9,
      x + d,
      y - h,
      x + d + 4,
      y - h + 9,
    ], _mix(color, 0xffffff, .65));
    b.stroke(x + d, y - h + 1, x + d - 4, y - h + 8, 0xffffff);
    b.stroke(x - 4, y - 3, x + d - 5, y - h + 9, _mix(color, 0xffffff, .65));
  }
  b.star(13, -32, 2, 0xffffff);
  b.star(-10, -24, 2, 0xafecff);
}

void _column(_Brush b, int x, int y, int h, {bool broken = false}) {
  b.box(x - 8, y - 4, 16, 5, _slate);
  b.box(x - 9, y - 6, 18, 4, _marble);
  b.box(x - 6, y - h, 12, h - 6, _slate);
  b.box(x - 6, y - h, 9, h - 6, _ash);
  for (var i = 0; i < 3; i++) {
    b.box(x - 6 + i * 3, y - h, 2, h - 6, i == 2 ? 0xd9b88d : 0xffefcc);
  }
  for (var i = 0; i < 3; i++)
    b.box(x - 8, y - 6 - 2 * i, 16, 1, i == 2 ? _gold : _ash);
  if (broken) {
    b.polygon([
      x - 6,
      y - h,
      x - 5,
      y - h - 3,
      x + 5,
      y - h - 1,
      x + 2,
      y - h + 2,
    ], 0xe7d1aa);
    b.stroke(x - 2, y - h, x + 1, y - h + 4, _slate);
    b.stroke(x + 1, y - h + 4, x - 5, y - h + 9, _slate);
  } else {
    b.box(x - 8, y - h, 16, 4, _bronze);
    b.box(x - 8, y - h, 16, 2, _gold);
    b.box(x - 10, y - h - 4, 20, 4, _ash);
    b.box(x - 10, y - h - 5, 20, 2, _marble);
  }
}

void _rift(_Brush b, int color, int frame) {
  b.oval(0, -23, 18, 25, _mix(color, _ink, .6));
  b.oval(0, -23, 16, 23, color);
  b.oval(0, -23, 14, 21, _ink);
  for (var i = 0; i < 45; i++) {
    final a = i * .56 + frame * math.pi / 4;
    final r = 1.2 - i * .018;
    final x = (math.cos(a) * 17 * r).round(),
        y = (math.sin(a) * 23 * r).round() - 24;
    b.box(x, y, 2, 2, _mix(color, _ink, i / 54));
    if (i % 6 == 0) b.star(x, y, 2, _mix(color, 0xffffff, .55));
  }
}

void _feature(_Brush b, String type, int variant, int frame) {
  if (_ornaments.contains(type)) {
    _relic(b, type, variant, frame);
    return;
  }
  switch (type) {
    case 'crypt':
      _crypt(b, variant, frame);
    case 'wood':
      _shrub(b, -11, 2, variant);
      _tree(b, variant, cypress: variant == 3);
      _shrub(b, 11, 3, variant + 1, radius: 5);
    case 'iron':
    case 'stone':
    case 'rock':
      _crag(b, type, variant);
    case 'herb':
      for (var j = 0; j < 12; j++) {
        final k = _hash(j, variant);
        final x = k % 24 - 12, y = -2 - ((k >> 6) % 10);
        b.stroke(x ~/ 2, 2, x, y, 0x2d5435, 2);
        b.box(x - 1, y - 3, 4, 3, j % 2 == 0 ? 0xe8829b : 0xffe08e);
        b.dot(x, y - 2, 0xfffaf2);
      }
    case 'crystal':
      _crystals(b, 0x4ac9e2);
    case 'chest':
      b.box(-12, -14, 24, 15, _ink);
      b.box(-11, -12, 22, 11, 0xa4512f);
      b.box(-10, -15, 20, 6, 0xcd7c35);
      b.box(-10, -15, 20, 2, 0xe8a95a);
      b.box(-12, -10, 24, 2, _ink);
      b.box(-11, -9, 22, 1, _gold);
      for (final x in [-9, 7]) b.box(x, -15, 2, 14, _gold);
      b.box(-2, -10, 4, 6, _gold);
      b.box(-1, -9, 2, 3, _ink);
      b.star(8, -17, 3, _spark);
    case 'shrine':
      _column(b, -16, 0, 34);
      _column(b, 16, 0, 34);
      b.polygon([-28, -40, 0, -57, 28, -40], _marble);
      b.polygon([-22, -42, 0, -54, 22, -42], _azure);
      b.gem(0, -47, 4, _gold);
      b.oval(0, 1, 24, 6, _slate);
      b.oval(0, -1, 23, 5, _marble);
      b.gem(0, -17, 8, 0x37d8ca);
      b.gem(0, -17, 4, _spark);
    case 'dungeon':
      b.polygon([
        -27,
        0,
        -24,
        -32,
        -16,
        -43,
        2,
        -46,
        18,
        -40,
        28,
        -24,
        26,
        0,
      ], 0x4b4358);
      b.oval(0, -18, 18, 23, _ash);
      b.oval(0, -16, 14, 21, _ink);
      b.box(-24, -16, 48, 16, _slate);
      b.box(-14, -19, 28, 19, _ink);
      for (final x in [-18, 18]) {
        b.box(x - 4, -26, 8, 25, 0x888192);
        b.box(x - 2, -22, 4, 8, 0xf98642);
        b.box(x - 1, -21, 2, 6, _spark);
      }
      b.gem(0, -38, 5, _gold);
      for (var i = 0; i < 3; i++)
        b.box(
          -13 - i * 2,
          -5 + i * 3,
          26 + i * 4,
          2,
          _mix(_slate, _marble, i / 4),
        );
    case 'rift':
    case 'exit':
      _rift(b, type == 'exit' ? 0x61ffda : _violet, frame);
    case 'village':
      for (final v in [(-12, -10), (13, 0), (-15, 5)]) {
        final (x, y) = v;
        b.box(x - 13, y - 19, 26, 20, _slate);
        b.box(x - 12, y - 20, 21, 19, _marble);
        b.box(x - 8, y - 12, 6, 12, 0x704639);
        b.box(x + 2, y - 13, 5, 7, _azure);
        b.box(x + 3, y - 12, 3, 5, _gold);
        b.polygon([
          x - 17,
          y - 18,
          x - 6,
          y - 33,
          x + 9,
          y - 33,
          x + 15,
          y - 18,
        ], 0x873c34);
        b.polygon([
          x - 17,
          y - 18,
          x - 6,
          y - 33,
          x + 10,
          y - 33,
          x,
          y - 18,
        ], 0xc7613c);
        for (var i = 0; i < 4; i++)
          b.box(x - 7 - i * 2, y - 34 + i * 4, 16, 1, 0xe99955);
      }
  }
}

void _mist(_Brush b, int variant) {
  final tone = _mix(0x10172a, 0x273054, variant / 12);
  b.polygon([-34, 0, 0, -17, 34, 0, 0, 17], tone);
  for (var i = 0; i < 5; i++) {
    final k = _hash(i, variant);
    b.oval(
      k % 22 - 11,
      (k >> 4) % 10 - 5,
      7 + k % 6,
      1 + k % 5,
      _mix(tone, 0x434878, .11),
    );
    if (k % 7 == 0) b.dot(0, (k >> 6) % 15 - 7, 0x616382);
  }
}
