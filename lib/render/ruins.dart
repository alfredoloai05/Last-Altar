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
    'portico' => portico,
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
