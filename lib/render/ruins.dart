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

const _ornaments = {'portico', 'stela', 'ruin', 'brazier', 'brush', 'amphora'};

// Crops in the two 1448 × 1086 source sheets. Foot is the number of pixels
// below each prop's logical tile centre. The trunk, not the canopy, anchors a
// tree to its resource. Height and footprint also drive picking and fading.
enum _Prop {
  olive(0, Rect.fromLTRB(0, 15, 359, 361), 68, 67, 5, dx: 4),
  pine(0, Rect.fromLTRB(364, 1, 721, 361), 67, 71, 5, dx: 9),
  oak(0, Rect.fromLTRB(719, 6, 1092, 362), 70, 67, 5),
  cypress(0, Rect.fromLTRB(1193, 5, 1344, 361), 32, 76, 4),
  stone(0, Rect.fromLTRB(0, 384, 352, 676), 38, 27, 5),
  ore(0, Rect.fromLTRB(373, 399, 721, 674), 43, 33, 6),
  crystal(0, Rect.fromLTRB(743, 379, 1073, 675), 43, 40, 6),
  herb(0, Rect.fromLTRB(1101, 400, 1440, 678), 29, 23, 4),
  cliff(0, Rect.fromLTRB(0, 707, 359, 1086), 69, 64, 12),
  volcanic(0, Rect.fromLTRB(364, 740, 724, 1045), 67, 57, 10),
  scrub(0, Rect.fromLTRB(722, 752, 1081, 1031), 25, 17, 4),
  spectral(0, Rect.fromLTRB(1083, 714, 1448, 1076), 66, 69, 5),
  portico(1, Rect.fromLTRB(27, 0, 337, 351), 70, 77, 11),
  column(1, Rect.fromLTRB(439, 0, 653, 359), 32, 57, 5),
  rubble(1, Rect.fromLTRB(751, 98, 1070, 347), 43, 32, 5),
  brazier(1, Rect.fromLTRB(1166, 0, 1373, 357), 23, 41, 4),
  chest(1, Rect.fromLTRB(0, 402, 358, 693), 31, 25, 4),
  shrine(1, Rect.fromLTRB(384, 367, 680, 709), 51, 59, 7),
  tomb(1, Rect.fromLTRB(723, 367, 1084, 707), 60, 54, 6),
  town(1, Rect.fromLTRB(1087, 362, 1448, 694), 68, 59, 8),
  rift(1, Rect.fromLTRB(30, 722, 318, 1077), 43, 54, 5),
  exit(1, Rect.fromLTRB(365, 720, 700, 1084), 50, 55, 6),
  masonry(1, Rect.fromLTRB(735, 725, 1065, 1075), 68, 63, 17),
  jars(1, Rect.fromLTRB(1087, 752, 1439, 1052), 24, 20, 4);

  const _Prop(this.sheet, this.crop, this.w, this.h, this.foot, {this.dx = 0});
  final int sheet;
  final Rect crop;
  final double w, h, foot, dx;

  static _Prop select(String type, int v, String land) => switch (type) {
    'wood' when land == 'void' || land == 'hades' => spectral,
    'wood' when land == 'ash' => oak,
    'wood' => const [olive, pine, oak, cypress][v],
    'stone' => stone,
    'iron' => ore,
    'herb' => herb,
    'crystal' => crystal,
    'rock' => land == 'ash' ? volcanic : cliff,
    'brush' => scrub,
    'ruin' => rubble,
    'stela' => column,
    'legend' || 'portico' => portico,
    'brazier' => brazier,
    'amphora' => jars,
    'crypt' => masonry,
    'chest' => chest,
    'shrine' => shrine,
    'village' => town,
    'dungeon' => tomb,
    'rift' => rift,
    'exit' => exit,
    _ => throw ArgumentError.value(
      type,
      'type',
      'Elemento del entorno desconocido',
    ),
  };
}

extension _Scenery on AltarScene {
  // Cache only three light states. Fire and the two portals emit their own
  // light. Underground rooms have a separate palette and their own torches.
  int? _moonlight(_Prop prop) {
    if (sim.inDungeon || !sim.night) return null;
    final eclipse = sim.nightEvent == 'Eclipse';
    return switch (prop) {
      _Prop.brazier || _Prop.rift || _Prop.exit => null,
      _Prop.shrine ||
      _Prop.crystal ||
      _Prop.spectral => eclipse ? 0xffd7bcff : 0xffbbdfff,
      _ => eclipse ? 0xff996fc2 : 0xff829fce,
    };
  }

  // Baking a prop at 2x gives dense leaves a stable silhouette at high zoom.
  void _paintProp(
    Canvas c,
    _Prop prop,
    Offset p,
    double opacity, {
    bool mirror = false,
    double scale = 1,
    double rise = 1,
  }) {
    final sheets = _landscapes;
    if (sheets == null) return;
    final tint = _moonlight(prop);
    final leaves =
        prop == _Prop.olive ||
        prop == _Prop.pine ||
        prop == _Prop.oak ||
        prop == _Prop.cypress ||
        prop == _Prop.spectral ||
        prop == _Prop.herb ||
        prop == _Prop.scrub;
    if (leaves && _particles) {
      // Anchor each plant at ground level. The wind front travels through
      // world space, so moving the camera never changes its phase.
      final phase = (p.dx + (sim.x - sim.y) * 32) * .019;
      final sway =
          _wilds.wind *
          (math.sin(_t * 2 - phase) + .33 * math.sin(_t * 4.3 - phase * 2));
      c.save();
      c.translate(p.dx, p.dy);
      c.rotate(prop.h < 25 ? sway * 2 : sway);
      c.translate(-p.dx, -p.dy);
    }
    _atlas.stamp(
      c,
      (prop, tint, rise),
      p,
      (b) {
        _resample.colorFilter = tint == null
            ? null
            : ColorFilter.mode(Color(tint), BlendMode.modulate);
        b.c.drawImageRect(
          sheets[prop.sheet],
          prop.crop,
          Rect.fromLTWH(
            -prop.w + prop.dx * 2,
            (prop.foot - prop.h) * rise * 2,
            prop.w * 2,
            ((prop.h - prop.foot) * rise + prop.foot) * 2,
          ),
          _resample,
        );
      },
      w: 184,
      h: 192,
      foot: 36,
      scale: scale * .5,
      alpha: opacity,
      mirror: mirror,
    );
    if (leaves && _particles) c.restore();
  }

  void _detailLight(
    Canvas c,
    _Prop prop,
    Offset p,
    int seed,
    bool portal,
    double alpha,
  ) {
    if (alpha < .8) return;
    final phase = _t * 3 + seed % 17;
    final pulse = math.sin(phase);
    switch (prop) {
      case _Prop.olive:
      case _Prop.oak:
      case _Prop.spectral:
        if (!_particles || preview != null) break;
        final drift = (_t * (.26 + _wilds.wind) + seed % 29 * .15) % 1;
        final leaf = p.translate(
          (seed % 30 - 15) +
              math.sin(drift * 14 + seed % 5) * 8 +
              drift * (12 + _wilds.wind * 320),
          -38 * (1 - drift),
        );
        final tint = switch (prop) {
          _Prop.olive => 0xb3cf63,
          _Prop.oak => 0xff9736,
          _ => 0xcaa5ff,
        };
        final alpha = (math.sin(drift * math.pi) * 235).round();
        c.drawRect(
          Rect.fromLTWH(leaf.dx, leaf.dy, 4, 2),
          _brush..color = Color(alpha << 24 | tint),
        );
        c.drawRect(
          Rect.fromLTWH(leaf.dx + 2, leaf.dy + (pulse > 0 ? -1 : 1), 3, 1.5),
          _brush..color = Color(alpha << 24 | _spark),
        );
      case _Prop.brazier:
        final center = p.translate(0, -30);
        _glow(c, center, (sim.night ? 37 : 20) + pulse * 2, 0x8bff9a35);
        if (_particles) _embers(c, center, 0xffdd74, 4);
      case _Prop.tomb:
        for (final x in [-17.0, 17.0]) {
          _glow(c, p.translate(x, -12), 10 + pulse * 1.2, 0x9fffac47);
        }
      case _Prop.town:
        if (sim.night) {
          for (final (x, y) in const [
            (-16.0, -12.0),
            (8.0, -25.0),
            (17.0, -7.0),
          ]) {
            _glow(c, p.translate(x, y), 11 + pulse, 0xc4ffaf4b);
          }
        }
      case _Prop.rift:
      case _Prop.exit:
        final exit = prop == _Prop.exit;
        final center = p.translate(0, exit ? -21 : -23);
        final tone = portal
            ? 0xffff5368
            : exit
            ? 0xff53fff7
            : 0xffde83ff;
        _glow(
          c,
          center,
          28 + pulse * 3,
          portal
              ? 0x78ff1757
              : exit
              ? 0x503bffc4
              : 0x766e30ff,
        );
        if (!_particles) break;
        for (int i = 0; i < 14; i++) {
          final a = phase * 1.4 + 2.4 * i;
          final radius = 4 + (.5 + i) % 6 * 1.5;
          final x = (math.cos(a) * radius).roundToDouble();
          final y = (math.sin(a) * radius * 1.42).roundToDouble();
          c.drawRect(
            Rect.fromLTWH(center.dx + x, center.dy + y, i % 3 == 0 ? 2 : 1, 1),
            _brush..color = Color(tone),
          );
        }
      case _Prop.crystal:
      case _Prop.shrine:
        final center = p.translate(0, prop == _Prop.shrine ? -20 : -13);
        _glow(c, center, 17 + pulse * 3, 0x663cffee);
        if (_particles && pulse > .25) {
          final spot = prop == _Prop.shrine ? center : center.translate(4, -15);
          final radius = 3 * pulse;
          c.drawRect(
            Rect.fromCenter(center: spot, width: 2 * radius, height: 1),
            _brush..color = const Color(0xffedffff),
          );
          c.drawRect(
            Rect.fromCenter(center: spot, width: 1, height: 3 * radius),
            _brush,
          );
        }
      case _Prop.volcanic:
        _glow(c, p.translate(1, -19), 19 + pulse * 2, 0x5bff421d);
      default:
        break;
    }
  }
}

extension _LegendArt on AltarScene {
  void _monument(Canvas c, Legend site, Offset p, int x, int y) {
    final cleared = sim.legendSolved(site.id);
    final tint = switch (site.id) {
      'persephone' => 0xff90b3,
      'styx' => 0x6affed,
      'crete' || 'hephaestus' => 0xff964b,
      'titans' => 0xc69aff,
      'athena' => 0x72baff,
      _ => 0xffdc72,
    };
    final pulse = math.sin(_t * 2 + x);
    final focus = p.translate(0, -32);
    _layers.add((
      depth: p.dy - .1,
      paint: () {
        final alpha = p.dx.abs() < 36 && p.dy > 0 && p.dy < 68 ? .44 : 1.0;
        _shadow(c, p, 77);
        void stamp(_Prop prop, double dx, double dy, double size) =>
            _paintProp(c, prop, p.translate(dx, dy), alpha, scale: size);
        _atlas.stamp(
          c,
          ('dais', site.id),
          p,
          (b) => _platform(b, site.id, tint),
          alpha: alpha,
        );
        switch (site.id) {
          case 'persephone':
            stamp(_Prop.portico, 1, -7, .82);
            stamp(_Prop.cypress, -28, -2, .65);
            stamp(_Prop.cypress, 27, -2, .54);
            stamp(_Prop.herb, -18, 4, 1);
            stamp(_Prop.herb, 10, -2, .89);
            stamp(_Prop.herb, 22, 4, .8);
          case 'hephaestus':
            stamp(_Prop.volcanic, -7, -6, .93);
            stamp(_Prop.ore, 17, 5, .81);
            stamp(_Prop.brazier, -19, 1, 1.36);
            if (_particles) _embers(c, p.translate(-18, -40), 0xffb43a, 6);
          case 'athena':
            stamp(_Prop.column, -24, -4, 1.15);
            stamp(_Prop.column, 24, -4, 1.15);
            stamp(_Prop.shrine, 0, 2, 1.04);
            stamp(_Prop.jars, -24, 6, .68);
          case 'styx':
            stamp(_Prop.spectral, -12, -8, .84);
            stamp(_Prop.column, 20, -6, .85);
            stamp(_Prop.rubble, -25, 1, .55);
            if (_particles)
              _ring(c, p.translate(4, 3), 8 + pulse * 3, 0xbbabfffa);
          case 'crete':
            stamp(_Prop.column, -28, -6, .78);
            stamp(_Prop.column, 28, -6, .78);
            stamp(_Prop.tomb, 0, -5, 1.17);
          case 'titans':
            stamp(_Prop.cliff, 0, -7, .85);
            stamp(_Prop.rubble, -19, 4, .67);
            stamp(_Prop.crystal, 21, 5, .83);
          case 'olympus':
            stamp(_Prop.portico, 0, -6, .92);
            stamp(_Prop.brazier, -25, 3, 1);
            stamp(_Prop.brazier, 25, 3, 1);
        }
        _atlas.stamp(
          c,
          ('emblem', site.id),
          p,
          (b) => _emblem(b, site.id, tint),
          alpha: alpha,
        );
        if (!cleared) {
          _glow(c, focus, 29 + pulse * 3, tint | 0x77000000);
          final star = p.translate(0, -78 + pulse * 2);
          _gem(c, star, tint | 0xff000000);
          if (_particles) _embers(c, p.translate(-3, -7), tint, 5);
        }
        _hit(p, x, y, 64, 72);
      },
    ));
  }
}

void _platform(_Brush b, String id, int tint) {
  b.oval(0, 1, 37, 14, _ink);
  b.oval(0, -1, 37, 14, 0x9d8057);
  b.oval(0, -2, 36, 13, 0xe4c584);
  b.oval(0, -2, 34, 12, 0x51465a);
  for (int i = 0; i < 24; i++) {
    final a = i * math.pi / 12;
    final x = (math.cos(a) * 32).round(), y = (math.sin(a) * 11).round();
    b.box(x - 1, y - 2, 3, 2, i % 3 == 0 ? tint : _bronze);
  }
  if (id == 'styx') {
    b.oval(0, -1, 31, 10, 0x206677);
    b.oval(1, -2, 28, 8, 0x123755);
    for (var i = 0; i < 18; i++) {
      final k = _hash(i, 4);
      b.box(
        k % 38 - 19,
        (k >> 6) % 10 - 5,
        2 + k % 5,
        1,
        i.isEven ? 0x46bab3 : 0x99dfec,
      );
    }
  }
}

void _emblem(_Brush b, String id, int tint) {
  switch (id) {
    case 'titans':
      // A petrified, half-buried hand.
      for (var i = 0; i < 5; i++) {
        final x = -16 + i * 6;
        final top = const [-28, -43, -47, -42, -35][i];
        b.box(x, top, 6, -top - 8, 0x302b44);
        b.box(x + 1, top - 1, 5, -top - 13, 0x847e89);
        b.box(x + 1, top, 2, -top - 17, _marble);
        b.box(x + 1, top + 6, 5, 1, 0x51435c);
      }
      b.polygon([-16, -21, 11, -25, 6, -3, -8, -3], 0xa5988a);
      b.gem(-3, -16, 6, 0x513565);
      b.gem(-3, -16, 4, tint);
      b.star(-3, -16, 2, _spark);
    case 'crete':
      for (final side in [-1, 1]) {
        b.polygon([
          side * 6,
          -48,
          side * 20,
          -53,
          side * 17,
          -67,
          side * 14,
          -56,
          side * 6,
          -55,
        ], _bronze);
        b.stroke(side * 8, -53, side * 15, -55, _gold, 2);
        b.stroke(side * 15, -55, side * 17, -63, _spark);
      }
    case 'hephaestus':
      b.box(-7, -13, 14, 11, _ink);
      b.box(-12, -5, 24, 5, _ink);
      b.box(-10, -5, 17, 2, 0x99a5ba);
      b.polygon([-18, -20, 17, -20, 17, -13, 5, -10, -6, -11], _ink);
      b.box(-11, -19, 27, 3, 0x7699ae);
      b.box(-17, -21, 34, 2, _marble);
      b.gem(0, -14, 3, tint);
    case 'persephone':
      for (var i = 0; i < 5; i++) {
        final x = -18 + i * 8;
        final y = -45 + i * -2;
        b.stroke(x, y, x + 2, y + 9, 0x407241);
        b.oval(x + 2, y + 9, 3, 3, 0x931d49);
        b.oval(x + 1, y + 8, 2, 2, tint);
        b.dot(x, y + 8, _spark);
      }
    case 'olympus':
      b.polygon([
        -2,
        -53,
        8,
        -53,
        0,
        -37,
        9,
        -37,
        -8,
        -16,
        -2,
        -32,
        -10,
        -32,
      ], _gold);
      b.stroke(0, -48, -5, -35, _spark, 2);
    case 'styx':
    case 'athena':
      b.gem(0, -52, 5, _ink);
      b.gem(0, -52, 4, tint);
      b.star(0, -52, 2, _spark);
  }
}

extension _Wayside on AltarScene {
  void _wayside(Canvas c, String kind, Offset p, int x, int y) {
    if (kind == 'bridge') {
      _atlas.stamp(c, kind, p, _timberSpan);
      return;
    }
    final ford = kind == 'ford';
    _layers.add((
      depth: p.dy,
      paint: () {
        final faded = p.dx.abs() < 20 && p.dy > 0 && p.dy < 32;
        _shadow(c, p, 35);
        _atlas.stamp(
          c,
          kind,
          p,
          ford ? _bank : _hoplite,
          alpha: faded ? .43 : 1,
        );
        _hit(p, x, y, 40, 36);
        if (!faded)
          _gem(
            c,
            p.translate(0, -42 + math.sin(_t * 2 + x) * 2),
            ford ? 0xff8ffafa : 0xffffd682,
          );
      },
    ));
  }
}

void _timberSpan(_Brush b) {
  for (int i = 0; i < 8; i++) {
    final x = -i * 4, y = 13 - i * 2;
    // Underlying slats run across the flow. The deck meets both banks of
    // the water diamond along x ± 1, never along the other diagonal.
    final shade = i.isEven ? 0x985a35 : 0xa26b40;
    b.stroke(x, y, x + 31, y - 16, _ink, 5);
    b.stroke(x, y, x + 31, y - 16, shade, 4);
    b.stroke(x + 1, y, x + 30, y - 15, 0xefba70);
    b.stroke(x + 6, y - 1, x + 18, y - 7, 0x713f29);
    b.box(x + 2, y, 2, 2, _ink);
    b.box(x + 29, y - 13, 2, 2, _ink);
  }
  for (final (x, y) in const [(-29, 0), (0, -15), (0, 14), (29, 0)]) {
    b.box(x - 2, y - 12, 5, 14, 0x452b23);
    b.box(x - 1, y - 11, 2, 12, 0xae7545);
    b.box(x - 2, y - 12, 5, 2, 0xffdb91);
    b.box(x - 2, y - 7, 5, 2, 0xd0975d);
  }
}

void _bank(_Brush b) {
  for (int i = 0; i < 3; i++) {
    final y = -i * 4;
    b.box(-17, y - 4, 33, 6, 0x3a2328);
    b.box(-16, y - 3, 31, 4, 0x995d38);
    b.box(-16, y - 3, 29, 1, 0xe7a853);
    b.box(-9 + i * 7, y - 1, 5, 1, 0x693d35);
  }
  b.box(8, -31, 4, 32, 0x3b2224);
  b.box(8, -31, 2, 31, 0xe3a95e);
  b.polygon([10, -30, 22, -26, 17, -23, 21, -18, 10, -21], 0x136378);
  b.stroke(11, -29, 21, -26, 0x66e4db);
  b.box(-9, -13, 3, 15, 0x563b35);
  b.box(-8, -13, 2, 15, 0xe7c38f);
}

void _hoplite(_Brush b) {
  b.stroke(-19, 0, 17, -6, 0x32232c, 3);
  b.stroke(-19, 0, 17, -6, 0xa6663d);
  b.polygon([16, -8, 25, -7, 16, -3], 0xd8e3ea);
  b.oval(4, -8, 12, 9, 0x32273a);
  b.oval(4, -9, 11, 8, 0xd09240);
  b.oval(4, -9, 9, 7, 0x2c526a);
  b.oval(4, -9, 4, 3, 0xc98237);
  b.box(2, -11, 3, 2, _gold);
  b.oval(-8, -18, 6, 10, 0x771f36);
  b.oval(-10, -18, 5, 10, 0xb23536);
  b.box(-12, -27, 5, 2, 0xf16547);
  b.oval(-9, -12, 8, 8, 0x482934);
  b.oval(-9, -13, 7, 6, 0xc78c49);
  b.oval(-11, -15, 4, 3, _gold);
  b.box(-15, -11, 12, 8, _ink);
  b.box(-18, -13, 3, 9, 0xb97837);
  b.box(-8, -12, 3, 9, _gold);
  b.box(-3, -12, 3, 10, 0xc68b48);
  b.box(-16, -13, 15, 2, 0xffdf94);
  b.box(-14, -4, 6, 2, 0xe7c195);
  b.oval(-16, -1, 4, 2, 0x988374);
}
