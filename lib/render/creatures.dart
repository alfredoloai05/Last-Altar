part of 'scene.dart';

void _giant(_Brush b, String kind, int frame, bool angry) {
  final titan = kind == 'titan';
  final tone = titan ? 0x9985ad : 0x854e38;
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
  if (!titan) {
    for (final m in [true, false])
      b.flip(m, () {
        b.polygon([-6, -44, -14, -47, -17, -58, -11, -51, -6, -51], _marble);
        b.stroke(-14, -47, -7, -46, 0xc59867, 2);
      });
    b.oval(5, -37, 7, 4, 0xc0875e);
    b.box(3, -38, 2, 2, _ink);
    b.box(8, -38, 2, 2, _ink);
    b.gem(5, -34, 2, _gold);
  } else {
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

void _unitSprite(_Brush b, String kind, int frame, bool furious) {
  switch (kind) {
    case 'abyss':
      _abyss(b, frame, furious);
    case 'titan':
    case 'minotaur':
      _giant(b, kind, frame, furious);
    case 'hydra':
    case 'medusa':
      _hydra(b, frame, kind == 'medusa');
    case 'hades':
      const tone = 0xcc64f3;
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
      for (var i = 0; i < 5; i++) {
        b.stroke(-8 + i * 4, -32, -10 + i * 5, -43 - i % 2 * 3, _gold, 2);
      }
      b.gem(0, -35, 4, tone);
  }
}

/// Shares the in-world unit silhouettes with the bestiary and pet manager.
Widget petPortrait(String type, int affinity) {
  final animal = _Familiar.species[type];
  if (animal != null) {
    return _SheetPortrait(animal.asset, animal.crop(_bondRow(affinity), 0));
  }
  final invader = _Invader.byType[type];
  if (invader != null) {
    return _SheetPortrait(invader.asset, invader.crop(0));
  }
  return CustomPaint(
    painter: _UnitPortrait(type),
    child: const SizedBox.expand(),
  );
}

class _SheetPortrait extends StatefulWidget {
  final String asset;
  final Rect source;
  const _SheetPortrait(this.asset, this.source);
  @override
  State<_SheetPortrait> createState() => _SheetPortraitState();
}

class _SheetPortraitState extends State<_SheetPortrait> {
  // The bestiary can be opened before a campaign has ever been loaded.
  late Future<ui.Image> sheet = Flame.images.load(widget.asset);
  @override
  void didUpdateWidget(_SheetPortrait oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.asset != widget.asset) {
      sheet = Flame.images.load(widget.asset);
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<ui.Image>(
    future: sheet,
    builder: (context, data) {
      if (data.connectionState != ConnectionState.done || !data.hasData)
        return const SizedBox.expand();
      return CustomPaint(
        painter: _SheetIcon(data.requireData, widget.source),
        child: const SizedBox.expand(),
      );
    },
  );
}

class _SheetIcon extends CustomPainter {
  final ui.Image image;
  final Rect source;
  const _SheetIcon(this.image, this.source);
  @override
  void paint(Canvas c, Size size) {
    final fit = math.min(
      size.width / source.width,
      size.height / source.height,
    );
    c.drawImageRect(
      image,
      source,
      Rect.fromCenter(
        center: size.center(Offset.zero),
        width: source.width * fit,
        height: source.height * fit,
      ),
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  @override
  bool shouldRepaint(_SheetIcon old) =>
      image != old.image || source != old.source;
}

class _UnitPortrait extends CustomPainter {
  final String kind;
  const _UnitPortrait(this.kind);
  @override
  void paint(Canvas canvas, Size size) {
    final giant = const {'titan', 'abyss', 'minotaur', 'hydra'}.contains(kind);
    final scale = math.min(size.width, size.height) / (giant ? 74 : 56);
    canvas.save();
    canvas.translate(
      size.width / 2,
      size.height / 2 + scale * (giant ? 29 : 19),
    );
    canvas.scale(scale);
    _unitSprite(_Brush(canvas), kind, 0, false);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_UnitPortrait old) => kind != old.kind;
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
