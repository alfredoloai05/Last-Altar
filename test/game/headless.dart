// Run with dart test/game/headless.dart. All timings exclude UI and rendering.
import 'dart:convert';
import 'dart:math';

import '../../lib/game/simulation.dart';

double _timeWave(int count) {
  final sim = Simulation(seed: 423, difficulty: 'Héroe')..altarHp = 1e9;
  const kinds = [
    'runner',
    'skeleton',
    'archer',
    'harpy',
    'golem',
    'skeleton',
    'sapper',
    'warlock',
    'ram',
    'healer',
  ];
  for (int i = 0; i < count; i++) {
    final angle = 2 * pi * i / count;
    final radius = 8 + i % 7;
    sim.units.add(
      Unit(
        kinds[i % kinds.length],
        cos(angle) * radius,
        sin(angle) * radius,
        500,
      ),
    );
  }
  // Warm the routing and spatial caches before measuring the fixed step.
  sim.step(1 / 30);
  final timer = Stopwatch()..start();
  for (int i = 0; i < 120; i++) sim.step(1 / 30);
  timer.stop();
  if (sim.elapsed < 4 || sim.over || sim.choices.isNotEmpty)
    throw StateError('Simulación interrumpida');
  return timer.elapsedMicroseconds / 120;
}

Map<String, Object> benchmark(int count) {
  // Exclude the cold VM sample. Report a median across the same encounter
  // to reduce background scheduler and JIT effects without platform cutoffs.
  _timeWave(count);
  final samples = List.generate(5, (_) => _timeWave(count))..sort();
  return {
    'enemies': count,
    'ticksPerSample': 120,
    'samples': samples.length,
    'medianElapsedMicrosecondsPerTick': samples[samples.length ~/ 2],
  };
}

Map<String, Object> balance(String difficulty, int seeds) {
  int wins = 0, kills = 0, wood = 0, gold = 0;
  for (int seed = 1; seed <= seeds; seed++) {
    final sim = Simulation(seed: seed, difficulty: difficulty);
    // Passive control case. Every difficulty can afford one archer, and
    // no enemy can be hit by the hero without a button press.
    if (!sim.build('archer', 2, 0)) {
      throw StateError('No se pudo construir la defensa inicial: $difficulty');
    }
    final initialWood = sim.resources['wood']!;
    final initialGold = sim.resources['gold']!;
    sim.skipDay();
    for (int t = 0; t < 120 && sim.night && !sim.over; t++) {
      sim.step(1);
      while (sim.choices.isNotEmpty) sim.choose(0);
    }
    if (sim.night && !sim.over)
      throw StateError('Asedio atascado: $difficulty / $seed');
    wins += sim.nightsSurvived;
    kills += sim.kills;
    wood += sim.resources['wood']! - initialWood;
    gold += sim.resources['gold']! - initialGold;
  }
  return {
    'difficulty': difficulty,
    'seeds': seeds,
    'strategy': 'oneArcherNoHeroInputs',
    'firstNightSurvival': wins / seeds,
    'meanKills': kills / seeds,
    'meanWoodIncome': wood / seeds,
    'meanGoldIncome': gold / seeds,
  };
}

void main() {
  const report = JsonEncoder.withIndent('  ');
  print(
    report.convert({
      'headless': [
        for (final n in [100, 500, 1000]) benchmark(n),
      ],
      'balance': [
        for (final difficulty in ['Aprendiz', 'Héroe', 'Pesadilla', 'Caos'])
          balance(difficulty, 12),
      ],
    }),
  );
}
