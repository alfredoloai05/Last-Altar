part of 'scene.dart';

void _wing(_Brush b, int x, int y, int tone, int frame) {
  final up = [-9, -13, -8, 6, 12, 8, 4, 0][frame];
  for (var i = 0; i < 6; i++) {
    final xx = x - 26 + 2 * i, yy = y + up - 9 + 3 * i;
    b.polygon([
      x,
      y - 5,
      x - 12,
      y + up - 8,
      xx,
      yy,
      xx + 6,
      yy + 5,
      x,
      y + 6,
    ], _ink);
    b.polygon([
      x,
      y - 4,
      x - 12,
      y + up - 7,
      xx + 2,
      yy + 1,
      xx + 7,
      yy + 4,
      x,
      y + 5,
    ], _mix(tone, _ink, i * .11));
    b.stroke(x - 2, y + i - 3, xx + 4, yy + 1, _mix(tone, _marble, .28));
  }
}

void _animal(_Brush b, String kind, int frame, int stage) {
  final bird = kind == 'phoenix' || kind == 'eagle';
  final horse = kind == 'horse';
  final lion = kind == 'lion';
  final color = switch (kind) {
    'eagle' => _marble,
    'phoenix' => 0xff9f31,
    'lion' => 0xe19049,
    'wolf' => 0x94a6bd,
    'horse' => 0xb97646,
    'runner' => 0x67405b,
    _ => 0x574567,
  };
  final tone = stage.abs() >= 2
      ? _mix(color, stage < 0 ? _violet : _gold, .55)
      : color;
  final shade = _mix(tone, _ink, .48);
  final eye = stage < 0
      ? _violet
      : kind == 'runner'
      ? 0xff633f
      : _gold;
  final leg = [0, 2, 3, 1, 0, -2, -3, -1][frame];
  if (bird) {
    b.polygon([-12, -12, 0, -18, 4, -11, -14, -5, -11, -10, -20, -6], shade);
    _wing(b, 0, -16, tone, frame);
    b.flip(true, () => _wing(b, 0, -15, tone, frame));
    b.oval(0, -15, 7, 5, _ink);
    b.oval(0, -16, 6, 4, shade);
    b.box(2, -22, 8, 9, tone);
    b.box(6, -20, 3, 2, _ink);
    b.polygon([9, -18, 14, -16, 11, -13, 10, -15, 7, -16], _gold);
    return;
  }
  final y = horse ? -15 : -11;
  for (var i = 0; i < 4; i++) {
    final x = i.isEven ? -9 : 8;
    final s = i < 2 ? leg : -leg;
    final fy = i < 2 ? -1 : 2;
    b.stroke(x, y, x + s, fy - 4, _ink, 4);
    b.stroke(x + 1, y, x + s + 1, fy - 3, i < 2 ? shade : tone, 2);
    b.box(x + s, fy - 2, 5, 2, _ink);
  }
  b.stroke(-11, y, -19, y + 3, _ink, 4);
  b.stroke(-19, y + 3, -24, y - 4 + leg, _ink, 4);
  b.stroke(-11, y, -19, y + 3, shade, 2);
  b.stroke(-19, y + 3, -24, y - 4 + leg, tone, 2);
  b.oval(0, y, 15, 7, _ink);
  b.oval(0, y - 1, 14, 5, shade);
  b.oval(0, y - 3, 13, 3, tone);
  if (horse) {
    b.stroke(8, y - 3, 12, y - 15, _ink, 7);
    b.stroke(9, y - 3, 13, y - 15, tone, 5);
    b.box(-7, y - 5, 15, 6, _azure);
    b.box(-7, y + 1, 15, 2, _gold);
  }
  if (lion) b.oval(11, y - 4, 10, 10, 0x85432c);
  void head(int x, int h) {
    b.polygon([
      x - 6,
      h - 9,
      x - 1,
      h - 6,
      x + 5,
      h - 8,
      x + 6,
      h - 1,
      x + 10,
      h,
      x + 8,
      h + 5,
      x + 1,
      h + 6,
      x - 6,
      h + 1,
    ], _ink);
    b.polygon([
      x - 5,
      h - 8,
      x - 1,
      h - 4,
      x + 4,
      h - 6,
      x + 5,
      h - 1,
      x + 8,
      h + 1,
      x + 7,
      h + 3,
      x,
      h + 4,
      x - 4,
      h + 1,
    ], tone);
    b.box(x + 1, h - 2, 5, 2, _ink);
    b.dot(x + 3, h - 2, eye);
    b.box(x + 7, h + 1, 3, 2, _ink);
    b.box(x + 2, h + 3, 6, 1, _marble);
    b.stroke(x - 4, h, x - 3, h + 6, eye);
  }

  if (kind == 'cerberus') {
    head(6, y - 11);
    head(17, y - 8);
  }
  head(horse ? 16 : 12, horse ? y - 13 : y - 4);
}

void _golem(_Brush b, String kind, int frame, bool angry) {
  final titan = kind == 'titan';
  final horn = kind == 'minotaur' || kind == 'ram';
  final tone = titan
      ? 0x9985ad
      : horn
      ? 0x854e38
      : 0x9e9390;
  final accent = angry
      ? 0xff482c
      : titan
      ? _violet
      : _gold;
  final dark = _mix(tone, _ink, .49);
  final edge = _mix(tone, _marble, .52);
  final step = [0, 1, 2, 1, 0, -1, -2, -1][frame];
  for (final m in [false, true])
    b.flip(m, () {
      final x = 8 + (m ? step : -step);
      b.polygon([
        2,
        -20,
        14,
        -20,
        x + 4,
        -10,
        x + 5,
        -4,
        x + 8,
        0,
        x - 6,
        0,
        x - 6,
        -10,
      ], _ink);
      b.box(x - 4, -16, 7, 10, dark);
      b.box(x - 4, -9, 9, 7, tone);
      b.box(x - 4, -10, 9, 2, accent);
      b.box(x, -3, 6, 2, edge);
    });
  b.polygon([-15, -33, -7, -41, 10, -41, 19, -35, 10, -16, -7, -16], _ink);
  b.polygon([-15, -35, 15, -36, 9, -18, -6, -18], tone);
  b.polygon([-13, -33, 4, -29, 11, -32, 8, -18, -7, -18], dark);
  b.box(-11, -20, 22, 3, accent);
  b.gem(1, -19, 4, _ink);
  b.gem(2, -27, 6, _ink);
  b.gem(2, -27, 4, accent);
  b.gem(2, -27, 2, _spark);
  for (final m in [true, false])
    b.flip(m, () {
      final y = -34 + (m ? step : -step);
      final raised = m && titan;
      final h = raised ? -50 : y + 15;
      b.oval(-14, y, 9, 10, _ink);
      b.oval(-14, y - 1, 8, 8, tone);
      b.box(-20, y - 7, 11, 3, edge);
      b.stroke(-16, y + 5, -22, h, dark, 6);
      b.box(-24, h - 4, 12, 13, _ink);
      b.box(-23, h - 3, 10, 9, tone);
      for (var i = 0; i < 3; i++) b.box(-23 + i * 4, h + 1, 2, 6, dark);
      b.stroke(-21, y - 3, -16, y + 1, accent);
      b.stroke(-16, y + 1, -13, y - 4, accent);
      b.stroke(-13, y + 2, -6, y + 7, accent);
    });
  b.oval(1, -42, 10, 10, _ink);
  b.oval(1, -43, 9, 8, dark);
  b.box(-6, -48, 15, 11, tone);
  b.box(-4, -44, 13, 3, _ink);
  b.box(-3, -43, 4, 2, accent);
  b.box(5, -43, 4, 2, accent);
  b.stroke(-2, -46, 2, -44, dark);
  b.box(2, -43, 2, 5, edge);
  if (horn) {
    for (final m in [true, false])
      b.flip(m, () {
        b.polygon([-6, -44, -14, -47, -17, -58, -11, -51, -6, -51], _marble);
        b.stroke(-14, -47, -7, -46, 0xc59867, 2);
      });
    b.oval(5, -37, 7, 4, 0xc0875e);
    b.box(3, -38, 2, 2, _ink);
    b.box(8, -38, 2, 2, _ink);
    b.gem(5, -34, 2, _gold);
  } else if (titan) {
    for (var i = 0; i < 7; i++) {
      b.oval(-7 + i * 2, -37, 3, 6 + i % 3, dark);
      b.stroke(-8 + i * 2, -38, -6 + i * 2, -33 + i % 3, edge);
      b.oval(-8 + i * 2, -49, 4, 4, dark);
    }
    for (final m in [true, false])
      b.flip(m, () {
        for (var i = 0; i < 4; i++) b.oval(-i * 3, -46 - i, 2, 2, _gold);
        b.polygon([-9, -48, -8, -53, -16, -59], _gold);
      });
    b.box(0, -37, 6, 2, _ink);
    b.box(2, -37, 4, 1, _marble);
  }
}

void _hydra(_Brush b, int frame, bool medusa) {
  final tone = medusa ? 0x66af9a : 0x77519e;
  for (var i = 0; i < 5; i++) {
    b.oval(i % 2 * 6 - 3, -4 - 3 * i, 18 - i * 2, 7, _ink);
    b.oval(i % 2 * 6 - 3, -5 - 3 * i, 17 - i * 2, 5, tone);
    b.stroke(-9 + i * 3, -6 - i * 3, -3 + i, -7 - i * 3, _gold, 2);
  }
  for (var i = -1; i <= 1; i++) {
    final x = i * 16 + (math.sin(i + frame * math.pi / 4) * 2).round(),
        y = -42 + i.abs() * 9;
    b.stroke(i * 3, -20, x - 5, y + 4, _ink, 9);
    b.stroke(i * 3 + 1, -19, x - 4, y + 5, tone, 6);
    b.stroke(i * 3 + 2, -18, x - 4, y + 6, _gold);
    b.oval(x, y, 8, 7, _ink);
    b.oval(x, y - 1, 7, 5, tone);
    b.polygon([x - 7, y, x + 10, y, x + 7, y + 5, x - 2, y + 5], 0x932e51);
    b.box(x, y - 3, 4, 2, _gold);
    b.box(x + 1, y - 3, 1, 2, _ink);
    b.box(x + 5, y, 1, 3, _marble);
    b.box(x + 1, y, 1, 3, _marble);
    b.stroke(x - 3, y - 4, x - 7, y - 11, _gold, 2);
  }
  if (medusa) {
    b.oval(1, -39, 7, 7, _marble);
    b.box(-5, -40, 13, 2, _ink);
    b.gem(0, -46, 4, _gold);
    b.box(-3, -40, 2, 2, 0x4eeebf);
    b.box(3, -40, 2, 2, 0x4eeebf);
  }
}

void _unitSprite(_Brush b, String kind, int frame, bool furious, int stage) {
  final step = [0, 2, 3, 2, 0, -2, -3, -2][frame];
  switch (kind) {
    case 'abyss':
      _abyss(b, frame, furious);
    case 'wolf':
    case 'eagle':
    case 'lion':
    case 'cerberus':
    case 'phoenix':
    case 'runner':
      _animal(b, kind, frame, stage);
    case 'golem':
    case 'titan':
    case 'ram':
    case 'minotaur':
      _golem(b, kind, frame, furious);
    case 'hydra':
    case 'medusa':
      _hydra(b, frame, kind == 'medusa');
    case 'harpy':
      for (final m in [false, true])
        b.flip(m, () {
          _wing(b, -3, -23, 0x925471, frame);
          b.stroke(-1, -16, -6, -9, _gold, 2);
          b.stroke(-6, -9, -10, -8, _bronze);
        });
      b.oval(0, -20, 6, 8, 0x542d52);
      b.oval(1, -29, 7, 7, _ink);
      b.oval(3, -28, 5, 5, 0xe2a579);
      b.box(3, -30, 3, 2, 0xbf2342);
      b.box(5, -27, 3, 1, _ink);
      b.polygon([-7, -27, -17, -24, -7, -34, 4, -36], 0x582849);
    case 'healer':
    case 'warlock':
    case 'summoner':
    case 'hades':
      final tone = switch (kind) {
        'healer' => 0x42d8b2,
        'warlock' => 0xc03d4b,
        'hades' => 0xcc64f3,
        _ => 0x994eae,
      };
      final dim = _mix(tone, _ink, .65);
      b.polygon([
        -11,
        0,
        -6,
        -22,
        -10,
        -30,
        0,
        -41,
        10,
        -29,
        6,
        -19,
        13,
        0,
      ], _ink);
      b.polygon([-9, -2, -5, -17, -2, -22, 4, -21, 10, -4], dim);
      b.polygon([-8, -23, -8, -31, 0, -40, 9, -29, 7, -22], tone);
      b.oval(2, -28, 6, 6, _ink);
      b.box(0, -30, 2, 2, _spark);
      b.box(4, -30, 2, 2, _spark);
      b.stroke(-5, -21, -10, -3, tone, 2);
      b.stroke(2, -20, 5, -3, _gold);
      b.stroke(-7, -5, 8, -6, _gold);
      b.gem(0, -21, 3, _gold);
      b.stroke(12, -1, 12, -31, _bronze, 2);
      b.stroke(6, -17, 12, -15, _ash, 3);
      b.gem(13, -32, 6, _gold);
      b.gem(13, -32, 4, _ink);
      b.gem(13, -32, 3, tone);
      if (kind == 'hades') {
        for (var i = 0; i < 5; i++)
          b.stroke(-8 + i * 4, -32, -10 + i * 5, -43 - i % 2 * 3, _gold, 2);
        b.gem(0, -35, 4, tone);
      }
    default:
      final sneak = kind == 'sapper';
      final bone = sneak ? 0x887899 : _marble;
      for (final m in [false, true]) {
        final x = m ? 3 : -4, dx = m ? step : -step;
        b.stroke(x, -13, x + dx, -4, _ink, 4);
        b.stroke(x, -13, x + dx, -4, bone, 2);
        b.box(x + dx, -3, 6, 3, 0x392334);
      }
      b.box(-5, -24, 10, 12, _ink);
      for (var i = 0; i < 4; i++) {
        b.box(-4, -22 + i * 3, 8, 2, bone);
        b.dot(0, -21 + i * 3, _slate);
      }
      b.box(-6, -14, 13, 3, 0x97323b);
      b.gem(1, -13, 2, _gold);
      b.oval(0, -28, 8, 8, _ink);
      b.oval(0, -28, 7, 7, bone);
      b.box(-1, -25, 7, 6, bone);
      b.dot(2, -25, _ink);
      b.box(0, -22, 5, 1, _ink);
      b.oval(0, -28, 2, 2, _ink);
      b.oval(5, -28, 2, 2, _ink);
      b.dot(0, -28, 0xff4123);
      b.dot(5, -28, 0xff4123);
      b.oval(-1, -33, 9, 5, sneak ? 0x33234c : _bronze);
      b.box(-9, -33, 16, 2, sneak ? _violet : _gold);
      b.box(-8, -32, 3, 8, _bronze);
      b.stroke(-11, -37, -5, -41, 0x8b2539, 3);
      b.stroke(-4, -41, 3, -38, 0xd14346, 3);
      b.stroke(6, -22, 10, -17, bone, 3);
      if (kind == 'archer') {
        b.stroke(7, -30, 15, -19, _bronze, 2);
        b.stroke(15, -19, 8, -9, _bronze, 2);
        b.stroke(7, -30, 8, -9, _marble);
        b.stroke(1, -19, 20, -19, _marble);
      } else if (kind == 'bomber') {
        b.oval(4, -17, 10, 10, _ink);
        b.gem(4, -17, 6, 0xe7602f);
        b.star(4, -17, 3, _spark);
        b.stroke(9, -25, 14, -32, _bronze);
        b.star(15, -33, 3, _gold);
      } else {
        b.stroke(7, -13, 22, -21, _bronze, 2);
        b.polygon([19, -20, 28, -24, 22, -18], _marble);
        b.oval(-6, -16, 9, 11, _ink);
        b.oval(-6, -16, 8, 10, _bronze);
        b.oval(-6, -16, 7, 9, 0x402e44);
        b.stroke(-10, -13, -6, -20, _gold);
        b.stroke(-6, -20, -2, -13, _gold);
      }
  }
}

/// Shares the in-world unit silhouettes with the bestiary and pet manager.
Widget petPortrait(String type, int affinity) => CustomPaint(
  painter: _UnitPortrait(type, _stage(affinity)),
  child: const SizedBox.expand(),
);

class _UnitPortrait extends CustomPainter {
  final String kind;
  final int stage;
  const _UnitPortrait(this.kind, this.stage);
  @override
  void paint(Canvas canvas, Size size) {
    final giant = const {
      'titan',
      'abyss',
      'minotaur',
      'golem',
      'hydra',
      'ram',
    }.contains(kind);
    final low = const {'wolf', 'cerberus', 'lion', 'runner'}.contains(kind);
    final scale = math.min(size.width, size.height) / (giant ? 74 : 56);
    canvas.save();
    canvas.translate(
      size.width / 2,
      size.height / 2 +
          scale *
              (giant
                  ? 29
                  : low
                  ? 11
                  : 19),
    );
    canvas.scale(scale);
    _unitSprite(_Brush(canvas), kind, 0, false, stage);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_UnitPortrait old) =>
      kind != old.kind || stage != old.stage;
}

void _abyss(_Brush b, int frame, bool furious) {
  final accent = furious ? 0xff4736 : _violet;
  final phase = frame * math.pi / 4;
  final bob = (math.sin(phase) * 3).round();
  b.c.save();
  b.c.translate(0, bob.toDouble());
  for (var i = 0; i < 8; i++) {
    for (var j = 0; j < 28; j++) {
      final a = i * math.pi / 4 + j * .04;
      final r = 17 + j * .52 + math.sin(phase + j * .31) * 3;
      final x = (r * math.cos(a)).round();
      final y = (r * math.sin(a)).round() - 35;
      final w = 6 - j ~/ 5;
      b.oval(x, y, w, w, 0x121129);
      b.box(x, y, w, w, i.isEven ? 0x523074 : 0x3b2865);
      b.dot(x, y, accent);
    }
  }
  b.oval(0, -35, 21, 22, 0x0e1024);
  b.oval(0, -35, 19, 19, accent);
  b.oval(0, -35, 18, 18, 0x34194f);
  b.oval(0, -35, 15, 15, 0x070720);
  for (var i = 0; i < 35; i++) {
    final a = i * math.pi * 2 / 35 + phase / 5;
    final x = (math.cos(a) * 17).round(), y = (math.sin(a) * 17).round() - 35;
    if (i % 6 == 1)
      b.star(x, y, 2, _gold);
    else
      b.dot(x, y, accent);
  }
  final h = frame == 3
      ? 2
      : frame == 4
      ? 5
      : 8;
  b.oval(0, -35, 13, h, _spark);
  b.oval(bob, -35, 6, h, accent);
  b.oval(bob, -35, 2, h, 0x180537);
  b.dot(bob + 1, -36, _spark);
  b.c.restore();
}
