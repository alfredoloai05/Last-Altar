part of 'scene.dart';

/// Render only what the charter recorded. A plan has no simulation of its
/// own and doesn't read today's terrain, population, gates or wall layout.
Widget cityPlan(CityMilestone view, {CityMilestone? match}) {
  final tier = _stage(view.affinity).sign;
  final names = {
    for (final site in view.sites)
      _Facade.choose(site.type, site.level, tier, false).sheet.asset,
  };
  return FutureBuilder<List<ui.Image>>(
    key: ValueKey(view),
    future: Flame.images.loadAll(names.toList()),
    builder: (context, result) {
      if (result.hasError) {
        return const Center(child: Text('No se pudo dibujar el plano.'));
      }
      if (!result.hasData) return const SizedBox.expand();
      return RepaintBoundary(
        child: CustomPaint(
          painter: _CityPlan(
            view,
            match,
            Map.fromIterables(names, result.requireData),
          ),
          child: const SizedBox.expand(),
        ),
      );
    },
  );
}

class _CityPlan extends CustomPainter {
  const _CityPlan(this.view, this.match, this.sheets);
  final CityMilestone? match;
  final CityMilestone view;
  final Map<String, ui.Image> sheets;

  @override
  bool shouldRepaint(_CityPlan old) => old.view != view || old.match != match;

  @override
  void paint(Canvas c, Size size) {
    if (size.isEmpty) return;
    final style = _Livery.decode(view.style);
    final tier = _stage(view.affinity).sign;
    final ramparts = <Cell>{};
    final models = <(Offset, CitySite, _Architecture)>[];
    var bounds = const Rect.fromLTRB(-92, -78, 92, 34);
    for (final site in view.sites) {
      final model = _Architecture(
        site.type,
        _masonry(site.type, site.level, view.rank),
        tier,
      );
      final p = mapProjection(site.x, site.y) * 8;
      if (site.type == 'wall' || site.type == 'gate') {
        ramparts.add((site.x, site.y));
      }
      final half = math.max(32.0, model.width / 2);
      bounds = bounds.expandToInclude(
        Rect.fromLTRB(p.dx - half, p.dy - model.top, p.dx + half, p.dy + 18),
      );
      models.add((p, site, model));
    }
    // Both sides of a comparison use the same world origin and field of view.
    if (match != null) {
      for (final site in [...view.sites, ...match!.sites]) {
        final p = mapProjection(site.x, site.y) * 8;
        bounds = bounds.expandToInclude(
          Rect.fromLTRB(p.dx - 50, p.dy - 106, p.dx + 50, p.dy + 26),
        );
      }
    }
    final frame = bounds.inflate(12);
    final scale = math.min(
      size.width / frame.width,
      size.height / frame.height,
    );
    c.save();
    c.clipRect(Offset.zero & size);
    c.translate(size.width / 2, size.height / 2);
    c.scale(scale);
    c.translate(-bounds.center.dx, -bounds.center.dy);

    // A faint survey grid keeps separated outposts on the same plane.
    // Only occupied tiles get a bright inlay. No present-day data is read.
    final tile = Path()
      ..moveTo(0, -16)
      ..lineTo(32, 0)
      ..lineTo(0, 16)
      ..lineTo(-32, 0)
      ..close();
    final fill = Paint(),
        seam = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1;
    final ink = Paint()..color = const Color(0x80040B19);
    final chart = Rect.fromCenter(
      center: bounds.center,
      width: size.width / scale,
      height: size.height / scale,
    );
    final perimeter = chart.inflate(32);
    const radius = CityMilestone.radius;
    final grid = Path();
    for (int x = -radius; x <= radius; x++) {
      for (int y = -radius; y <= radius; y++) {
        final p = mapProjection(x, y) * 8;
        if (perimeter.contains(p)) grid.addPath(tile, p);
      }
    }
    final guide = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1 / scale
      ..shader = ui.Gradient.radial(
        chart.center,
        chart.longestSide * .6,
        const [Color(0x555985a8), Color(0x29527697), Color(0x00527697)],
        const [0, .68, 1],
      );
    c.drawPath(grid, guide);
    for (final (pos, site, _) in models) {
      final path = tile.shift(pos);
      final shrine = site.type == 'altar';
      c.drawPath(path, fill..color = Color(shrine ? 0xab967440 : 0x90455e70));
      c.drawPath(path, seam..color = Color(shrine ? 0xffedca87 : 0xa98b9faf));
    }
    for (final (pos, site, model) in models) {
      final art = model.art;
      final face = _wallFacing(ramparts, site.type, site.x, site.y);
      c.drawOval(
        Rect.fromCenter(
          center: pos,
          width: model.width,
          height: model.width * .38,
        ),
        ink,
      );
      c.save();
      c.translate(pos.dx, pos.dy);
      c.scale(face.mirror ? -model.scale : model.scale, model.scale);
      void stamp() => _drawFacade(
        c,
        sheets[art.sheet.asset]!,
        art,
        style,
        tier,
        _Lighting.day,
      );
      final joint = face.joint;
      if (joint == null) {
        stamp();
      } else {
        _drawJoint(c, art, joint, stamp);
      }
      if (site.type == 'altar') {
        _cityBraziers(
          c,
          sheets[art.sheet.asset]!,
          view.rank,
          tier,
          style,
          _Lighting.day,
        );
      }
      c.restore();
    }
    c.restore();
  }
}
