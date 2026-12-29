import 'dart:collection';
import 'dart:math' as math;

import 'navigation.dart';

int hashCell(int x, int y, int seed) {
  var v = (seed ^ x * 73856093 ^ y * 19349663) & 0x7fffffff;
  v = ((v ^ (v >> 16)) * 0x45d9f3b) & 0x7fffffff;
  v = ((v ^ (v >> 16)) * 0x45d9f3b) & 0x7fffffff;
  return v ^ (v >> 16);
}

typedef Tile = ({String land, String feature});

class World {
  static const side = 32;
  final int seed;
  final _chunks = LinkedHashMap<Cell, List<Tile>>();
  World(this.seed);
  Tile tile(int x, int y) {
    final k = ((x / side).floor(), (y / side).floor());
    var chunk = _chunks[k];
    if (chunk == null) {
      if (_chunks.length >= 25) _chunks.remove(_chunks.keys.first);
      chunk = _chunks[k] = List.generate(
        side * side,
        (i) => _make(k.$1 * side + i % side, k.$2 * side + i ~/ side),
        growable: false,
      );
    }
    return chunk[(y % side) * side + x % side];
  }

  // Value noise sampled in world space, including across chunk boundaries.
  double _noise(int x, int y, int scale, int salt) {
    final i = (x / scale).floor(), j = (y / scale).floor();
    double smooth(double f) => f * f * (3 - 2 * f);
    final a = smooth(x % scale / scale), b = smooth(y % scale / scale);
    double n(int i, int j) => hashCell(i, j, seed + salt) / 0x7fffffff;
    return (n(i, j) * (1 - a) + n(i + 1, j) * a) * (1 - b) +
        (n(i, j + 1) * (1 - a) + n(i + 1, j + 1) * a) * b;
  }

  Tile _make(int x, int y) {
    const starter = <Cell, String>{
      (-4, -1): 'wood',
      (-3, -3): 'wood',
      (1, 4): 'wood',
      (3, -3): 'stone',
      (-4, 2): 'stone',
      (3, 2): 'herb',
      (1, -5): 'iron',
      (-6, -2): 'crystal',
      (4, -1): 'chest',
      (5, 3): 'shrine',
      (-4, -5): 'village',
      (6, -5): 'dungeon',
      (-8, 5): 'rift',
      (-6, 4): 'wood',
    };
    final d = math.max(x.abs(), y.abs());
    final h = hashCell(x, y, seed);
    final road =
        (x + math.sin(y / 5 + seed % 23) * 2).round() % 19 == 0 ||
        (y + math.cos(x / 5 + seed % 17) * 2).round() % 19 == 0;
    if (d <= 8) {
      final f =
          starter[(x, y)] ?? (d >= 6 && h % 7 == 0 && !road ? 'wood' : '');
      return (
        land: d <= 1
            ? 'marble'
            : f.isEmpty && road
            ? 'road'
            : h % 5 == 0
            ? 'forest'
            : 'grass',
        feature: f,
      );
    }
    if (road) return (land: 'road', feature: '');
    final elevation = _noise(x, y, 13, 1) * .76 + _noise(x, y, 5, 4) * .24;
    final river = (x + math.sin(y / 8 + seed % 11) * 4).round() % 47;
    final climate = _noise(x, y, 23, 3) + _noise(x, y, 7, 5) * .12;
    final land = d > 14 && (elevation < .225 || river == 16)
        ? 'water'
        : d > 14 && elevation > .81
        ? 'rock'
        : climate < .31
        ? 'hades'
        : climate < .46
        ? 'marble'
        : climate > .81
        ? 'void'
        : climate > .68
        ? 'ash'
        : h % 2 == 0
        ? 'grass'
        : 'forest';
    if (land == 'water' || land == 'rock') return (land: land, feature: '');
    final roll = h % 1000;
    return (
      land: land,
      feature: switch (roll) {
        < 4 => 'village',
        < 9 => 'dungeon',
        < 12 => 'rift',
        < 18 => 'shrine',
        < 31 => 'chest',
        < 43 => 'crystal',
        < 68 => 'iron',
        < 93 => 'herb',
        < 141 => 'stone',
        _ => roll < (land == 'forest' ? 370 : 207) ? 'wood' : '',
      },
    );
  }
}
