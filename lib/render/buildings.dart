part of 'scene.dart';

/// Axonometric primitives share the same 2:1 projection as the terrain.
void _base(_Brush b, int x, int y, int width, int height, int color) {
  final d = width ~/ 2;
  final shade = _mix(color, _ink, .51);
  b.polygon([
    x - width,
    y - height,
    x,
    y - height + d,
    x,
    y + d,
    x - width,
    y,
  ], _mix(color, _ink, .26));
  b.polygon([
    x + width,
    y - height,
    x,
    y - height + d,
    x,
    y + d,
    x + width,
    y,
  ], shade);
  b.polygon([
    x - width,
    y - height,
    x,
    y - height + d,
    x + width,
    y - height,
    x,
    y - height - d,
  ], color);
  b.stroke(
    x - width,
    y - height,
    x,
    y - height + d,
    _mix(color, 0xffffff, .24),
  );
  b.stroke(x, y - height + d, x + width, y - height, _mix(color, _ink, .14));
  b.stroke(x - width, y, x, y + d, _mix(shade, _ink, .56));
  b.stroke(x, y + d, x + width, y, _mix(shade, _ink, .56));
}

void _flame(_Brush b, int x, int y, int size, int palette, int frame) {
  final color = palette < 0
      ? _violet
      : palette > 0
      ? 0xffdf6e
      : 0xff982f;
  final core = palette < 0 ? 0xffc0ff : 0xffdb3c;
  final r = size ~/ 3;
  final o = [0, 2, 3, 1, 0, -2, -3, -1][frame % 8];
  b.oval(x, y - r, r, r, color);
  b.polygon([
    x - r,
    y - r,
    x - r - 1,
    y - 2 * r + o,
    x - r ~/ 2,
    y - r * 3 ~/ 2,
    x + o,
    y - 3 * r,
    x - o,
    y - 4 * r,
    x + r ~/ 2,
    y - 2 * r,
    x + r,
    y - 2 * r + o,
    x + r,
    y - r,
  ], color);
  b.oval(x, y - r, r * 2 ~/ 3, r, core);
  b.polygon([
    x - r ~/ 2,
    y - r,
    x - o,
    y - 2 * r + o,
    x + 1,
    y - 3 * r - o,
    x + 2,
    y - r,
  ], core);
  b.oval(x, y - r ~/ 2, r ~/ 2, r ~/ 2, 0xfffece);
  b.stroke(x, y - r ~/ 2, x + o ~/ 2, y - r * 2, 0xfffece);
  for (var i = 0; i < 6; i++) {
    final k = _hash(i, frame);
    b.box(
      x + k % (r * 3) - r * 3 ~/ 2,
      y - r * 2 - (k >> 6) % (r * 3),
      1,
      2,
      i.isOdd ? core : _spark,
    );
  }
}

void _altar(_Brush b, int tier, int f, _Livery style) {
  final body = tier < 0 ? 0x524977 : style.stone;
  final accent = tier < 0
      ? _violet
      : tier > 0
      ? _gold
      : style.metal;
  _base(b, 0, 0, 37, 4, body);
  _base(b, 0, -4, 31, 4, style == _Livery.original ? body : style.dye);
  _base(b, 0, -8, 25, 4, body);
  _base(b, 0, -12, 19, 16, body);
  for (var s = 0; s < 2; s++) {
    b.flip(s == 1, () {
      b.stroke(2, -17, 4, -14, _ink);
      b.stroke(4, -14, 2, -9, _slate);
      b.stroke(2, -9, 6, -8, _slate);
      for (var i = 0; i < 4; i++) b.oval(6 + i * 3, -9 - i * 3, 2, 1, accent);
      b.stroke(4, -8, 16, -17, _bronze);
      b.box(22, -16, 3, 19, _bronze);
      b.box(20, -17, 7, 3, accent);
      _flame(b, 23, -17, 6, tier, f);
    });
  }
  _base(b, 0, -28, 22, 3, accent);
  _base(b, 0, -31, 24, 4, body);
  b.oval(0, -35, 18, 8, 0x6d3b34);
  b.oval(0, -38, 19, 7, accent);
  b.oval(0, -39, 16, 5, _ink);
  b.oval(0, -39, 15, 4, accent);
  _flame(b, 0, -39, 24, tier, f);
  if (style != _Livery.original) {
    style.pennant(b, 0, -17, large: true);
    for (final side in [false, true]) {
      b.flip(side, () {
        b.stroke(7, 8, 28, -2, style.metal);
        b.stroke(13, 8, 30, 0, style.shade);
        b.box(22, -12, 3, 10, style.dye);
        b.gem(23, -10, 2, style.metal);
      });
    }
  }
}

void _wall(_Brush b, bool gate, int level, int tier, bool open) {
  final stone = level >= 2;
  final color = level >= 4 ? (tier < 0 ? _violet : _gold) : 0xe6a455;
  if (stone) {
    final block = tier < 0 ? 0x71628a : 0xc5bdae;
    for (var i = 0; i < 4; i++) {
      _base(b, 0, -8 * i, 28, 8, block);
      for (final side in [true, false])
        b.flip(side, () {
          for (var j = 2; j < 26; j += 12) {
            final x = j + 4 * (i % 2);
            b.box(x, 14 - (x ~/ 2) - 8 * (i + 1), 1, 8, _slate);
          }
        });
    }
    _base(b, 0, -32, 29, 3, color);
    for (final p in [(-19, 0), (0, 9), (19, 0), (0, -9)])
      _base(b, p.$1, p.$2 - 35, 8, 7, block);
  } else {
    for (var i = 0; i < 7; i++) {
      final x = -21 + i * 7, y = i * 3 - 10;
      b.polygon([
        x - 4,
        y,
        x - 4,
        y - 24,
        x,
        y - 33,
        x + 4,
        y - 24,
        x + 4,
        y,
      ], 0x563639);
      b.box(x - 3, y - 24, 4, 24, 0xa26740);
      b.box(x - 3, y - 24, 2, 24, 0xe8a959);
      b.polygon([x - 3, y - 25, x, y - 32, x + 2, y - 25], 0xedd19a);
    }
    for (final h in [-15, -30]) {
      b.stroke(-25, h, 21, h + 20, 0x4d3532, 4);
      b.stroke(-25, h, 21, h + 20, 0xa26944, 2);
      for (final i in [0, 3, 6]) b.dot(-21 + i * 7, h + i * 3 + 2, _gold);
    }
  }
  if (gate) {
    b.box(-13, -20, 26, 26, _ink);
    b.oval(0, -21, 13, 9, _ink);
    if (!open) {
      for (var i = -10; i <= 10; i += 5) b.box(i, -24, 4, 29, 0x965835);
      b.box(-12, -16, 23, 2, color);
      b.box(-12, -2, 23, 2, color);
      b.gem(0, -15, 4, _gold);
    } else {
      b.polygon([-13, 6, 0, -1, 13, 6, 0, 12], 0xd9b486);
    }
    for (final v in [-14, 14]) {
      b.box(v - 2, -27, 4, 34, _bronze);
      b.box(v - 1, -27, 2, 34, color);
    }
  }
}

void _tower(
  _Brush b,
  String type,
  int level,
  int tier,
  int frame,
  _Livery style,
) {
  final tone = switch (type) {
    'void' => _violet,
    'poison' => 0xbad849,
    'divine' => _gold,
    _ => tier < 0 ? _violet : _gold,
  };
  final magic = type != 'archer';
  final wood = level == 1;
  final height = 31 + 3 * level;
  final marble = tier < 0 ? 0x776496 : style.stone;
  _base(b, 0, 0, 20, 4, wood ? 0xc68a4f : marble);
  if (wood) {
    for (final x in [-14, 0, 14]) {
      b.box(x - 3, -height, 6, height - 5, _ink);
      b.box(x - 2, -height, 4, height - 5, 0x8b5633);
      b.box(x - 2, -height, 1, height - 5, 0xe1a565);
    }
    for (final flip in [true, false])
      b.flip(flip, () {
        b.stroke(1, -27, 14, -9, 0x5d3d30, 4);
        b.stroke(1, -27, 14, -9, 0xbf7641, 2);
        b.stroke(0, -6, 14, -31, 0x754933, 3);
        b.stroke(0, -6, 14, -31, 0xe0a357);
      });
  } else {
    _base(b, 0, -4, 16, height - 4, marble);
    for (final x in [-15, -1, 14]) {
      b.box(x - 2, -height, 4, height - 7, _slate);
      b.box(x - 2, -height, 2, height - 7, marble);
      b.box(x - 2, -12, 4, 3, tone);
    }
    for (var k = 0; k < level; k++) {
      b.stroke(-14, -8 - k * 7, 0, -1 - k * 7, _ash);
      b.stroke(0, -1 - k * 7, 14, -8 - k * 7, _slate);
    }
  }
  // A blue swallowtail with an embroidered diamond.
  b.polygon([
    -6,
    4 - height,
    7,
    4 - height,
    7,
    26 - height,
    0,
    22 - height,
    -6,
    26 - height,
  ], _ink);
  b.polygon([
    -5,
    4 - height,
    6,
    4 - height,
    6,
    24 - height,
    0,
    20 - height,
    -5,
    24 - height,
  ], tier < 0 ? 0x572b84 : style.dye);
  b.gem(0, 15 - height, 4, tone);
  b.gem(0, 15 - height, 2, _ink);
  _base(b, 0, -height, 23, 5, wood ? 0xbf8055 : marble);
  _base(b, 0, -height - 5, 23, 2, tone);
  final y = -height - 7;
  if (magic) {
    for (final x in [-16, 16]) {
      b.polygon([x - 4, y, x - 1, y - 23, x + 3, y - 9, x + 5, y], marble);
      b.gem(x, y - 7, 3, tone);
    }
    final v = y - 14 + (math.sin(frame * math.pi / 4) * 2).round();
    b.polygon([0, v - 16, 9, v, 0, v + 13, -9, v], _mix(tone, _ink, .3));
    b.polygon([0, v - 16, 0, v + 13, -9, v], tone);
    b.polygon([0, v - 15, 7, v, -6, v], _mix(tone, 0xffffff, .45));
    b.stroke(0, v - 14, 0, v + 10, _spark);
    b.star(0, v, 4, 0xffffff);
    b.oval(0, y, 9, 4, tone);
    b.oval(0, y, 6, 2, _ink);
  } else {
    for (final x in [-15, 15]) {
      b.box(x - 2, y - 18, 5, 20, wood ? 0x794637 : _ash);
      b.box(x - 2, y - 17, 2, 18, wood ? 0xd09254 : _marble);
    }
    b.box(-5, y - 12, 8, 13, _azure);
    b.oval(0, y - 12, 4, 4, _ink);
    b.box(-1, y - 13, 5, 4, 0xeeaf74);
    b.box(1, y - 12, 2, 1, _ink);
    b.stroke(3, y - 6, 10, y - 9, _gold, 2);
    b.stroke(7, y - 14, 11, y - 8, _gold);
    b.stroke(11, y - 8, 7, y - 2, _gold);
    b.polygon([-24, y - 18, 0, y - 33, 24, y - 18, 0, y - 11], 0x5b3831);
    final custom = style != _Livery.original;
    b.polygon(
      [-23, y - 19, 0, y - 34, 1, y - 14],
      custom
          ? style.dye
          : wood
          ? 0xe0994e
          : _gold,
    );
    b.polygon(
      [0, y - 34, 23, y - 19, 1, y - 14],
      custom
          ? style.shade
          : wood
          ? 0x905032
          : _bronze,
    );
    for (var i = 1; i <= 4; i++) {
      b.stroke(-i * 5, y - 20 + i, 0, y - 33, 0xb76638);
      b.stroke(i * 5, y - 20 + i, 0, y - 33, 0x663a31);
    }
    b.gem(0, y - 34, 3, tone);
  }
  if (style != _Livery.original) style.pennant(b, 0, 6 - height, large: true);
}

void _building(
  _Brush b,
  String kind,
  int level,
  int tier,
  int frame,
  bool open,
  _Livery style,
) {
  final color = tier < 0 ? _violet : style.metal;
  final custom = style != _Livery.original;
  switch (kind) {
    case 'altar':
      _altar(b, tier, frame, style);
    case 'gate':
    case 'wall':
      _wall(b, kind == 'gate', level, tier, open);
      if (custom && !open) style.pennant(b, 0, level == 1 ? -20 : -25);
    case 'catapult':
      _base(b, 0, -4, 22, 6, 0x925c37);
      for (final x in [-15, 7]) {
        b.oval(x, 0, 8, 8, _ink);
        b.oval(x, 0, 6, 6, 0xad743e);
        b.oval(x, 0, 4, 4, 0x533537);
        b.box(x - 1, -5, 2, 10, _bronze);
        b.box(x - 5, -1, 10, 2, _bronze);
        b.gem(x, 0, 2, color);
      }
      b.stroke(-8, -9, 1, -28, _ink, 6);
      b.stroke(-8, -9, 1, -28, 0xc08650, 4);
      b.stroke(-18, -37, 15, -10, 0x513332, 6);
      b.stroke(-18, -37, 15, -10, 0xe1a95d, 3);
      b.oval(-15, -37, 9, 6, 0xa76a3e);
      b.oval(-14, -41, 7, 6, _slate);
      b.oval(-16, -43, 4, 3, _ash);
      b.gem(2, -21, 5, color);
      if (custom) style.pennant(b, -8, -22);
    case 'spikes':
    case 'gas':
    case 'frost':
    case 'bomb':
      _base(b, 0, 0, 22, 3, custom ? style.dye : 0x614b42);
      final c = switch (kind) {
        'frost' => 0x61dffc,
        'gas' => 0x93db3c,
        'bomb' => 0xe87431,
        _ => _marble,
      };
      for (final pos in [(-13, 0), (0, 6), (13, 0), (0, -6)]) {
        final (x, y) = pos;
        b.gem(x, y - 3, 3, c);
        if (kind == 'spikes')
          b.polygon([x - 3, y - 3, x, y - 18, x + 3, y - 3], c);
      }
      if (kind == 'bomb') {
        b.oval(0, -8, 8, 8, _ink);
        b.stroke(1, -15, 5, -19, _bronze, 2);
        b.star(5, -20, 3, _gold);
      } else if (kind != 'spikes') {
        b.gem(0, -7, 7, c);
        b.gem(0, -7, 4, _ink);
      }
    case 'prism':
      _base(b, 0, 0, 27, 4, style.stone);
      _base(b, 0, -4, 22, 5, style.shade);
      _base(b, 0, -9, 16, 3, color);
      final gem = tier < 0 ? _violet : 0x71deff;
      for (final x in [-17, 17]) {
        b.box(x - 2, -26, 5, 19, style.stone);
        b.box(x - 3, -28, 7, 3, color);
        b.gem(x, -30, 4, gem);
      }
      final lift = [0, 1, 2, 2, 1, 0, -1, -1][frame % 8];
      b.gem(0, -26 - lift, 10 + level, style.shade);
      b.gem(0, -26 - lift, 8 + level, gem);
      b.gem(-2, -29 - lift, 4, 0xfffdf5);
      b.star(6, -35 - lift, frame % 3 + 1, _spark);
      if (custom) style.seal(b, 0, -8);
    case 'garden':
      _base(b, 0, 0, 27, 4, custom ? style.dye : 0x754229);
      for (var j = 0; j < 3; j++)
        for (var i = 0; i < 3; i++) {
          final x = (i - j) * 8, y = (i + j) * 4 - 11;
          b.oval(x - 3, y - 3, 4, 3, 0x88af3b);
          b.oval(x + 2, y - 1, 4, 3, 0x366435);
          b.box(x - 1, y - 7, 3, 5, 0xd66769);
          b.dot(x, y - 8, _spark);
        }
    case 'mine':
    case 'sawmill':
    case 'quarry':
      _base(b, 0, 0, 28, 4, _ash);
      b.box(-20, -29, 40, 28, 0x57393a);
      for (final x in [-20, -4, 15]) {
        b.box(x, -28, 4, 31, 0xba865b);
        b.box(x, -28, 2, 31, 0xe4b86f);
      }
      b.polygon([
        -27,
        -23,
        -13,
        -42,
        12,
        -42,
        27,
        -25,
        0,
        -20,
      ], custom ? style.shade : 0x733636);
      b.polygon([
        -27,
        -25,
        -13,
        -43,
        12,
        -43,
        -2,
        -25,
      ], custom ? style.dye : 0xc67042);
      for (var i = 0; i < 6; i++)
        b.box(-15 - i * 2, -43 + i * 3, 27, 1, custom ? style.metal : 0xf2a458);
      b.box(-18, -24, 34, 3, style.shade);
      if (custom) style.pennant(b, -17, -28);
      if (kind == 'sawmill') {
        for (var i = 0; i < 9; i++) {
          final a = i * math.pi * 2 / 9;
          b.box(
            6 + (math.cos(a) * 9).round(),
            -11 + (math.sin(a) * 9).round(),
            4,
            4,
            _ash,
          );
        }
        b.oval(8, -9, 10, 10, _marble);
        b.gem(8, -9, 4, _slate);
        for (final pos in [(-18, 0), (-10, 1), (-14, -6)]) {
          final (x, y) = pos;
          b.oval(x, y, 5, 5, 0x7a4b38);
          b.oval(x, y, 3, 3, 0xffc663);
          b.dot(x, y, _bronze);
        }
      } else {
        for (final x in [-10, 8]) {
          b.gem(x, -12, 6, kind == 'mine' ? 0xf28d4b : _ash);
          b.gem(x, -13, 3, _spark);
        }
        b.stroke(-5, -3, 7, -21, _bronze, 3);
        b.stroke(0, -23, 15, -16, _slate, 3);
      }
    default:
      _tower(b, kind, level, tier, frame, style);
  }
}
