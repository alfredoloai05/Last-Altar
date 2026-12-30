part of 'simulation.dart';

extension _Patrol on Simulation {
  void _dayPatrol(double dt) {
    if (day == 1 || _locked || math.max(x.abs(), y.abs()) <= 8) return;

    // One opportunity per window, at most three per minute even in an
    // endless campaign. Only crossing its timestamp can trigger it. Staying
    // home, skipping the day or reloading never queues missed encounters.
    final budget = math.min(dayLength ~/ 20, (invasionSize() / 20).round());
    if (budget == 0) return;
    final window = dayLength / budget;
    final slot = (phaseLeft / window).floor();
    final roll = hashCell(day, slot, seed + 523);
    final moment = (slot + .30 + (roll % 41) / 100) * window;
    if (phaseLeft > moment || phaseLeft + dt <= moment) return;
    if (gathering || units.any((u) => !u.friendly && u.hp > 0)) return;

    // Local guardians pursue the explorer, can be escaped and never count
    // towards clearing the siege. Keep the campaign RNG for the night.
    for (int i = 0; i < 12; i++) {
      final angle = ((roll + i) % 12) * math.pi / 6;
      final px = (x + 6 * math.cos(angle)).round();
      final py = (y + 6 * math.sin(angle)).round();
      if (math.max(px.abs(), py.abs()) <= 8 ||
          !revealed(px, py) ||
          _blocked((px, py)) ||
          _buildings.containsKey((px, py)) ||
          feature(px, py).isNotEmpty) {
        continue;
      }
      final local = specialties[terrain(px, py)]?.guardian;
      final type = day >= 3 && local != null && roll.isEven
          ? local
          : 'skeleton';
      final scout = _spawn(type, px.toDouble(), py.toDouble(), rank: day)
        ..guardian = true;
      if (message.isEmpty) message = 'Patrulla cercana · ${scout.title}';
      return;
    }
  }
}
