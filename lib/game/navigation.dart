import 'dart:collection';
import 'dart:math' as math;

/// Integer grid coordinates in the simulation, independent of camera projection.
typedef Cell = (int, int);

Iterable<Cell> _neighbors(Cell p) sync* {
  yield (p.$1 + 1, p.$2);
  yield (p.$1, p.$2 + 1);
  yield (p.$1 - 1, p.$2);
  yield (p.$1, p.$2 - 1);
}

int _distance(Cell p, Cell q) => (p.$1 - q.$1).abs() + (p.$2 - q.$2).abs();

List<Cell> _trace(Cell start, Cell goal, Map<Cell, Cell> previous) {
  final route = <Cell>[];
  for (var cell = goal; cell != start; cell = previous[cell]!) {
    route.add(cell);
  }
  return route.reversed.toList();
}

/// Find the nearest *reachable* destination on a uniform-cost grid. A wall
/// may cut off the geometrically closest landmark even if it is visible.
List<Cell> nearestPath(
  Cell start,
  bool Function(Cell) passable,
  bool Function(Cell) match, {
  int budget = 2200,
}) {
  if (match(start)) return [start];
  final frontier = Queue<Cell>()..add(start);
  final previous = {start: start};
  while (frontier.isNotEmpty && budget-- > 0) {
    final cell = frontier.removeFirst();
    for (final next in _neighbors(cell)) {
      if (previous.containsKey(next) || !passable(next)) continue;
      previous[next] = cell;
      if (match(next)) return _trace(start, next, previous);
      frontier.add(next);
    }
  }
  return [];
}

/// Bounded A*. The budget prevents an unreachable tap from blocking the UI.
List<Cell> findPath(
  Cell start,
  Cell goal,
  bool Function(Cell) blocked, {
  int budget = 2200,
}) {
  if (start == goal || blocked(goal)) return [];
  final frontier = SplayTreeMap<int, List<Cell>>();
  final cameFrom = <Cell, Cell>{};
  final cost = {start: 0};
  final done = <Cell>{};
  frontier[_distance(start, goal)] = [start];
  while (frontier.isNotEmpty && budget-- > 0) {
    final priority = frontier.firstKey()!;
    final queue = frontier[priority]!;
    final current = queue.removeLast();
    if (queue.isEmpty) frontier.remove(priority);
    if (!done.add(current)) continue;
    if (current == goal) return _trace(start, goal, cameFrom);
    final g = cost[current]! + 1;
    for (final next in _neighbors(current)) {
      if ((cost[next] ?? 0x7fffffff) <= g || blocked(next)) continue;
      cost[next] = g;
      cameFrom[next] = current;
      (frontier[g + _distance(next, goal)] ??= []).add(next);
    }
  }
  return [];
}

/// Reverse distance map, reused by all attackers heading for the altar.
/// Fortifications carry a cost instead of being impassable, so cutting off
/// all routes cannot immobilize an entire wave.
class FlowField {
  final _next = <Cell, Cell>{};
  final int radius;
  FlowField(this.radius);
  Cell? next(Cell p) => _next[p];

  void rebuild(int Function(Cell) entryCost) {
    _next.clear();
    const Cell goal = (0, 0);
    final frontier = SplayTreeMap<int, List<Cell>>()..[0] = [goal];
    final dist = {goal: 0};
    while (frontier.isNotEmpty) {
      final weight = frontier.firstKey()!;
      final batch = frontier.remove(weight)!;
      for (final cell in batch) {
        if (weight != dist[cell]) continue;
        final nextCost = weight + entryCost(cell);
        for (final neighbor in _neighbors(cell)) {
          if (neighbor.$1.abs() > radius ||
              neighbor.$2.abs() > radius ||
              (dist[neighbor] ?? 0x7fffffff) <= nextCost)
            continue;
          dist[neighbor] = nextCost;
          _next[neighbor] = cell;
          (frontier[nextCost] ??= []).add(neighbor);
        }
      }
    }
  }
}

class GridIndex<T> {
  final _cells = <Cell, List<T>>{};
  final double width;
  GridIndex([this.width = 3]);
  void clear() => _cells.clear();
  void add(double x, double y, T object) {
    (_cells[((x / width).floor(), (y / width).floor())] ??= []).add(object);
  }

  /// Broad-phase only. Callers test the actual range and target state.
  Iterable<T> around(double x, double y, double r) sync* {
    final left = ((x - r) / width).floor(), right = ((x + r) / width).floor();
    final top = ((y - r) / width).floor(), bottom = ((y + r) / width).floor();
    for (int i = left; i <= right; i++) {
      for (int j = top; j <= bottom; j++) {
        final bucket = _cells[(i, j)];
        if (bucket != null) yield* bucket;
      }
    }
  }
}

double dist2(num x, num y, num xx, num yy) {
  final dx = (x - xx).toDouble(), dy = (y - yy).toDouble();
  return dx * dx + dy * dy;
}

double distance(num x, num y, num xx, num yy) => math.sqrt(dist2(x, y, xx, yy));
