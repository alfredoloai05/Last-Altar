part of 'scene.dart';

/// One strip per *shared* edge, after both tiles have been painted. The coast
/// is never inferred from a hidden tile. Sprites are reused across chunks.
typedef _Seam = ({
  Offset middle,
  bool mirror,
  bool reverse,
  int seed,
  _Edge kind,
});

enum _Edge { coast, quay, verge, moss, thicket, cinder, kerb, fissure }

extension _Banks on AltarScene {
  void _queueEdges(int x, int y, String land, Offset p, int seed) {
    for (final right in [false, true]) {
      final nx = x + (right ? 1 : 0), ny = y + (right ? 0 : 1);
      if (!sim.revealed(nx, ny)) continue;
      final adjoining = sim.terrain(nx, ny);
      if (land == adjoining) continue;
      bool has(String t) => land == t || adjoining == t;
      final path = has('road') || has('marble');
      final leaves = has('grass') || has('forest');
      final _Edge kind;
      final bool reverse;
      if (has('water')) {
        kind = path ? _Edge.quay : _Edge.coast;
        reverse = land == 'water';
      } else if (leaves && path) {
        kind = has('road') ? _Edge.verge : _Edge.moss;
        reverse = land == 'road' || land == 'marble';
      } else if (leaves) {
        kind = has('grass') && has('forest') ? _Edge.thicket : _Edge.cinder;
        reverse = land != 'forest' && land != 'grass';
      } else if (path && !(has('road') && has('marble'))) {
        kind = _Edge.kerb;
        reverse = land == 'road' || land == 'marble';
      } else if (!path && !has('rock')) {
        kind = _Edge.fissure;
        reverse = land == 'void' || adjoining == 'ash';
      } else {
        continue;
      }
      _seams.add((
        middle: p.translate(right ? 16 : -16, 8),
        mirror: !right,
        reverse: reverse,
        seed: (seed >> (right ? 4 : 10)) % 5,
        kind: kind,
      ));
    }
  }

  void _drawEdges(Canvas c) {
    for (final edge in _seams) {
      _atlas.stamp(
        c,
        ('rim', edge.kind, edge.seed, edge.reverse),
        edge.middle,
        (b) => _rim(b, edge.kind, edge.seed, edge.reverse),
        w: 46,
        h: 38,
        foot: 19,
        mirror: edge.mirror,
      );
      if (_particles && (edge.kind == _Edge.coast || edge.kind == _Edge.quay)) {
        // Foam follows the submerged side of the same isometric edge.
        final phase = (_t * (_wilds.sky.wet ? .75 : .42) + edge.seed * .27) % 1;
        final wave = math.sin(math.pi * phase);
        final start = (phase * 11).floor();
        final gap = (edge.reverse ? -1 : 1) * (3 + 3 * wave).round();
        final opacity = (wave * (sim.night ? 92 : 186)).round();
        _brush.color = Color(opacity << 24 | 0xd9ffed);
        for (final shift in const [0, 1, 2, 4]) {
          final i = start + shift;
          c.drawRect(
            Rect.fromLTWH(
              edge.middle.dx + (edge.mirror ? 14 - 2 * i : 2 * i - 16),
              edge.middle.dy + 7 - i + gap,
              2,
              1.5,
            ),
            _brush,
          );
        }
      }
    }
    _seams.clear();
  }
}

/// Negative distances are land, positive ones are the adjoining surface.
/// The offset returns to zero at the two ends of a tile.
void _rim(_Brush b, _Edge kind, int seed, bool reverse) {
  final sign = reverse ? -1 : 1;
  for (int i = 0; i < 16; i++) {
    final k = _hash(i, seed, 90);
    final offset = math.min(math.min(i, 15 - i), 2);
    final x = i * 2 - 16, y = 7 - i;
    final shift = (math.sin((i + seed) * .66) * offset).round() + k % 3 - 1;
    void mark(int a, int n, int color) {
      b.box(x, y + (reverse ? 1 - a - n : a), 2, n, color);
    }

    switch (kind) {
      case _Edge.coast:
        mark(shift - 3, 9, 0x287e8a);
        mark(shift + 2, 2, 0x379fa2);
        mark(shift, 2, 0x6cc9bc);
        if ((k >> 3) % 4 != 0) mark(shift, 1, 0xb3ead4);
        if (k % 3 == 0) mark(shift + 4, 1, 0x61bcb8);
        mark(shift - 4, 4, 0x394a4b);
        mark(shift - 4, 3, k.isEven ? 0x968465 : 0x7d786b);
        mark(shift - 4, 1, 0xd7c68d);
        if (k % 5 == 0) {
          _shingle(b, x, y + (shift - 3) * sign, 0xbfa87c, 0x40494b);
        }
      case _Edge.quay:
        final joint = i % 4 == 0;
        mark(1, 3, 0x19536a);
        mark(0, 3, joint ? 0x494357 : 0x77665c);
        mark(-2, 2, joint ? 0x74675b : 0xc3ae87);
        if (!joint) mark(-2, 1, 0xf2deb0);
        if (k % 3 != 0) mark(3, 1, 0x5db4be);
      case _Edge.verge:
      case _Edge.moss:
        final gap = kind == _Edge.verge ? 3 : 2;
        final d = shift ~/ 2 - 1;
        mark(d - 2, gap + 1, 0x74654a);
        mark(d - 2, gap, k.isEven ? 0x978459 : 0x9c865c);
        mark(d - 3, gap, k % 3 == 0 ? 0x466a41 : 0x658246);
        if (k % 3 != 0) mark(d - 1, 1, 0x92a750);
        if (k % 6 == 0) _shingle(b, x, y + d * sign, 0xccbb91, 0x736442);
      case _Edge.thicket:
        final d = shift * sign;
        b.box(x - 2, y + d, 5, 2, k % 3 == 0 ? 0x437849 : 0x4e804b);
        if (k % 4 == 0) b.box(x, y + d - 1, 4, 1, 0x6b934b);
      case _Edge.cinder:
        mark(shift - 2, 4, 0x50483e);
        mark(shift - 3, 3, k.isEven ? 0x63663f : 0x6d7648);
        if (k % 3 == 0) _shingle(b, x, y + sign * shift, 0x88806a, 0x48434a);
      case _Edge.kerb:
        final d = shift ~/ 2;
        mark(d - 3, 4, 0x332939);
        mark(d - 2, 3, k % 4 == 0 ? 0x5d504f : 0x796658);
        if (k % 3 != 0) mark(d, 1, 0xc3a57d);
        if (k % 5 == 0) _shingle(b, x, y - sign * 4, 0x927963, 0x352735);
      case _Edge.fissure:
        mark(shift - 2, 5, 0x332b43);
        mark(shift, 1, 0x211e32);
        if (k.isEven) mark(shift - 2, 1, 0x63516a);
        if (k % 3 == 0) _shingle(b, x, y + sign * shift, 0x534658, 0x291f36);
    }
  }
}
