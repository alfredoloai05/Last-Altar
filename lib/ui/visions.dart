import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../domain/story.dart';
import '../game/simulation.dart' show Data;

/// The journal uses its own image cache via Image.asset. Opening a chapter
/// does not require a running Flame scene or preload the rest of the story.
enum Vision {
  spark('thunder', 0, 0xffffaf43, .72, .72),
  spirit('thunder', 1, 0xff52bdff, .60, .23),
  returnZeus('thunder', 2, 0xffff963f, .59, .24),
  reborn('thunder', 3, 0xffffd552, .91, .42),
  athena('olympus', 0, 0xff588fff, .73, .70),
  ally('olympus', 1, 0xffffcf67, .72, .44),
  hostile('olympus', 2, 0xff658eff, .11, .19),
  persephone('olympus', 3, 0xffeb3957, .51, .12),
  melia('pilgrims', 0, 0xff906ef2, .75, .76),
  tiron('pilgrims', 1, 0xffef8353, .26, .56),
  keeper('pilgrims', 2, 0xff5efce3, .56, .33),
  guest('pilgrims', 3, 0xffffa045, .39, .75),
  custodian('primordial', 0, 0xffffd277, .54, .29),
  traitor('primordial', 1, 0xffc858fe, .61, .28),
  devastator('primordial', 2, 0xffe545ff, .54, .33),
  incomplete('primordial', 3, 0xffffc34f, .47, .81),
  origin('visions', 0, 0xff64acff, .50, .50),
  beast('visions', 1, 0xffbc92ff, .32, .46),
  abyss('visions', 2, 0xfffa42cd, .54, .35),
  threshold('visions', 3, 0xff51ddff, .35, .42);

  const Vision(this._sheet, this.cell, this._tint, this._x, this._y);
  final String _sheet;
  final int cell, _tint;
  final double _x, _y;
  String get asset => 'assets/images/$_sheet.webp';
  Color get color => Color(_tint);

  static Vision forChapter(Chapter c) => _lookup(c.id, c.athenaAllied);

  static Vision forEntry(Data entry) {
    final id = entry['id'];
    if (id == 'return') return entry['option'] == 0 ? reborn : spirit;
    // Legacy saves have the original prose but only the affinity AFTER
    // accepting the reward. A truce can change its sign.
    if (id == 'turn' && entry['athenaAllied'] == null) {
      final body = entry['body'] as String? ?? '';
      if (body.startsWith('La diosa llega sin casco')) return ally;
      if (body.startsWith('La lanza de Atenea')) return hostile;
      return athena;
    }
    return _lookup(id, entry['athenaAllied']);
  }

  static Vision _lookup(String? id, bool? allied) => switch (id) {
    'spark' => spark,
    'oracle' => melia,
    'priest' => tiron,
    'keeper' => keeper,
    'guest' => guest,
    'athena' => athena,
    'zeus' => spirit,
    'traitor' => traitor,
    'beast' => beast,
    'otherworlds' => custodian,
    'eclipse' => persephone,
    'turn' => allied == true ? ally : hostile,
    'return' => returnZeus,
    'devastator' => devastator,
    'abyss' => abyss,
    'threshold' => threshold,
    'dawn' => incomplete,
    _ => origin,
  };
}

/// A square viewport on one quadrant of a 640 × 640 atlas. A small inset
/// keeps neighbouring pixels out of the bilinear filter at fractional zoom.
class VisionPortrait extends StatelessWidget {
  const VisionPortrait(this.vision, {super.key, this.illuminated = false});
  final Vision vision;
  final bool illuminated;

  @override
  Widget build(BuildContext context) {
    final image = FittedBox(
      child: ClipRect(
        child: Align(
          alignment: Alignment(
            vision.cell.isEven ? -.976 : .976,
            vision.cell < 2 ? -.976 : .976,
          ),
          widthFactor: .4875,
          heightFactor: .4875,
          child: Image.asset(
            vision.asset,
            width: 640,
            height: 640,
            filterQuality: FilterQuality.medium,
            excludeFromSemantics: true,
          ),
        ),
      ),
    );
    if (!illuminated) return image;
    final still = MediaQuery.disableAnimationsOf(context);
    return RepaintBoundary(
      child: TweenAnimationBuilder<double>(
        key: ValueKey(vision),
        tween: Tween(begin: still ? 1.0 : 0.0, end: 1),
        duration: const Duration(milliseconds: 1750),
        child: image,
        builder: (context, t, portrait) => CustomPaint(
          foregroundPainter: _Glimmer(vision, t),
          child: portrait,
        ),
      ),
    );
  }
}

// A brief light at the spark, eye or jewel, with a few rising motes.
// Nothing repaints while the player reads or browses the history.
class _Glimmer extends CustomPainter {
  const _Glimmer(this.vision, this.time);
  final Vision vision;
  final double time;

  @override
  void paint(Canvas c, Size size) {
    if (time >= 1) return;
    final light = math.sin(math.pi * time);
    final p = Offset(size.width * vision._x, size.height * vision._y);
    final r = size.shortestSide * .12 * light;
    if (r <= 0) return;
    final tone = vision.color;
    final brush = Paint()
      ..shader = RadialGradient(
        colors: [
          Color.lerp(
            tone,
            const Color(0xfffff2cd),
            .72,
          )!.withValues(alpha: .8 * light),
          tone.withValues(alpha: .42 * light),
          tone.withValues(alpha: 0),
        ],
        stops: const [0, .26, 1],
      ).createShader(Rect.fromCircle(center: p, radius: r));
    c.drawCircle(p, r, brush);
    brush.shader = null;
    for (var i = 0; i < 15; i++) {
      final f = (time + i * .37) % 1;
      final pos = Offset(
        (.05 + (i * .61 % .9)) * size.width,
        (.9 - f * .74) * size.height,
      );
      final px = (.006 + i % 3 * .003) * size.shortestSide;
      brush.color = (i.isEven ? tone : const Color(0xffffe7ac)).withValues(
        alpha: light * math.sin(math.pi * f),
      );
      c.drawRect(Rect.fromCenter(center: pos, width: px, height: px), brush);
    }
  }

  @override
  bool shouldRepaint(_Glimmer old) => vision != old.vision || time != old.time;
}
