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
  int armor,
  bool mounted,
});

_Look _look(
  Map<String, dynamic> choices,
  int affinity,
  bool mounted, {
  String? weapon,
}) {
  int feature(String key, int max) =>
      ((choices[key] as num?)?.toInt() ?? 0).clamp(0, max);
  var armor = -1;
  final bag = choices['bag'];
  if (bag is List) {
    for (final item in bag) {
      if (item is Map && item['id'] == 10 && item['equipped'] == true) {
        armor = ((item['rank'] as num?)?.toInt() ?? 0).clamp(0, 5);
        break;
      }
    }
  }
  return (
    gender: feature('gender', 1),
    skin: feature('skin', 4),
    hair: feature('hair', 3),
    face: feature('face', 3),
    outfit: _Livery.decode(choices['outfit']),
    weapon: weapon ?? (choices['weapon'] as String?) ?? 'Puños',
    stage: _stage(affinity),
    armor: armor,
    mounted: mounted,
  );
}

void _hero(
  _Brush b,
  _Look style,
  int frame,
  int strike,
  bool guarding, {
  bool idle = false,
  bool back = false,
  bool particles = true,
  String? harvest,
  int? pitch,
  bool reverse = false,
  int slide = 0,
}) {
  final pixels = _HeroPixels(b, style);
  final walking = !idle && !style.mounted;
  final swing = walking ? const [-3, -2, 0, 2, 3, 2, 0, -2][frame] : 0;
  final breath = idle
      ? const [0, 0, -1, -1, -1, 0, 0, 0][frame]
      : const [0, -1, -2, -1, 0, -1, -2, -1][frame];
  final lunge = const [0, -1, 2, 2, 1][strike] + slide;
  final lift = breath + (guarding ? 2 : 0) + (strike == 3 ? 1 : 0) + slide;
  b.c.save();
  b.c.save();
  b.c.translate(lunge.toDouble(), lift.toDouble());
  if (style.stage.abs() >= 3) pixels.ascension(frame, particles);
  if (style.stage.abs() != 4) pixels.cloak(frame, !idle);
  b.c.restore();
  if (style.mounted) {
    pixels.ridingLeg();
  } else {
    pixels.legs(frame, !walking);
  }
  b.c.translate(lunge.toDouble(), lift.toDouble());

  final (handX, handY) = slide > 0 && strike == 0
      ? (6, -14)
      : guarding
      ? (8, -19)
      : switch (strike) {
          1 => (12, -24),
          2 => (15, -21),
          3 => (14, -17),
          4 => (12, -18),
          _ => (11 - swing, -18 - swing.abs() ~/ 2),
        };
  final x = handX - (pitch?.abs() ?? 0);
  final y = handY + (pitch ?? 0) * 2 + (reverse && strike == 1 ? 8 : 0);
  final leftX = guarding ? -7 : -10 + swing - slide;
  final leftY = guarding ? -19 : -16 - swing.abs() ~/ 2;
  pixels.arm(x, y, near: false);
  pixels.tunic(back);
  pixels.arm(leftX, leftY, near: true);
  if (harvest == null) {
    _heroGear(
      b,
      style,
      x,
      y,
      leftX,
      leftY,
      strike,
      guarding,
      frame,
      pitch,
      reverse,
    );
  } else if (harvest != 'herb') {
    final (dx, dy) = const [
      (6, -12),
      (2, -15),
      (14, -3),
      (13, 7),
      (10, -7),
    ][strike];
    final grip = _Grip(b, x, y, dx, dy, _bronze);
    grip._pole(-4, 16);
    if (harvest == 'wood') {
      grip._face(_ink, [11, -3, 17, -3, 19, 6, 14, 8, 9, 6]);
      grip._face(0x687d97, [12, -2, 16, -2, 18, 5, 14, 7, 10, 5]);
      grip._edge(10, 5, 14, 7, 0xd5effb);
      grip._edge(14, 7, 18, 5, 0xf9ffed);
    } else {
      grip._face(_ink, [10, -10, 17, -4, 17, 4, 10, 10, 13, 3, 13, -3]);
      grip._edge(12, -7, 16, -3, 0xcfebf7);
      grip._edge(16, -3, 16, 3, 0x859bab);
      grip._edge(16, 3, 12, 7, 0xe5f3fa);
    }
  }
  pixels.head(frame, back: back, blink: idle && frame == 7 && strike == 0);
  b.c.restore();
}

/// Crop the same head and cloak used by the world, keeping HUD and editor
/// colours and transformations in sync even for older campaigns.
class HeroBadge extends CustomPainter {
  HeroBadge(Map<String, dynamic> appearance, int affinity)
    : _style = _look(appearance, affinity, false);
  final _Look _style;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    final scale = math.min(size.width, size.height) / 30;
    canvas.translate(size.width / 2, size.height - 1);
    canvas.scale(scale);
    canvas.translate(0, 23);
    final art = _HeroPixels(_Brush(canvas), _style);
    art.tunic(false);
    art.head(0);
    canvas.restore();
  }

  @override
  bool shouldRepaint(HeroBadge oldDelegate) => oldDelegate._style != _style;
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
    final scale = math.min(size.width / 62, size.height / 64);
    final pos = Offset(size.width / 2, size.height / 2 + 25 * scale);
    canvas.drawOval(
      Rect.fromCenter(center: pos, width: 28 * scale, height: 6 * scale),
      Paint()..color = const Color(0x55111024),
    );
    atlas.trim();
    atlas.stamp(
      canvas,
      (look, f),
      pos,
      (b) => _hero(b, look, f, 0, false, idle: true),
      scale: scale,
    );
  }

  @override
  bool shouldRepaint(_PortraitPainter old) => look != old.look;
}
