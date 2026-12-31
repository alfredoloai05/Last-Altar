part of 'scene.dart';

/// Same two-to-one projection as the playable surface, at 1/8 scale.
Offset mapProjection(num dx, num dy) =>
    Offset((dx - dy) * 4.0, (dx + dy) * 2.0);

/// Draw the chart from the sheets and tile coordinates already used by the
/// scene. A simplified, seeded texture keeps roads and banks legible at 8×4.
extension MapArt on AltarScene {
  bool get mapArtReady => _landscapes != null;

  void paintMapBeacon(Canvas c, Offset pos) {
    if (!mapArtReady) return;
    const hearth = _Facade.hearth;
    c.drawImageRect(
      images.fromCache(hearth.sheet.asset),
      hearth.crop,
      Rect.fromCenter(center: pos, width: 8, height: 10.5),
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  void paintMapTerrain(Canvas c, int cx, int cy) {
    final sheets = _landscapes;
    final paint = Paint()..isAntiAlias = false;
    final floors = <int, Path>{};
    final glints = Path(), water = Path(), coast = Path(), fog = Path();
    final tile = Path()
      ..moveTo(-4, 0)
      ..lineTo(0, -2)
      ..lineTo(4, 0)
      ..lineTo(0, 2)
      ..close();
    final structures = {
      if (!sim.inDungeon)
        for (final s in sim.structures)
          if (s.hp > 0) (s.x, s.y): s,
    };
    final scenery = <(Offset, _Prop, double)>[];
    final places = <(Offset, _Prop)>[];
    final wayside = <(Offset, String)>[];
    final defenses = <(Offset, Structure)>[];
    // Traverse the chart in depth order, including the margin for panning
    // within the current cell and taller landmarks along the bottom edge.
    for (int row = -21; row <= 26; row++) {
      for (int col = -14 + row % 2; col <= 14; col += 2) {
        final x = cx + (row + col) ~/ 2;
        final y = cy + (row - col) ~/ 2;
        if (sim.inDungeon && (x.abs() > 6 || y.abs() > 6)) continue;
        final seed = _hash(x, y, sim.seed);
        final p = mapProjection(x - cx, y - cy);
        if (!sim.revealed(x, y)) {
          if (seed % 6 == 0) {
            fog.addRect(Rect.fromLTWH(p.dx, p.dy, .8, .6));
          }
          continue;
        }
        final land = sim.terrain(x, y);
        final base = _terrainColors[land] ?? 0x475160;
        final tone = _mix(base, seed.isEven ? _marble : _ink, seed % 5 * .014);
        (floors[tone] ??= Path()).addPath(tile, p);
        if (land == 'water') {
          water.addRect(Rect.fromLTWH(p.dx - 1 + seed % 2, p.dy, 2, .45));
          for (final (dx, dy) in const [(0, 1), (1, 0), (0, -1), (-1, 0)]) {
            if (sim.revealed(x + dx, y + dy) &&
                sim.terrain(x + dx, y + dy) != 'water') {
              coast.moveTo(p.dx + 4 * (dx - dy), p.dy);
              coast.lineTo(p.dx, p.dy + 2 * (dx + dy));
            }
          }
        } else if (seed % 3 == 1) {
          glints.addRect(Rect.fromLTWH(p.dx - 1, p.dy - .5, 1.6, .45));
        }
        final s = structures[(x, y)];
        if (s != null) {
          defenses.add((p, s));
          continue;
        }
        final kind = land == 'rock'
            ? (sim.inDungeon ? 'crypt' : 'rock')
            : sim.feature(x, y);
        if (kind.isEmpty || kind == 'bridge') continue;
        if (kind == 'memorial' || kind == 'ford') {
          wayside.add((p, kind));
          continue;
        }
        final prop = _Prop.select(kind, seed % 4, land);
        switch (kind) {
          case 'legend' ||
              'archive' ||
              'beacon' ||
              'wildfire' ||
              'village' ||
              'shrine' ||
              'dungeon' ||
              'rift' ||
              'chest' ||
              'exit':
            places.add((p, prop));
          default:
            final rise = kind == 'rock' ? .73 + (seed >> 9) % 7 * .075 : 1.0;
            scenery.add((p, prop, rise));
        }
      }
    }
    for (final entry in floors.entries) {
      c.drawPath(entry.value, paint..color = Color(0xff000000 | entry.key));
    }
    c.drawPath(fog, paint..color = const Color(0x624A729A));
    c.drawPath(glints, paint..color = const Color(0x37FFE496));
    c.drawPath(water, paint..color = const Color(0xAC67DEEA));
    c.drawPath(
      coast,
      Paint()
        ..color = const Color(0xCC8BDFD3)
        ..style = PaintingStyle.stroke
        ..strokeWidth = .65,
    );
    if (sheets == null) return;
    final bitmap = Paint()..filterQuality = FilterQuality.medium;
    void stamp(ui.Image sheet, Rect crop, Offset pos, double w, double h) {
      final rect = Rect.fromLTWH(pos.dx - w / 2, pos.dy - h * .84, w, h);
      c.drawOval(
        Rect.fromCenter(center: pos, width: w, height: w * .33),
        paint..color = const Color(0x87071827),
      );
      c.drawImageRect(sheet, crop, rect, bitmap);
    }

    for (final (p, prop, rise) in scenery) {
      final scale = prop == _Prop.masonry ? .102 : .12;
      stamp(
        sheets[prop.sheet],
        prop.crop,
        p,
        prop.w * scale,
        prop.h * scale * rise,
      );
    }
    for (final (p, kind) in wayside) {
      paintWaysidePin(c, p.translate(0, -2), 8, kind);
    }
    for (final (p, prop) in places) {
      final width = prop == _Prop.chest ? 7.0 : 10.0;
      stamp(sheets[prop.sheet], prop.crop, p, width, width * prop.h / prop.w);
    }
    for (final (p, s) in defenses) {
      final art = _Facade.choose(s.type, s.level, _tier, false);
      final scale = s.type == 'altar' ? .18 : .13;
      c.save();
      c.translate(p.dx, p.dy);
      c.scale(scale);
      _drawFacade(
        c,
        images.fromCache(art.sheet.asset),
        art,
        _livery,
        _tier,
        _Lighting.day,
      );
      c.restore();
    }
    if (sim.inDungeon) return;
    // Hostile rifts use the same silhouette as explorable portals but
    // remain distinctly red, including on low-contrast night palettes.
    // dart format off
    bitmap.colorFilter = const ColorFilter.matrix([
      1, .65, .95, 0, 45,
      0, .75,   0, 0,  0,
      0,   0, .27, 0,  0,
      0,   0,   0, 1,  0,
    ]);
    // dart format on
    const portal = _Prop.rift;
    for (final (x, y) in sim.portals) {
      final pos = mapProjection(x - cx, y - cy);
      if (pos.dx.abs() > 54 || pos.dy.abs() > 50 || !sim.revealed(x, y))
        continue;
      stamp(sheets[portal.sheet], portal.crop, pos, 8, 10);
    }
  }
}

/// Both maps show the same helmet and stacked bridge timbers as the world.
void paintWaysidePin(Canvas canvas, Offset p, double width, String kind) {
  canvas.save();
  canvas.translate(p.dx, p.dy);
  canvas.scale(width / 47);
  canvas.translate(0, 13);
  if (kind == 'memorial') {
    _hoplite(_Brush(canvas));
  } else {
    _bank(_Brush(canvas));
  }
  canvas.restore();
}
