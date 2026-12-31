import 'dart:collection';
import 'dart:math' as math;
import 'dart:typed_data';

import 'navigation.dart';

int hashCell(int x, int y, int seed) {
  var v = (seed ^ x * 73856093 ^ y * 19349663) & 0x7fffffff;
  v = ((v ^ (v >> 16)) * 0x45d9f3b) & 0x7fffffff;
  v = ((v ^ (v >> 16)) * 0x45d9f3b) & 0x7fffffff;
  return v ^ (v >> 16);
}

typedef Tile = ({String land, String feature});

/// One bit per cell, including at negative coordinates. Saves still expose
/// the original list of coordinate pairs and do not depend on chunk residency.
class ExplorationMask extends IterableBase<Cell> {
  final _regions = <Cell, Uint32List>{};
  int _length = 0;
  @override
  int get length => _length;
  int get regionCount => _regions.length;

  Cell _key(Cell p) => (p.$1 >> 5, p.$2 >> 5);

  @override
  bool contains(Object? element) {
    if (element is! Cell) return false;
    final region = _regions[_key(element)];
    return region != null &&
        (region[element.$2 & 31] & (1 << (element.$1 & 31))) != 0;
  }

  void add(Cell p) {
    final rows = _regions.putIfAbsent(_key(p), () => Uint32List(32));
    final bit = 1 << (p.$1 & 31), row = p.$2 & 31;
    if ((rows[row] & bit) != 0) return;
    rows[row] |= bit;
    _length++;
  }

  void clear() {
    _length = 0;
    _regions.clear();
  }

  void addAll(Iterable<Cell> cells) => cells.forEach(add);

  @override
  Iterator<Cell> get iterator => _points().iterator;

  Iterable<Cell> _points() sync* {
    for (final entry in _regions.entries) {
      final (a, b) = entry.key;
      for (int row = 0; row < 32; row++) {
        var bits = entry.value[row];
        while (bits != 0) {
          final bit = (bits & -bits).toUnsigned(32);
          yield (a * 32 + bit.bitLength - 1, b * 32 + row);
          bits &= bits - 1;
        }
      }
    }
  }
}

// Existing tiles double as landmarks for specialist harvests. Unique drops
// use the same resource ledger as building, combat and trade.
typedef RegionYield = ({String node, String extra, String guardian});
const specialties = <String, RegionYield>{
  'forest': (node: 'wood', extra: 'herb', guardian: 'harpy'),
  'grass': (node: 'herb', extra: 'wood', guardian: 'runner'),
  'marble': (node: 'stone', extra: 'divine', guardian: 'golem'),
  'ash': (node: 'iron', extra: 'gold', guardian: 'archer'),
  'hades': (node: 'iron', extra: 'void', guardian: 'skeleton'),
  'void': (node: 'crystal', extra: 'void', guardian: 'warlock'),
};

class World {
  static const side = 32;
  static const latest = 5;
  // Both first expeditions lie on guaranteed walkable ground, beyond the
  // initial view from (1,1). They never double as random region centres.
  static const _entrances = <Cell, String>{
    (13, -2): 'dungeon',
    (-14, 3): 'rift',
  };
  static const _siteRolls = 31;
  final int seed;
  final int revision;
  final _chunks = LinkedHashMap<Cell, List<Tile>>();
  World(this.seed, {this.revision = latest});
  Iterable<Cell> get firstEntrances =>
      revision >= 5 ? _entrances.keys : const <Cell>[];

  Cell _key(int x, int y) => ((x / side).floor(), (y / side).floor());
  bool resident(int x, int y) => _chunks.containsKey(_key(x, y));
  int get regionCount => _chunks.length;

  // Load at most one region ahead of the camera per crossed tile. Side
  // probes handle diagonal motion without revealing or saving unvisited land.
  void prefetch(int x, int y, double dx, double dy) {
    final length = math.sqrt(dx * dx + dy * dy);
    if (length < .01) return;
    for (final offset in [0, 8, -8]) {
      final px = x + ((dx * 17 - dy * offset) / length).round();
      final py = y + ((dy * 17 + dx * offset) / length).round();
      if (!resident(px, py)) {
        tile(px, py);
        return;
      }
    }
  }

  Tile tile(int x, int y) {
    final base = _baseTile(x, y);
    if (revision < 3) return base;
    final ring = math.max(x.abs(), y.abs());
    if (revision >= 4 && ring >= 22 && ring <= 46) {
      final p = quarry;
      if (p == (x, y)) return (land: 'marble', feature: 'stone');
      if (p != null &&
          dist2(x, y, p.$1, p.$2) <= 4 + hashCell(x, y, seed + 941) % 5 &&
          base.feature.isEmpty &&
          specialties.containsKey(base.land) &&
          !_sites.containsKey((x, y))) {
        return (land: 'marble', feature: '');
      }
    }
    if (ring < 15 || ring > 19) return base;
    if (ashVeins.contains((x, y))) return (land: 'ash', feature: 'iron');
    if (base.feature.isNotEmpty ||
        !specialties.containsKey(base.land) ||
        _sites.containsKey((x, y)))
      return base;
    // The irregular edge of the outcrop stops at roads, cliffs and landmarks.
    for (final vein in ashVeins) {
      final d = dist2(x, y, vein.$1, vein.$2);
      if (d <= 2 + hashCell(x, y, seed + 477) % 4) {
        return (land: 'ash', feature: '');
      }
    }
    return base;
  }

  // Myths and the seam read only this base layer. Their placement therefore
  // does not depend on chunk load order or re-enter tile() during generation.
  Tile _baseTile(int x, int y) {
    final k = _key(x, y);
    var chunk = _chunks[k];
    if (chunk == null) {
      if (_chunks.length >= 25) _chunks.remove(_chunks.keys.first);
      chunk = _chunks[k] = List.generate(
        side * side,
        (i) => _make(k.$1 * side + i % side, k.$2 * side + i ~/ side),
        growable: false,
      );
      if (revision >= 2) _landmarks(k, chunk);
    }
    return chunk[(y % side) * side + x % side];
  }

  late final List<Cell> ashVeins = revision < 3
      ? const []
      : List<Cell>.unmodifiable(_ashSeam());

  // The quarry is a stone deposit with a unique identity. Only its stone
  // regrows. Older campaigns never acquire a new obstacle or a new objective.
  late final Cell? quarry = revision < 4 ? null : _quarry();

  Cell? _quarry() {
    bool walkable(Cell c) {
      final t = _baseTile(c.$1, c.$2);
      return c != (0, 0) && t.land != 'rock' && t.land != 'water';
    }

    bool available(Cell c) {
      final (x, y) = c;
      final ring = math.max(x.abs(), y.abs());
      if (ring < 24 || ring > 44 || _sites.containsKey(c)) return false;
      // A suppressed landmark is deliberate breathing room. Don't refill
      // its clearing with a quest deposit and a potential guardian.
      if (revision >= 5 && hashCell(x, y, seed) % 1000 < _siteRolls)
        return false;
      final t = _baseTile(x, y);
      if (!specialties.containsKey(t.land)) return false;
      if (t.feature == 'stone') return true;
      return t.feature.isEmpty &&
          hashCell(x, y, seed + 817) % 163 != 0 &&
          _baseTile(x - 1, y).land != 'water' &&
          _baseTile(x + 1, y).land != 'water';
    }

    // Prefer a natural outcrop at least three scouting trips from home.
    // Project into several sectors before trying a shorter expedition.
    const start = (1, 1);
    final heading = hashCell(5, 2, seed + 941) % 360;
    for (final radius in [41, 35, 28]) {
      for (int i = 0; i < 8; i++) {
        final a = (heading + i * 135) * math.pi / 180;
        final x = (math.cos(a) * radius).round();
        final y = (math.sin(a) * radius).round();
        Cell? best;
        int score = -1;
        for (int dx = -2; dx <= 2; dx++) {
          for (int dy = -2; dy <= 2; dy++) {
            final c = (x + dx, y + dy);
            if (!available(c)) continue;
            final t = _baseTile(c.$1, c.$2);
            final priority =
                (t.land == 'marble' ? 20 : 0) +
                (t.feature == 'stone' ? 10 : 0) +
                8 -
                dx * dx -
                dy * dy;
            if (priority > score) {
              best = c;
              score = priority;
            }
          }
        }
        if (best != null &&
            findPath(start, best, (c) => !walkable(c)).isNotEmpty) {
          return best;
        }
      }
    }
    // A narrow island can make the sampled headings miss the only exit.
    // Search its connected component before deciding whether to offer it.
    final fallback = nearestPath(start, walkable, available, budget: 4200);
    return fallback.isEmpty ? null : fallback.last;
  }

  List<Cell> _ashSeam() {
    final forge = _sites.entries.firstWhere((e) => e.value == 'hephaestus').key;
    final options = <Cell>[];
    final outcrops = <Cell>[];
    // The inner square (radius 14) is always walkable. Keep it intact.
    // For the next two rings check the short approach from that square.
    bool clearApproach(int x, int y, int r) {
      for (var j = 15; j < r; j++) {
        final t = _baseTile(
          x.abs() == r ? x.sign * j : x,
          y.abs() == r ? y.sign * j : y,
        );
        if (t.land == 'rock' || t.land == 'water') return false;
      }
      return true;
    }

    for (final r in [15, 16, 17]) {
      final width = math.sqrt(400 - r * r).floor();
      for (var i = -width; i <= width; i++) {
        for (final p in [(r, i), (-r, i), (i, r), (i, -r)]) {
          final (x, y) = p;
          final t = _baseTile(x, y);
          if (_sites.containsKey(p) ||
              t.land == 'road' ||
              t.feature.isNotEmpty && t.feature != 'iron')
            continue;
          if (t.land == 'water' || t.land == 'rock') {
            if (r == 15) outcrops.add(p);
            continue;
          }
          // Keep memorials and the banks of potential fords clear.
          if (t.feature.isEmpty &&
              (hashCell(x, y, seed + 817) % 163 == 0 ||
                  _baseTile(x - 1, y).land == 'water' ||
                  _baseTile(x + 1, y).land == 'water'))
            continue;
          if (clearApproach(x, y, r)) options.add(p);
        }
      }
      if (options.length >= 2) break;
    }
    // On an isolated start, form a volcanic outcrop on the shore itself.
    if (options.length < 2) options.addAll(outcrops);
    // Stable tie-breaker so all platforms place the same two deposits.
    double score(Cell p) =>
        dist2(p.$1, p.$2, forge.$1, forge.$2) * 2048 + p.$1 * 40 + p.$2;
    options.sort((a, b) => score(a).compareTo(score(b)));
    return options.take(2).toList();
  }

  // The seven sites are an overlay on empty, reachable cells. No terrain,
  // deposits or existing paths change when loading an older campaign.
  // A seed rotates the six distant sites. The garden always lies at the
  // explored edge so the first lead is actionable from the opening map.
  late final _sites = _myths();
  late final Map<Cell, String> myths = UnmodifiableMapView(_sites);
  void shiftMyth(String id, Cell destination) {
    if (!_sites.containsValue(id) || _sites.containsKey(destination)) return;
    if (ashVeins.contains(destination)) return;
    final t = tile(destination.$1, destination.$2);
    if (t.feature.isNotEmpty || t.land == 'water' || t.land == 'rock') return;
    _sites.removeWhere((_, v) => v == id);
    _sites[destination] = id;
  }

  Map<Cell, String> _myths() {
    final sites = <Cell, String>{};
    bool blocked(Cell c) {
      final land = _baseTile(c.$1, c.$2).land;
      return land == 'rock' || land == 'water' || c == (0, 0);
    }

    bool available(Cell c) =>
        !blocked(c) &&
        !sites.containsKey(c) &&
        _baseTile(c.$1, c.$2).feature.isEmpty;
    final garden = [
      for (int x = -10; x <= 10; x++)
        for (int y = -10; y <= 10; y++)
          if (math.max(x.abs(), y.abs()) >= 9 &&
              dist2(1, 1, x, y) <= 121 &&
              dist2(0, 0, x, y) < 109 &&
              available((x, y)))
            (x, y),
    ];
    if (garden.isNotEmpty) {
      sites[garden[hashCell(1, 1, seed) % garden.length]] = 'persephone';
    }
    final turn = hashCell(3, 7, seed) % 360 * math.pi / 180;
    const targets = [
      ('athena', 17),
      ('hephaestus', 25),
      ('styx', 29),
      ('crete', 34),
      ('titans', 38),
      ('olympus', 43),
    ];
    for (final (i, (name, radius)) in targets.indexed) {
      final angle = turn + i * math.pi / 3;
      final dx = math.cos(angle), dy = math.sin(angle);
      // Fall back along this bearing if the ideal bank is on an island.
      // Four-way A* is the same path check used by the hero.
      for (var r = radius; r >= 13; r--) {
        final c = ((r * dx).round(), (r * dy).round());
        if (!available(c)) continue;
        if (r > 14 && findPath((1, 1), c, blocked).isEmpty) continue;
        sites[c] = name;
        break;
      }
      // All tiles in this ring are walkable, including old worlds.
      if (!sites.containsValue(name)) {
        for (int n = 0; n < 360; n++) {
          final a = angle + n * math.pi / 180;
          final c = ((14 * math.cos(a)).round(), (14 * math.sin(a)).round());
          if (!available(c)) continue;
          sites[c] = name;
          break;
        }
      }
    }
    return sites;
  }

  static Cell _hub(int region) => (13 + region % 7, 13 + (region ~/ 13) % 7);

  bool _nearEntrance(int x, int y, int radius) {
    for (final (i, j) in _entrances.keys) {
      if (dist2(x, y, i, j) < radius * radius) return true;
    }
    return false;
  }

  // Each bordering pair of chunks agrees on one crossing coordinate.
  // A road turns one axis at a time so the hero's four-way A* can follow it.
  void _landmarks(Cell key, List<Tile> tiles) {
    final (cx, cy) = key;
    final west = cx * side, north = cy * side;
    final region = hashCell(cx, cy, seed + 811);
    final (mx, my) = _hub(region);
    int index(int x, int y) => y * side + x;
    bool safe(int x, int y) =>
        math.max((west + x).abs(), (north + y).abs()) <= 14;
    final remote = cx.abs() > 1 || cy.abs() > 1;
    final coast = remote && region % 5 == 0;
    if (coast) {
      // A volcanic island encircled by a channel and broken basalt cliffs.
      // The approaches carved below also serve as its causeways.
      for (int j = -12; j <= 12; j++) {
        for (int i = -12; i <= 12; i++) {
          final x = mx + i, y = my + j;
          final r2 = i * i + j * j;
          final jitter = hashCell(west + x, north + y, seed + 919) % 11;
          final idx = index(x, y);
          if (r2 < 19 + jitter) {
            tiles[idx] = (
              land: 'ash',
              feature: r2 == 0
                  ? 'shrine'
                  : jitter < 2
                  ? 'iron'
                  : '',
            );
          } else if (r2 < 88 + jitter) {
            tiles[idx] = (land: 'water', feature: '');
          } else if (r2 < 112 + jitter && i + j < 4) {
            tiles[idx] = (land: 'rock', feature: '');
          }
        }
      }
    }
    final roads = <Cell>{};
    const sights = {'village', 'dungeon', 'shrine', 'rift'};
    void mark(int x, int y) {
      roads.add((x, y));
      if (safe(x, y)) return;
      final idx = index(x, y);
      if (sights.contains(tiles[idx].feature)) return;
      tiles[idx] = (land: 'road', feature: '');
    }

    void route(int x, int y, int tx, int ty) {
      final dx = (tx - x).abs(), dy = (ty - y).abs();
      final sx = (tx - x).sign, sy = (ty - y).sign;
      var error = dx - dy;
      mark(x, y);
      while (x != tx || y != ty) {
        final next = error * 2;
        if (next > -dy) {
          error -= dy;
          x += sx;
          mark(x, y);
        }
        if (next < dx) {
          error += dx;
          y += sy;
          mark(x, y);
        }
      }
    }

    int border(int x, int y, int axis) => 6 + hashCell(x, y, seed + axis) % 20;
    if (!safe(mx, my) && !coast) {
      final idx = index(mx, my);
      final tile = tiles[idx];
      final land = specialties.containsKey(tile.land) ? tile.land : 'grass';
      var feature = const ['village', 'dungeon', 'shrine', 'rift'][region % 4];
      // The 32-cell regions keep their centres at least 26 cells apart.
      // Only the two hand-placed expeditions can conflict with a centre.
      if (revision >= 5 &&
          (feature == 'dungeon' || feature == 'rift') &&
          _nearEntrance(west + mx, north + my, 14)) {
        feature = feature == 'dungeon' ? 'village' : 'shrine';
      }
      tiles[idx] = (land: land, feature: feature);
    }
    route(mx, my, 0, border(cx, cy, 341));
    route(mx, my, side - 1, border(cx + 1, cy, 341));
    route(mx, my, border(cx, cy, 342), 0);
    route(mx, my, border(cx, cy + 1, 342), side - 1);

    // A short spur is enough to make outlying villages and ruins accessible,
    // even if the surrounding unmodified terrain was impassable.
    for (int i = 0; i < tiles.length; i++) {
      if (!sights.contains(tiles[i].feature)) continue;
      final x = i % side, y = i ~/ side;
      if (safe(x, y) || roads.contains((x, y))) continue;
      var best = side * 2;
      Cell nearest = (mx, my);
      for (final p in roads) {
        final d = (x - p.$1).abs() + (y - p.$2).abs();
        if (d < best) {
          nearest = p;
          best = d;
        }
      }
      route(x, y, nearest.$1, nearest.$2);
    }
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

  // Keep local maxima among potential villages, shrines and chests. Check
  // hashes, never neighbouring chunks, so load order cannot alter the layout.
  bool _minorSite(int x, int y, int h) {
    bool candidate(int hash) {
      final r = hash % 1000;
      return r < 4 || (r >= 12 && r < _siteRolls);
    }

    if (!candidate(h) || _nearEntrance(x, y, 5)) return false;
    final (cx, cy) = _key(x, y);
    final (mx, my) = _hub(hashCell(cx, cy, seed + 811));
    if (dist2(x % side, y % side, mx, my) < 25) return false;
    for (var i = -4; i <= 4; i++) {
      for (var j = -4; j <= 4; j++) {
        if (i * i + j * j >= 25) continue;
        final other = hashCell(x + i, y + j, seed);
        if (candidate(other) &&
            (other > h || other == h && (i < 0 || i == 0 && j < 0))) {
          return false;
        }
      }
    }
    return true;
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
      final tree = revision < 5 ? d >= 6 && h % 7 == 0 : d == 8 && h % 13 == 0;
      var f = starter[(x, y)] ?? (tree && !road ? 'wood' : '');
      if (revision >= 5 && (f == 'dungeon' || f == 'rift')) f = '';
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
    if (revision >= 5 && d <= 14) {
      final entrance = _entrances[(x, y)];
      if (entrance != null) return (land: 'grass', feature: entrance);
    }
    if (road && (revision < 2 || d <= 14)) return (land: 'road', feature: '');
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
        : (revision >= 2 && d > 14
              ? _noise(x, y, 8, 17) + h % 11 * .012 < .57
              : h % 2 == 0)
        ? 'grass'
        : 'forest';
    if (land == 'water' || land == 'rock') return (land: land, feature: '');
    final roll = h % 1000;
    // Major entrances are reserved for hubs. Leave the starter ring to the
    // tutorial and thin the surrounding canopies without moving mineral veins.
    if (revision >= 5) {
      if (roll < _siteRolls && (d <= 14 || !_minorSite(x, y, h))) {
        return (land: land, feature: '');
      }
      if (d <= 12 && roll >= 141 && h % 3 != 0) {
        return (land: land, feature: '');
      }
    }
    if (revision >= 2 && d > 14 && roll >= 207 && roll < 287) {
      return (land: land, feature: specialties[land]!.node);
    }
    return (
      land: land,
      feature: switch (roll) {
        < 4 => 'village',
        < 9 => 'dungeon',
        < 12 => 'rift',
        < 18 => 'shrine',
        < _siteRolls => 'chest',
        < 43 => 'crystal',
        < 68 => 'iron',
        < 93 => 'herb',
        < 141 => 'stone',
        _ => roll < (land == 'forest' ? 370 : 207) ? 'wood' : '',
      },
    );
  }
}
