part of 'scene.dart';

int _stage(int affinity) => affinity.sign * (affinity.abs() ~/ 25).clamp(0, 4);

typedef _Look = ({
  int gender,
  int skin,
  int hair,
  int face,
  _Livery outfit,
  String weapon,
  int stage,
  bool mounted,
});

_Look _look(Map<String, dynamic> choices, int affinity, bool mounted) {
  int feature(String key, int max) =>
      ((choices[key] as num?)?.toInt() ?? 0).clamp(0, max);
  return (
    gender: feature('gender', 1),
    skin: feature('skin', 4),
    hair: feature('hair', 3),
    face: feature('face', 3),
    outfit: _Livery.decode(choices['outfit']),
    weapon: (choices['weapon'] as String?) ?? 'Espada',
    stage: _stage(affinity),
    mounted: mounted,
  );
}

void _hero(
  _Brush b,
  _Look style,
  int frame,
  bool attack,
  bool guarding, {
  bool idle = false,
}) {
  final dark = style.stage < 0;
  final rank = style.stage.abs();
  final suit = style.outfit;
  final custom = suit != _Livery.original;
  final accent = dark
      ? _violet
      : rank > 0
      ? _gold
      : suit.metal;
  final light = dark ? 0xf9beff : 0xfff7b4;
  final cloak = custom
      ? _mix(suit.dye, dark ? 0x60248c : 0xffe693, rank * .065)
      : dark
      ? 0x612f97
      : rank >= 3
      ? 0xe6c772
      : _azure;
  final fabric = dark && rank >= 3 ? 0x51436f : suit.stone;
  final crease = _mix(fabric, 0x343454, .47);
  final skin = [0xffdaac, 0xecac7c, 0xc78658, 0x9b6043, 0x62382c][style.skin];
  final shade = _mix(skin, _ink, .43);
  final shine = _mix(skin, 0xffeed2, .27);
  final woman = style.gender == 1;
  final swing = idle ? 0 : [0, 3, 5, 3, 0, -3, -5, -3][frame];
  final lift = idle
      ? (frame < 4 ? 0 : -1)
      : [0, -1, -2, -1, 0, -1, -2, -1][frame];
  if (style.mounted) {
    _animal(b, 'horse', frame, style.stage);
    b.c.save();
    b.c.translate(0, -13);
  }
  // The feet are each tied to the ground for one half of the walk.
  for (final m in [false, true]) {
    final x = m ? 3 : -5, s = m ? swing : -swing;
    final y = s < 0 ? -2 : 0;
    b.stroke(x, -14 + lift, x + s ~/ 2, -8, 0x3f2b30, 5);
    b.stroke(x + 1, -14 + lift, x + s ~/ 2 + 1, -9, m ? shade : skin, 3);
    b.stroke(x + s ~/ 2, -8, x + s, -4 + y, _ink, 5);
    b.stroke(x + s ~/ 2 + 1, -7, x + s + 1, -4 + y, m ? 0x693c32 : 0xa75a2f, 3);
    b.box(x + s, y - 3, 7, 3, _ink);
    b.box(x + s + 1, y - 3, 5, 1, m ? 0xb37241 : 0xe3a55a);
    b.box(x + s ~/ 2, -7, 4, 1, rank >= 2 ? accent : 0xdaa056);
  }
  b.c.save();
  b.c.translate(0, lift.toDouble());
  // A narrow outline separates the moving scarf from the terrain.
  final wind = (swing.abs() + frame) ~/ 3;
  b.polygon([
    -5,
    -29,
    -13,
    -27,
    -22,
    -19 - wind,
    -28,
    -20 - wind,
    -25,
    -15 - wind,
    -28,
    -12 - wind,
    -15,
    -15,
    -8,
    -23,
    -4,
    -24,
  ], _ink);
  b.polygon([
    -4,
    -28,
    -13,
    -26,
    -22,
    -18 - wind,
    -26,
    -18 - wind,
    -23,
    -15 - wind,
    -25,
    -14 - wind,
    -15,
    -17,
    -8,
    -24,
  ], cloak);
  b.stroke(-13, -25, -20, -19 - wind, _mix(cloak, 0xffffff, .5));
  b.stroke(-19, -19 - wind, -18, -16 - wind, accent);
  if (custom) {
    b.stroke(-24, -15 - wind, -16, -17, suit.metal);
    b.stroke(-17, -17, -10, -23, suit.metal);
  }
  if (rank >= 3) {
    b.polygon([
      -5,
      -28,
      -12,
      -22,
      -16,
      -9,
      -22,
      -5,
      -16,
      -4,
      -19,
      0,
      -7,
      -4,
      1,
      -17,
    ], _ink);
    b.polygon([
      -6,
      -26,
      -11,
      -20,
      -15,
      -8,
      -19,
      -5,
      -13,
      -5,
      -16,
      -2,
      -7,
      -5,
      1,
      -17,
    ], cloak);
    b.stroke(-11, -6, -7, -7, accent);
  }
  if (rank >= 4) {
    for (final m in [false, true])
      b.flip(m, () {
        final w = wind;
        for (var i = 0; i < 4; i++) {
          final x = 24 - i * 2 + w, y = -38 + 6 * i - w;
          b.polygon([4, -23, x, y, x - 5, y + 9, 5, -17], _ink);
          b.polygon([
            6,
            -23,
            x - 1,
            y + 2,
            x - 6,
            y + 8,
            5,
            -18,
          ], dark ? 0x6c3c99 : _marble);
          b.stroke(9, -22 + i, x - 2, y + 3, accent);
        }
      });
  }
  // Linen wraps, diagonal leather strap, bronze greaves.
  b.polygon([
    -7,
    -28,
    6,
    -27,
    8,
    -21,
    5,
    -18,
    8,
    -10,
    0,
    -12,
    -5,
    -9,
    -8,
    -12,
    -6,
    -18,
  ], _ink);
  b.polygon([
    -6,
    -27,
    5,
    -26,
    6,
    -21,
    4,
    -18,
    7,
    -11,
    2,
    -13,
    -5,
    -11,
    -7,
    -12,
    -5,
    -18,
  ], crease);
  b.polygon([
    -6,
    -27,
    4,
    -26,
    1,
    -17,
    5,
    -13,
    0,
    -14,
    -4,
    -12,
    -3,
    -18,
  ], fabric);
  b.stroke(-5, -19, 5, -25, 0x603d33, 2);
  b.stroke(-5, -18, 5, -18, _ink, 2);
  b.box(1, -18, 3, 2, accent);
  b.dot(2, -18, _spark);
  if (custom) {
    b.stroke(-4, -15, 5, -16, cloak, 2);
    b.stroke(-4, -13, 5, -14, suit.metal);
    b.polygon([-6, -25, 4, -25, 4, -20, -1, -19, -6, -21], suit.shade);
    b.stroke(-5, -24, 2, -24, suit.metal);
    b.gem(0, -22, 2, cloak);
  }
  if (woman) {
    b.stroke(-6, -13, -4, -11, accent);
    b.stroke(-3, -11, 1, -13, accent);
  }
  final hand = attack ? 3 : 0;
  b.stroke(-8, -25, -10, -18, _ink, 5);
  b.stroke(-7, -25, -9, -19, skin, 3);
  b.box(-9, -20, 4, 2, 0x764336);
  b.box(-9, -21, 4, 1, accent);
  b.stroke(5, -25, 8, -20, _ink, 5);
  b.stroke(6, -24, 9, -19, skin, 3);
  b.stroke(8, -19, 11 + hand, -21, _ink, 4);
  b.box(10 + hand, -21, 3, 3, skin);
  if (rank >= 2) {
    b.stroke(-8, -24, -7, -22, light);
    b.dot(-7, -18, accent);
    b.dot(4, -22, accent);
    for (final sign in [-1, 1]) b.gem(sign * 6, -26, 3, accent);
  }
  if (style.weapon.contains('escudo') || guarding) {
    final sx = guarding ? 10 : -8;
    b.oval(sx, -19, 8, 9, _ink);
    b.oval(sx, -19, 7, 8, accent);
    b.oval(sx, -19, 5, 6, custom ? suit.dye : 0x23365b);
    if (custom) {
      suit.seal(b, sx, -19);
    } else {
      b.stroke(sx - 3, -16, sx, -22, _gold);
      b.stroke(sx, -22, sx + 3, -16, _gold);
    }
    b.dot(sx - 4, -24, _spark);
  }
  if (!guarding) {
    final w = style.weapon;
    final x = 11 + hand, y = -20;
    if (w.startsWith('Arco')) {
      b.stroke(x, y - 11, x + 5, y, _bronze, 2);
      b.stroke(x + 5, y, x, y + 11, _bronze, 2);
      b.stroke(x, y - 11, x, y + 11, _ash);
      b.stroke(x - 2, y, x + 10, y, _spark);
    } else if (w.startsWith('Lanza') || w.startsWith('Bastón')) {
      b.stroke(x - 3, y + 13, x + 5, y - 18, _ink, 2);
      b.stroke(x - 2, y + 13, x + 6, y - 18, _bronze);
      if (w.startsWith('Lanza')) {
        b.polygon([x + 3, y - 16, x + 8, y - 26, x + 9, y - 16], _marble);
        b.stroke(x + 8, y - 24, x + 7, y - 16, _slate);
      } else {
        b.gem(x + 5, y - 19, 5, accent);
        b.gem(x + 5, y - 19, 3, 0x42cbe7);
      }
    } else if (w.startsWith('Poder')) {
      b.gem(x + 2, y - 6, 4, accent);
      b.star(x + 2, y - 6, 6, _spark);
    } else if (!w.startsWith('Puñ')) {
      final heavy = w.startsWith('Martillo');
      final length = w.startsWith('Dagas') ? 8 : 14;
      final tx = x + (attack ? length : 6), ty = y - (attack ? 3 : length);
      final steel = w.startsWith('Hoja') ? _violet : 0xbfd0dd;
      b.stroke(x - 2, y + 2, tx, ty, _ink, 3);
      b.stroke(x, y, tx, ty, steel, 2);
      b.stroke(x, y, tx, ty, _spark);
      b.stroke(x - 2, y - 5, x + 5, y - 1, _gold, 2);
      if (heavy) {
        b.box(tx - 5, ty - 3, 12, 7, _slate);
        b.box(tx - 5, ty - 3, 12, 2, _ash);
        b.gem(tx, ty, 2, _gold);
      }
      if (length == 8) b.stroke(-9, -17, -14, -23, steel, 2);
    }
  }
  b.box(-3, -31, 7, 5, shade);
  final hair = const [0x211c25, 0x563327, 0x271c21, 0xbd7146];
  final hc = hair[style.hair];
  final edge = _mix(hc, 0xeee0c8, .28);
  if (woman || style.hair == 3) {
    b.polygon([
      -4,
      -39,
      -9,
      -36,
      -12,
      -28,
      -17,
      -24,
      -11,
      -24,
      -6,
      -25,
      1,
      -37,
    ], _ink);
    b.stroke(-9, -33, -12, -26, hc, 3);
    b.dot(-9, -30, edge);
  }
  // Face remains readable at 1×. Eyes turn gold or violet at the first threshold.
  b.oval(1, -35, 8, 8, _ink);
  b.box(-2, -36, 10, 7, shade);
  b.box(-3, -37, 10, 7, skin);
  b.box(1, -30, 5, 2, skin);
  b.box(6, -34, 3, 3, skin);
  b.box(-6, -35, 4, 4, shade);
  b.box(-5, -34, 2, 2, shine);
  b.box(3, -35, 4, 1, _ink);
  b.box(4, -34, 2, 2, rank == 0 ? _ink : accent);
  b.box(4, -30, 2, 1, shade);
  if (rank > 0) b.dot(5, -34, light);
  if (style.face == 1) b.stroke(-1, -35, 1, -31, _bronze);
  if (style.face == 2) b.box(-1, -30, 6, 2, hc);
  if (style.face == 3) b.box(0, -33, 2, 1, _azure);
  b.oval(-1, -39, 8, 5, _ink);
  b.box(-7, -40, 5, 6, _ink);
  for (var i = 0; i < 6; i++) {
    final x = -6 + 2 * i, y = -41 + ((i * 5 + style.hair) % 3);
    b.oval(x, y, 3, style.hair == 2 ? 2 : 4, hc);
    b.box(x - 1, y - 2, 2, 1, edge);
  }
  b.box(-4, -37, 3, 3, hc);
  b.box(-3, -35, 1, 2, edge);
  if (style.hair == 1) {
    b.oval(-6, -44, 4, 3, hc);
    b.box(-7, -43, 4, 1, accent);
  }
  if (style.hair == 0) {
    b.box(3, -39, 3, 3, hc);
    b.dot(3, -36, hc);
  }
  b.stroke(-7, -28, 2, -26, _ink, 3);
  b.stroke(-7, -28, 2, -26, cloak, 2);
  b.gem(5, -26, 2, _gold);
  if (custom) {
    b.oval(-7, -26, 5, 3, suit.shade);
    b.oval(-7, -27, 4, 2, suit.metal);
    b.gem(-7, -26, 2, cloak);
    if (rank < 3) {
      b.stroke(-7, -39, 5, -40, suit.metal);
      if (suit == _Livery.ares) {
        b.polygon([
          -7,
          -39,
          -14,
          -45,
          -13,
          -50,
          -11,
          -47,
          -7,
          -48,
          -3,
          -44,
        ], _ink);
        b.polygon([
          -7,
          -40,
          -13,
          -45,
          -12,
          -48,
          -11,
          -46,
          -8,
          -47,
          -4,
          -44,
        ], cloak);
        b.stroke(-12, -45, -9, -44, 0xff8568);
      } else {
        for (var i = 0; i < 3; i++) {
          b.stroke(-8, -38 + i, -14 + i, -44 + i * 3, suit.shade, 2);
          b.stroke(-8, -38 + i, -14 + i, -44 + i * 3, suit.metal);
        }
      }
      b.gem(-7, -38, 2, cloak);
    }
  }
  if (rank >= 3) {
    b.stroke(-8, -39, 6, -40, accent, 2);
    b.gem(4, -40, 3, light);
    for (var i = 0; i < 4; i++)
      b.stroke(i * 4 - 7, -40, i * 5 - 8, -44 - (i % 2) * 2, accent);
    for (var i = 0; i < 36; i++) {
      final a = i * math.pi / 18;
      final x = (math.cos(a) * 14).round(), y = -49 + (math.sin(a) * 3).round();
      if (!dark || i % 4 != 0) b.box(x, y, 2, 1, accent);
    }
  }
  b.c.restore();
  if (style.mounted) b.c.restore();
}

/// A live preview of the same sprite and palette used in the playable scene.
class HeroPortrait extends StatefulWidget {
  const HeroPortrait({super.key, required this.appearance, this.affinity = 0});
  final Map<String, dynamic> appearance;
  final int affinity;
  @override
  State<HeroPortrait> createState() => _PortraitState();
}

class _PortraitState extends State<HeroPortrait>
    with SingleTickerProviderStateMixin {
  final _atlas = _Atlas();
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..repeat();
  @override
  void dispose() {
    _anim.dispose();
    _atlas.clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _PortraitPainter(
      _atlas,
      _look(widget.appearance, widget.affinity, false),
      _anim,
    ),
    child: const SizedBox.expand(),
  );
}

class _PortraitPainter extends CustomPainter {
  final _Atlas atlas;
  final _Look look;
  final Animation<double> phase;
  _PortraitPainter(this.atlas, this.look, this.phase) : super(repaint: phase);
  @override
  void paint(Canvas canvas, Size size) {
    final f = (phase.value * 8).floor() % 8;
    final scale = math.min(size.width / 62, size.height / 60);
    final pos = Offset(size.width / 2, size.height / 2 + 24 * scale);
    canvas.drawOval(
      Rect.fromCenter(center: pos, width: 28 * scale, height: 6 * scale),
      Paint()..color = const Color(0x55111024),
    );
    atlas.trim();
    atlas.stamp(
      canvas,
      (look, f),
      pos,
      (b) => _hero(b, look, f, false, false, idle: true),
      scale: scale,
    );
  }

  @override
  bool shouldRepaint(_PortraitPainter old) => look != old.look;
}
