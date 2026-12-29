part of 'scene.dart';

/// The livery changes pigments and heraldry only. Each sprite still uses the
/// same anchor, silhouette, attack timing and affinity effects.
enum _Livery {
  original(_azure, _gold, _marble, _bronze),
  ares(0xb82d44, 0xf4aa69, 0xf4cfac, 0x9e472e),
  poseidon(0x0a949b, 0xdceff7, 0xcae2ef, 0x5a8098);

  const _Livery(this.dye, this.metal, this.stone, this.shade);
  final int dye, metal, stone, shade;

  static _Livery decode(Object? key) => switch (key) {
    1 => ares,
    2 => poseidon,
    _ => original,
  };

  void seal(_Brush b, int x, int y) {
    if (this == ares) {
      // Crossed bronze blades and a ruby rivet.
      b.stroke(x - 3, y - 3, x + 3, y + 3, metal);
      b.stroke(x + 3, y - 3, x - 3, y + 3, metal);
      b.box(x - 3, y - 3, 2, 2, metal);
      b.box(x + 2, y - 3, 2, 2, metal);
      b.stroke(x - 3, y + 1, x - 1, y + 3, stone);
      b.stroke(x + 1, y + 3, x + 3, y + 1, stone);
      b.gem(x, y, 2, shade);
      b.dot(x, y, _spark);
    } else if (this == poseidon) {
      // The trident's silver tines remain legible on a nine-pixel shield.
      b.box(x, y - 4, 1, 9, metal);
      b.box(x - 3, y - 3, 1, 4, metal);
      b.box(x + 3, y - 3, 1, 4, metal);
      b.stroke(x - 3, y, x, y + 2, metal);
      b.stroke(x + 3, y, x, y + 2, metal);
      b.box(x - 1, y + 4, 3, 1, metal);
      b.dot(x, y - 4, _spark);
    }
  }

  void pennant(_Brush b, int x, int y, {bool large = false}) {
    final h = large ? 20 : 14;
    b.polygon([
      x - 6,
      y,
      x + 6,
      y,
      x + 6,
      y + h - 4,
      x,
      y + h,
      x - 6,
      y + h - 4,
    ], _ink);
    b.polygon([
      x - 5,
      y,
      x + 5,
      y,
      x + 5,
      y + h - 5,
      x,
      y + h - 1,
      x - 5,
      y + h - 5,
    ], dye);
    b.box(x - 7, y - 1, 14, 2, shade);
    b.box(x - 7, y - 1, 14, 1, metal);
    b.stroke(x - 5, y + h - 5, x, y + h - 1, metal);
    b.stroke(x + 5, y + h - 5, x, y + h - 1, metal);
    seal(b, x, y + (large ? 8 : 5));
  }
}

/// Uses the live altar artwork in the appearance selector.
Widget fortressPortrait(int style, int affinity) => CustomPaint(
  painter: _FortressPortrait(_Livery.decode(style), _stage(affinity).sign),
  child: const SizedBox.expand(),
);

class _FortressPortrait extends CustomPainter {
  final _Livery style;
  final int tier;
  const _FortressPortrait(this.style, this.tier);
  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(size.width / 84, size.height / 96);
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2 + scale * 28);
    canvas.scale(scale);
    _altar(_Brush(canvas), tier, 2, style);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_FortressPortrait old) =>
      style != old.style || tier != old.tier;
}
