import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/game/simulation.dart';

Simulation _dawn(int day) {
  final sim = Simulation(seed: 35, difficulty: 'Héroe');
  if (day > 1) {
    sim
      ..day = day - 1
      ..night = true
      ..step(1 / 30)
      ..choose(0);
  }
  return sim;
}

void main() {
  test(
    'cada amanecer aplica la duración del tramo y el ocaso su proporción',
    () {
      const seconds = {
        1: 150,
        2: 162,
        3: 168,
        4: 174,
        5: 180,
        6: 240,
        10: 240,
        11: 300,
        15: 300,
        16: 360,
        20: 360,
        21: 420,
        25: 420,
        39: 420,
        40: 450,
        54: 450,
        55: 480,
        69: 480,
        70: 510,
        84: 510,
        85: 540,
        99: 540,
        100: 570,
        105: 570,
        124: 570,
        125: 600,
        145: 600,
        1000: 600,
      };
      for (final MapEntry(key: day, value: duration) in seconds.entries) {
        final sim = _dawn(day);
        expect(sim.day, day);
        expect(sim.phaseLeft, duration, reason: 'Día $day');
        expect(sim.dayProgress, 0);
        sim.skipDay();
        final night = day <= 5 ? 50 + day * 3 : duration / 3;
        final eclipse = day % 50 == 0;
        expect(sim.nightEvent == 'Eclipse', eclipse);
        final window = night * (eclipse ? 1.6 : 1);
        expect(sim.phaseLeft, closeTo(window, 1e-8), reason: 'Noche $day');
        expect(sim.toJson()['spawnDuration'], closeTo(window * .82, 1e-8));
      }
    },
  );

  test(
    'subir de nivel y reanudar no cambian la luz ni la hora de la noche',
    () {
      final sim = _dawn(40)..phaseLeft = 225;
      final sky = sim.weather;
      sim
        ..gainXp(sim.xpNext)
        ..choose(0);
      final loaded = Simulation.fromJson(jsonDecode(jsonEncode(sim.toJson())));
      expect(loaded.level, 2);
      expect(loaded.dayLength, 450);
      expect(loaded.phaseLeft, 225);
      expect(loaded.dayProgress, .5);
      expect(loaded.weather, sky);
      loaded
        ..phaseLeft = 1 / 30
        ..step(1 / 30);
      expect(loaded.night, isTrue);
      expect(loaded.phaseLeft, 150);
      expect(loaded.dayProgress, 1);
    },
  );

  test('prever la invasión respeta la llama y no consume azar', () {
    final sim = _dawn(10);
    final before = sim.toJson();
    expect(sim.invasionSize(), 46);
    expect(sim.invasionSize(bloodMoon: true), 64);
    expect(sim.toJson(), before);
    expect(sim.setFlame(5), isTrue);
    expect(sim.invasionSize(), 74);
    sim.skipDay();
    expect(sim.toJson()['totalWave'], 74);
  });

  test('la primera carga conserva el progreso de día y nivel anterior', () {
    final legacy = _dawn(25).toJson()
      ..remove('dayLength')
      ..remove('xpNext')
      ..['phaseLeft'] = 150.0
      ..['xp'] = 40;
    final s = Simulation.fromJson(legacy);
    expect(s.phaseLeft, 210);
    expect(s.dayProgress, .5);
    expect(s.xp, 55);
    expect(s.xpNext, 110);
    final twice = Simulation.fromJson(s.toJson());
    expect(twice.xp, s.xp);
    expect(twice.phaseLeft, s.phaseLeft);
    legacy['night'] = true;
    expect(Simulation.fromJson(legacy).phaseLeft, 150);
  });

  test('el turno de mina conserva su producción al alargar el día 25', () {
    final s = _dawn(25);
    s.resources.addAll(s.cost('mine'));
    expect(s.build('mine', 2, 0), isTrue);
    final start = s.resources['iron']!;
    s.step(s.phaseLeft - .1);
    // 300 segundos de trabajo con el bono de 15 % en 420 segundos de luz.
    expect(s.resources['iron']! - start, 11);
  });

  test('se premia el combate manual y se frena el ascenso pasivo', () {
    final s = _dawn(1);
    s.units.add(Unit('skeleton', 2, 1, 1));
    expect(s.attack(), isTrue);
    expect(s.xp, 5);
    expect(s.build('archer', 2, 0), isTrue);
    s.units.add(Unit('skeleton', 3, 0, 1));
    s.step(1);
    expect(s.kills, 2);
    expect(s.xp, 5 + 4 + 1);
    s.gainXp(70);
    expect(s.level, 1);
    s.gainXp(30);
    expect(s.level, 2);
    expect(s.xpNext, 140);
  });
}
