part of 'scene.dart';

const _terrainColors = <String, int>{
  'grass': 0x518151,
  'forest': 0x3e7150,
  'marble': 0xd6c5a1,
  'ash': 0x684541,
  'hades': 0x25505a,
  'void': 0x463060,
  'water': 0x176f8e,
  'rock': 0x596064,
  'road': 0xa69680,
  'dungeon': 0x3f4156,
};

// The native tile is 64×32. Two extra pixels of paint on each side allow
// nearest-neighbour scaling at fractional zoom without gaps between tiles.
final _soilOutline = Path()
  ..moveTo(-34, 0)
  ..lineTo(0, -17)
  ..lineTo(34, 0)
  ..lineTo(0, 17)
  ..close();

void _ground(_Brush b, String t, int variant) {
  final seed = _hash(variant, t.length, 43);
  final base = _terrainColors[t] ?? _terrainColors['grass']!;
  b.c.save();
  b.c.clipPath(_soilOutline, doAntiAlias: false);
  b.box(-34, -17, 68, 34, base);
  switch (t) {
    case 'road':
    case 'dungeon':
    case 'marble':
      _paving(b, t, base, seed, variant);
    case 'water':
      _waterSurface(b, seed, variant);
    case 'rock':
    case 'ash':
    case 'void':
    case 'hades':
      _basalt(b, t, base, seed, variant);
    default:
      _meadow(b, seed, variant, t == 'forest');
  }
  b.c.restore();
}

/// Stratified positions in the two axes of the projected square. Jitter
/// inside each cell spreads out the marks without dotted, uniform noise.
(int, int) _soilPoint(int i, int k) {
  final u = (i % 4) * 8 - 16 + k % 9;
  final v = (i ~/ 4) * 8 - 16 + (k >> 8) % 9;
  return (u - v, (u + v) ~/ 2);
}

/// Overlapping, broken silhouettes keep large areas of one colour together.
void _wash(_Brush b, int x, int y, int w, int h, int k, int color) {
  final r = w ~/ 2, lean = (k >> 12) % 7 - 3;
  b.polygon([
    x - w,
    y,
    x - r + lean,
    y - h,
    x + r,
    y - h + 1,
    x + w,
    y - 1,
    x + w - 3,
    y + 1,
    x + lean,
    y + h,
    x - r,
    y + h - 1,
  ], color);
  b.box(x - w - 2, y, r + 2, 1, color);
  b.box(x + r - 1, y - h + 1, 1 + k % 5, 1, color);
  b.box(x - r + lean, y + h - 1, r, 1, color);
}

void _meadow(_Brush b, int seed, int variant, bool forest) {
  final tones = forest
      ? const [0x285748, 0x33654c, 0x42794f, 0x508452, 0x678d50]
      : const [0x3b6f50, 0x487951, 0x598751, 0x669052, 0x78984e];
  for (var i = 0; i < 16; i++) {
    final k = _hash(i, 14, seed);
    final (x, y) = _soilPoint(i, k);
    final tone = (k >> 4) % 5;
    _wash(b, x, y, 5 + (k >> 12) % 8, 2 + (k >> 18) % 4, k, tones[tone]);
    b.box(x - 3, y + 1, (k >> 6) % 5 + 2, 1, tones[(tone + 1) % 5]);
  }
  if (variant == 1 || variant == 5 || variant == 7) {
    final x = (seed >> 2) % 27 - 13, y = (seed >> 7) % 13 - 6;
    _wash(b, x, y, 9, 4, seed, forest ? 0x4f6c45 : 0x7e884b);
    _wash(b, x - 1, y, 7, 3, seed, forest ? 0x635d40 : 0x937f4e);
    b.box(x - 3, y, 5, 1, forest ? 0x827151 : 0xad9358);
    if (variant == 1) {
      _shingle(b, x + 3, y - 2, 0xada185, 0x595c48);
      _shingle(b, x - 5, y + 2, 0x918b69, 0x454d3b);
    } else if (variant == 5) {
      b.box(x + 2, y, 4, 2, 0x60603e);
      b.box(x + 2, y, 3, 1, 0xbab577);
      b.box(x - 3, y, 2, 1, 0x6c7144);
    } else {
      b.box(x - 1, y - 1, 4, 1, tones[3]);
      b.box(x - 3, y + 1, 5, 1, tones[4]);
    }
  }
  // Small tufts grouped at the edges of moss, with a sunlit side facing west.
  for (var i = 0; i < 8; i++) {
    final k = _hash(i, 26, seed);
    final (x, y) = _soilPoint(i * 2 + k % 2, k >> 1);
    final h = 2 + (k >> 7) % 3;
    final shade = forest ? 0x244f43 : 0x386844;
    final light = forest ? 0x68914d : 0x87a750;
    if (k % 3 == 0) {
      b.box(x - 3, y, 5, 1, tones[1]);
      b.box(x - 1, y - 1, 3, 1, tones[3]);
      b.box(x + 3, y - 2, 3, 1, tones[4]);
      continue;
    }
    b.box(x - 3, y, 6, 1, tones[0]);
    b.box(x - 1, y - h + 1, 2, h, shade);
    b.stroke(x + 1, y, x + 3, y - 2, shade);
    if (k.isEven) b.stroke(x - 1, y - 1, x - 3, y - 3, tones[4]);
    b.box(x, y - h, 1, h - 1, light);
    b.box(x + 2, y - 2, 2, 1, tones[4]);
    if ((k >> 10) % 4 == 0) {
      b.box(x - 2, y - h + 1, 2, 1, forest ? 0x99b764 : 0xb7c863);
      b.box(x + 4, y + 1, 3, 1, tones[4]);
    }
    if (variant == 3 && i == 4) {
      b.box(x - 2, y - h, 2, 1, forest ? 0xefac52 : 0xf4d37c);
      b.box(x + 3, y - 3, 2, 1, forest ? 0xc16a3c : 0xffedad);
      b.dot(x, y - 1, 0xf8c948);
    }
  }
}

void _shingle(_Brush b, int x, int y, int top, int shadow) {
  b.box(x - 2, y, 5, 2, shadow);
  b.box(x - 2, y - 1, 4, 2, top);
  b.box(x - 1, y - 2, 2, 1, _mix(top, _marble, .5));
}

void _paving(_Brush b, String t, int base, int seed, int variant) {
  final road = t == 'road', marble = t == 'marble';
  final joint = _mix(base, _ink, road ? .29 : .22);
  final sun = marble
      ? 0xffedd0
      : road
      ? 0xe9d7b6
      : 0x8790a4;
  final rows = road ? 4 : 3;
  // Lay each course in alternating lengths, leaving a few chipped corners.
  // Project u and v here so the bevel remains one screen pixel deep.
  int v = -16;
  for (int j = 0; j < rows; j++) {
    final end = j == rows - 1
        ? 16
        : -16 + 32 * (j + 1) ~/ rows + _hash(j, 1, seed) % 3 - 1;
    int u = -16;
    for (int i = 0; u < 16; i++) {
      final k = _hash(i, j, seed);
      var stop = u + (road ? 6 : 10) + (k >> 9) % (road ? 7 : 10);
      if (stop > 12) stop = 16;
      final x = (u + stop - v - end) ~/ 2, y = (u + stop + v + end) ~/ 4;
      final face = k.isEven
          ? _mix(base, sun, .1 + (k % 9) * .018)
          : _mix(base, joint, (k % 13) * .021);
      final chip = road ? k % 3 + 1 : k % 2;
      final p = <int>[];
      void corner(int a, int g) {
        p.add(a - g);
        p.add((a + g) >> 1);
      }

      corner(u, v + chip);
      corner(u + chip, v);
      corner(stop - 1, v);
      corner(stop, v + 1);
      corner(stop, end - chip);
      corner(stop - chip, end);
      corner(u + 1, end);
      corner(u, end - 1);
      b.polygon(p, joint);
      // Inset the south-facing edges. A uniform translation would paint
      // over the joint of the preceding stone and leave a dotted seam.
      for (int n in const [9, 11, 13, 15]) {
        p[n]--;
      }
      if (chip > 1) {
        p[7]--;
        p[1]--;
      }
      b.polygon(p, face);
      final glint = _mix(face, sun, .46);
      b.stroke(p[0], p[1], p[0] - 2 - k % 3, p[1] + 2, glint);
      if (marble && (k >> 4) % 3 == 0) {
        b.stroke(x - 4, y + 1, x - 1, y - 1, _mix(face, joint, .4));
        b.stroke(x - 1, y - 1, x + 3, y - 1, _mix(face, joint, .25));
        b.stroke(x + 3, y - 1, x + 5, y - 2, glint);
      }
      if (k % 4 == 0) {
        b.box(x - 2, y - 1, 3, 1, _mix(face, joint, .5));
        b.box(x, y - 2, 3, 1, glint);
      }
      if (road && k % 6 == 0) {
        _wash(b, p[0], p[1], 4, 2, k, 0x717441);
        b.box(p[0] - 2, p[1] - 1, 3, 1, 0xa1a45b);
        b.box(p[0] + 2, p[1], 2, 1, 0xb8b864);
      }
      u = stop;
    }
    v = end;
  }
  if (marble && variant == 2) {
    // Four palmettes in aged bronze and a small central tessera.
    for (final sx in [-1, 1]) {
      for (final sy in [-1, 1]) {
        b.polygon([sx * 2, 0, sx * 9, sy * 4, sx * 7, sy, sx * 4, 0], 0xb08952);
        b.stroke(sx * 5, sy * 2, sx * 8, sy * 3, 0xffe0a0);
        b.stroke(sx * 3, sy * 4, sx * 10, sy * 2, 0xc19b61);
      }
    }
    b.oval(0, 0, 5, 3, 0x977550);
    b.oval(0, 0, 4, 2, 0xf7d792);
    b.oval(0, 0, 2, 1, 0x918271);
  } else if (variant.isEven) {
    _split(b, seed, _mix(joint, _ink, .15), _mix(base, sun, .6));
  }
}

void _split(_Brush b, int seed, int shadow, int light) {
  final x = (seed >> 5) % 18 - 9, y = (seed >> 11) % 9 - 4;
  final d = seed.isEven ? 1 : -1;
  b.stroke(x - 8, y - d * 4, x - 3, y - d, shadow);
  b.stroke(x - 3, y - d, x, y - d, shadow);
  b.stroke(x, y - d, x + 3, y + d * 2, shadow);
  b.stroke(x + 3, y + d * 2, x + 9, y + d * 3, shadow);
  b.stroke(x + 1, y, x + 5, y - d * 2, shadow);
  b.box(x - 2, y - d + 1, 3, 1, light);
  b.box(x + 3, y + d * 2 + 1, 3, 1, light);
}

void _waterSurface(_Brush b, int seed, int variant) {
  const water = [0x155f83, 0x196988, 0x137f96, 0x188ca0, 0x209da8];
  for (var i = 0; i < 16; i++) {
    final k = _hash(i, 94, seed);
    final (x, y) = _soilPoint(i, k);
    _wash(b, x, y, 6 + (k >> 5) % 9, 2 + (k >> 11) % 3, k, water[(k >> 6) % 5]);
    if (k % 4 == 0) {
      b.box(x - 4, y, 7, 1, 0x4ab9c0);
      b.box(x + 3, y - 1, 3, 1, 0x3398ae);
    }
  }
  if (variant == 0 || variant == 4) {
    final y = variant == 0 ? -6 : 7;
    b.box(-3, y, 8, 1, 0x77d5ce);
    b.box(5, y - 1, 2, 1, 0xc5f3dd);
  }
}

void _basalt(_Brush b, String t, int base, int seed, int variant) {
  final deep = _mix(base, _ink, .52);
  final vein = switch (t) {
    'ash' => 0xff692b,
    'hades' => 0x39eacb,
    'void' => 0xd66cf4,
    _ => 0xaaa78c,
  };
  final sheen = _mix(base, vein, .21);
  for (var i = 0; i < 16; i++) {
    final k = _hash(i, 35, seed);
    final (x, y) = _soilPoint(i, k);
    final w = (t == 'hades' ? 8 : 5) + (k >> 7) % 6, h = 2 + (k >> 13) % 4;
    if (t == 'hades' && k % 3 != 0) {
      // Low mist creeps over the stones of the underworld.
      _wash(b, x, y, w, h, k, _mix(base, deep, (k % 5) * .11));
      b.box(x - 5, y + 1, 8, 1, _mix(base, sheen, .52));
      continue;
    }
    b.polygon([
      x - w,
      y,
      x - 2,
      y - h,
      x + w,
      y - 1,
      x + w - 2,
      y + 2,
      x,
      y + h,
    ], _mix(base, deep, .2 + (k % 4) * .1));
    b.polygon([
      x - w,
      y - 1,
      x - 2,
      y - h - 1,
      x + w,
      y - 2,
      x,
      y + 2,
    ], _mix(base, sheen, (k % 6) * .1));
    if (t == 'void' && k.isOdd) {
      b.stroke(x - 2, y - h, x + 3, y - h + 2, sheen);
      b.box(x - 2, y - h, 2, 1, _mix(base, vein, .42));
    } else {
      b.box(x - 3, y - h, 4, 1, sheen);
    }
  }
  if (variant.isOdd) _split(b, seed, deep, sheen);
  if (t == 'rock' || (variant != 1 && variant != 4)) return;
  final d = variant == 1 ? 1 : -1;
  final line = switch (t) {
    'hades' => const [-14, 1, -7, 0, -3, 1, 3, -2, 8, -3, 14, -2, 17, -3],
    'void' => const [-13, 8, -5, 3, -6, -1, 2, 0, 9, -5, 8, -8],
    _ => const [-20, 4, -11, 1, -7, 3, 2, -2, 7, -1, 12, -4, 19, -4],
  };
  final hot = variant == 1 ? vein : _mix(base, vein, .61);
  for (var i = 0; i < line.length - 2; i += 2) {
    final a = line[i],
        c = d * line[i + 1],
        x = line[i + 2],
        y = d * line[i + 3];
    b.stroke(a - 1, c - 1, x - 1, y - 1, deep, 3);
    b.stroke(a, c, x, y, _mix(base, hot, .47), 2);
    b.stroke(a, c, x, y, hot);
    if (i == 4) {
      b.stroke(a, c, a + 3, c + 4 * d, _mix(hot, base, .55));
      b.box(x - 1, y, 2, 1, _mix(hot, _marble, .6));
    }
  }
}

void _mist(_Brush b, int variant) {
  const fog = [0x10192e, 0x131c31, 0x151f37, 0x18243f, 0x1c2846];
  b.c.save();
  b.c.clipPath(_soilOutline, doAntiAlias: false);
  b.box(-34, -17, 68, 34, fog[1]);
  for (var i = 0; i < 12; i++) {
    final k = _hash(i, variant, 49);
    final (x, y) = _soilPoint(i + k % 4, k);
    _wash(b, x, y, 9 + (k >> 7) % 12, 2 + (k >> 13) % 3, k, fog[(k >> 5) % 5]);
  }
  b.c.restore();
}
