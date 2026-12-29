part of 'scene.dart';

// The ink of each sprite is laid out on an integer grid. Baking each drawing
// once at its native size keeps gradients and silhouettes crisp at every zoom.
const _ink = 0x14172a;
const _gold = 0xfac75c;
const _spark = 0xfff5b5;
const _bronze = 0x9b592f;
const _azure = 0x285598;
const _marble = 0xf8e6bb;
const _ash = 0xbcac9d;
const _slate = 0x60627c;
const _violet = 0xc66dff;

int _mix(int a, int b, double f) {
  final u = 1 - f;
  final r = (((a >> 16) & 255) * u + ((b >> 16) & 255) * f).round();
  final g = (((a >> 8) & 255) * u + ((b >> 8) & 255) * f).round();
  final v = ((a & 255) * u + (b & 255) * f).round();
  return (r << 16) | (g << 8) | v;
}

int _hash(int x, int y, [int seed = 0]) {
  var z = (x * 92837111 ^ y * 689287499 ^ seed * 283923481) & 0x7fffffff;
  z = ((z ^ (z >> 16)) * 0x45d9f3b) & 0x7fffffff;
  return (z ^ (z >> 16)) & 0x7fffffff;
}

class _Brush {
  final Canvas c;
  final Paint p = Paint()..isAntiAlias = false;
  _Brush(this.c);
  Paint _paint(int color) => p..color = Color(color | 0xff000000);
  void box(int x, int y, int w, int h, int color) {
    c.drawRect(
      Rect.fromLTWH(x.toDouble(), y.toDouble(), w.toDouble(), h.toDouble()),
      _paint(color),
    );
  }

  void gem(int x, int y, int r, int tone) {
    polygon([x, y - r, x + r, y, x, y + r, x - r, y], tone);
  }

  void dot(int x, int y, int color) => box(x, y, 1, 1, color);
  void oval(int x, int y, int rx, int ry, int color) {
    c.drawOval(
      Rect.fromLTRB(
        (x - rx).toDouble(),
        (y - ry).toDouble(),
        (x + rx).toDouble(),
        (y + ry).toDouble(),
      ),
      _paint(color),
    );
  }

  void polygon(List<int> pts, int color) {
    final path = Path()..moveTo(pts[0].toDouble(), pts[1].toDouble());
    for (var i = 2; i < pts.length; i += 2) {
      path.lineTo(pts[i].toDouble(), pts[i + 1].toDouble());
    }
    c.drawPath(path..close(), _paint(color));
  }

  void stroke(int x, int y, int x2, int y2, int color, [int width = 1]) {
    final r = math.max((x2 - x).abs(), (y2 - y).abs());
    if (r == 0) {
      box(x, y, width, width, color);
      return;
    }
    for (var i = 0; i <= r; i++) {
      box(
        x + ((x2 - x) * i / r).round(),
        y + ((y2 - y) * i / r).round(),
        width,
        width,
        color,
      );
    }
  }

  void star(int x, int y, int r, int color) {
    box(x - r, y, r * 2 + 1, 1, color);
    box(x, y - r, 1, r * 2 + 1, color);
    if (r >= 3) gem(x, y, 2, color);
  }

  void flip(bool mirror, void Function() draw) {
    if (!mirror) {
      draw();
      return;
    }
    c.save();
    c.scale(-1, 1);
    draw();
    c.restore();
  }
}

class _Sprite {
  final ui.Image bitmap;
  final Offset origin;
  _Sprite(this.bitmap, this.origin);
}

/// Lazy atlas. Bounded even in an infinite world: keys use shapes, palettes and
/// frame indices rather than world coordinates or entity identifiers.
class _Atlas {
  final _items = <Object, _Sprite>{};
  final Paint _pixel = Paint()
    ..isAntiAlias = false
    ..filterQuality = FilterQuality.none;
  void stamp(
    Canvas c,
    Object key,
    Offset pos,
    void Function(_Brush b) sprite, {
    int w = 96,
    int h = 96,
    int foot = 16,
    bool mirror = false,
    double scale = 1,
    double alpha = 1,
  }) {
    final entry = _items.putIfAbsent(key, () {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      final center = Offset(w / 2, h - foot.toDouble());
      canvas.translate(center.dx, center.dy);
      sprite(_Brush(canvas));
      final pic = recorder.endRecording();
      final bitmap = pic.toImageSync(w, h);
      pic.dispose();
      return _Sprite(bitmap, center);
    });
    _pixel.color = Color(((255 * alpha).round() << 24) | 0xffffff);
    if (mirror || scale != 1) {
      c.save();
      c.translate(pos.dx, pos.dy);
      c.scale(mirror ? -scale : scale, scale);
      c.drawImage(entry.bitmap, -entry.origin, _pixel);
      c.restore();
    } else {
      c.drawImage(entry.bitmap, pos - entry.origin, _pixel);
    }
  }

  void clear() {
    for (final s in _items.values) {
      s.bitmap.dispose();
    }
    _items.clear();
  }

  void trim() {
    if (_items.length <= 560) return;
    for (final key in _items.keys.take(120).toList()) {
      _items.remove(key)?.bitmap.dispose();
    }
  }
}
