part of 'simulation.dart';

extension _Watch on Simulation {
  bool _onDuty(_Defender g) =>
      g.post.hp > 0 && g.post.worker == g.who.name && g.duty.hp > 0;

  bool _occupiedByGuard(Cell cell) =>
      night &&
      _deployed.any(
        (g) =>
            _onDuty(g) &&
            g.duty.x != null &&
            (g.duty.x!.round(), g.duty.y!.round()) == cell,
      );

  _Defender? _defenderInReach(Unit u, double limit) {
    _Defender? best;
    for (final g in _deployed) {
      if (!_onDuty(g)) continue;
      final d = dist2(u.x, u.y, g.duty.x ?? g.post.x, g.duty.y ?? g.post.y);
      if (d <= limit) {
        best = g;
        limit = d;
      }
    }
    return best;
  }

  void _sentinel(Structure post, double dt, int capacity) {
    if (!night || post.worker == null || shift(post, capacity: capacity) == 0)
      return;
    final who = workerAt(post)!;
    final d = _duties.putIfAbsent(who, _Duty.new);
    d.served = day;
    _deployed.add((who: who, post: post, duty: d));
    d.swing = math.max(0, d.swing - dt);
    if (squadOrder(d.squad) != GuardOrder.hold || d.x != null) {
      _march(post, who, d, dt);
    }
    post.cd -= dt;
    if (post.cd > 0) return;
    final x = d.x ?? post.x.toDouble(), y = d.y ?? post.y.toDouble();
    final arrow = d.role == GuardRole.archer;
    final target = _nearest(x, y, d.role.reach, groundOnly: !arrow);
    if (target == null) {
      post.cd = .20;
      return;
    }
    final element = arrow ? 'arrow' : 'hit';
    post.cd = d.role.interval;
    d.strikes++;
    d.swing = .22;
    d.facing = target.x - x < target.y - y;
    if (shots.length < 300) shots.add(Shot(element, x, y, target.x, target.y));
    _hit(target, _guardDamage(post, who).toDouble(), element: element);
  }

  int _guardDamage(Structure post, Settler who) =>
      _outputBonus(post, who.specialties.contains('barracks') ? 2 : 1);

  // Send the patrol through its gateway and out to one neighbouring tile.
  // Alternate sides on each return. Reserve different stations at the altar.
  Cell _station(Structure post, Settler who, _Duty d, Cell start) {
    final order = squadOrder(d.squad);
    if (order == GuardOrder.hold) return (post.x, post.y);
    final centre = order == GuardOrder.rally ? (0, 0) : squadGate(d.squad)!;
    if (order == GuardOrder.patrol && d.role == GuardRole.archer) {
      // Cover the approach from the inside, leaving the threshold to melee.
      final vertical = centre.$2.abs() >= centre.$1.abs();
      final across = d.outbound ? 1 : -1;
      for (final lateral in [across, 0, -across]) {
        final cell = vertical
            ? (centre.$1 + lateral, centre.$2 - centre.$2.sign)
            : (centre.$1 - centre.$1.sign, centre.$2 + lateral);
        if (_known.contains(cell) && !_blocked(cell)) return cell;
      }
    }
    if (order == GuardOrder.patrol && d.outbound) return centre;
    const offsets = [
      (1, 0),
      (0, 1),
      (-1, 0),
      (0, -1),
      (1, 1),
      (-1, -1),
      (1, -1),
      (-1, 1),
    ];
    final count = order == GuardOrder.rally ? 8 : 4;
    for (int i = 0; i < count; i++) {
      final offset = offsets[(who.index + i + d.side) % count];
      final cell = (centre.$1 + offset.$1, centre.$2 + offset.$2);
      if (_known.contains(cell) && !_blocked(cell)) return cell;
    }
    return order == GuardOrder.patrol ? centre : start;
  }

  void _march(Structure post, Settler who, _Duty d, double dt) {
    d.x ??= post.x.toDouble();
    d.y ??= post.y.toDouble();
    d.moving = false;
    if (d.wait > 0) {
      d.wait -= dt;
      return;
    }
    final from = (d.x!.round(), d.y!.round());
    final home = (post.x, post.y);
    final order = squadOrder(d.squad);
    bool impassable(Cell c) =>
        c != home && (!_known.contains(c) || _blocked(c));
    if (d.path.isNotEmpty && impassable(d.path.first)) d.clearRoute();
    if (d.path.isEmpty) {
      final goal = d.destination ??= _station(post, who, d, from);
      if (from == goal && distance(d.x!, d.y!, goal.$1, goal.$2) < .001) {
        d.blocked = false;
        if (order == GuardOrder.hold) {
          d.clearRoute();
          d.x = d.y = null;
          return;
        }
        if (order == GuardOrder.patrol) {
          if (!d.outbound) d.side = (d.side + 1) % 4;
          d.outbound = !d.outbound;
          d.destination = null;
        }
        d.wait = .75;
        return;
      }
      d.path = from == goal
          ? [goal]
          : findPath(from, goal, impassable, budget: 800);
      d.blocked = d.path.isEmpty;
      if (d.blocked) {
        d.wait = 1;
        d.destination = null;
        d.side = (d.side + 1) % 4;
        return;
      }
    }
    final next = d.path.first;
    final dx = next.$1 - d.x!, dy = next.$2 - d.y!;
    final dist = math.sqrt(dx * dx + dy * dy);
    final speed = switch (d.role) {
      GuardRole.archer => 2.6,
      GuardRole.infantry => 3.1,
      GuardRole.guardian => 2.2,
    };
    final stride = speed * dt;
    d.moving = true;
    d.mirror = dx < dy;
    if (dist <= stride) {
      d.x = next.$1.toDouble();
      d.y = next.$2.toDouble();
      d.path.removeAt(0);
    } else {
      d.x = d.x! + stride * dx / dist;
      d.y = d.y! + stride * dy / dist;
    }
  }
}
