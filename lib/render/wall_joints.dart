part of 'scene.dart';

// Screen directions after the isometric projection. Opposite corners, tees
// and crossroads share a single cached entry for each arrangement and finish.
typedef _Arms = ({bool nw, bool ne, bool sw, bool se});
typedef _Facing = ({bool mirror, _Arms? joint});

extension _WallLayout on AltarScene {
  _Facing _facing(String kind, int x, int y) => _wallFacing(_walls, kind, x, y);
}

_Facing _wallFacing(Set<Cell> walls, String kind, int x, int y) {
  if (kind != 'wall' && kind != 'gate') {
    return const (mirror: false, joint: null);
  }
  final nw = walls.contains((x - 1, y)), se = walls.contains((x + 1, y));
  final ne = walls.contains((x, y - 1)), sw = walls.contains((x, y + 1));
  if (kind == 'wall' && (nw || se) && (ne || sw)) {
    return (mirror: false, joint: (nw: nw, ne: ne, sw: sw, se: se));
  }
  // A gate always keeps its opening. Prefer the axis with a wall on
  // both sides over a single side branch.
  return (
    mirror: (ne || sw) && ((!nw && !se) || (ne && sw && !(nw && se))),
    joint: null,
  );
}

// Reuse the same planks, cornices and end post as the straight section.
// Compose in atlas space so lighting, transparency and construction clipping
// apply to the whole joint once, including where the arms overlap.
void _drawJoint(Canvas c, _Facade art, _Arms arms, VoidCallback facade) {
  final wood = art == _Facade.palisade;
  void arm({required bool front, required bool mirror}) {
    c.save();
    if (mirror) c.scale(-1, 1);
    // The middle of the stone and marble panels carries a banner. Sample
    // only the plain masonry between the banner and the outside pillar.
    final edge = art.width / 2;
    final cut = wood
        ? 0.0
        : front
        ? 4.0
        : 8.0;
    final span = edge / (edge - cut);
    final end = front ? edge : -edge;
    c.clipRect(
      Rect.fromLTRB(front ? 0 : -edge, -art.height, front ? edge : 0, art.foot),
      doAntiAlias: false,
    );
    c.translate(end * (1 - span), 0);
    c.scale(span, 1);
    facade();
    c.restore();
  }

  if (arms.nw) arm(front: false, mirror: false);
  if (arms.ne) arm(front: false, mirror: true);
  if (arms.sw) arm(front: true, mirror: true);
  if (arms.se) arm(front: true, mirror: false);

  // The front post moves half a tile uphill. Its outline excludes the
  // adjoining panel, particularly the finials on the top-tier wall.
  final (center, outline) = switch (art) {
    _Facade.palisade => (
      13.5,
      Path()
        ..moveTo(-3.2, 4)
        ..lineTo(-3.2, -22)
        ..lineTo(0, -29)
        ..lineTo(3.2, -22)
        ..lineTo(3.2, 4)
        ..close(),
    ),
    _Facade.stone => (
      15.5,
      Path()
        ..moveTo(-4.3, 4)
        ..lineTo(-4.3, -26)
        ..lineTo(1, -29)
        ..lineTo(5, -27)
        ..lineTo(5, 4)
        ..close(),
    ),
    _ => (
      14.5,
      Path()
        ..moveTo(-4.5, 4)
        ..lineTo(-4.5, -31)
        ..lineTo(-1.7, -33)
        ..lineTo(0, -39)
        ..lineTo(2, -33)
        ..lineTo(5, -31)
        ..lineTo(5, 4)
        ..close(),
    ),
  };
  c.save();
  c.scale(1, 1.10);
  c.clipPath(outline, doAntiAlias: false);
  c.translate(-center, -7);
  facade();
  c.restore();
}
