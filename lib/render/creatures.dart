part of 'scene.dart';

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
  return bossPortrait(type);
}

Widget bossPortrait(String type, {bool enraged = false, bool charged = false}) {
  final boss = _Boss.byType[type];
  if (boss == null) return const SizedBox.shrink();
  final pose = charged
      ? _BossPose.charged
      : enraged
      ? _BossPose.fury
      : _BossPose.ready;
  final portrait = _SheetPortrait(boss.asset, boss.crop(pose));
  return boss.dye == null
      ? portrait
      : ColorFiltered(colorFilter: boss.dye!, child: portrait);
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
