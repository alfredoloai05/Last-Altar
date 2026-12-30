import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/game/simulation.dart';

Simulation _resume(Simulation sim) =>
    Simulation.fromJson(jsonDecode(jsonEncode(sim.toJson())));

Simulation _rise(Simulation sim) {
  sim
    ..night = true
    ..step(1 / 30);
  expect(sim.choosingDawn, isTrue);
  expect(sim.choices, hasLength(3));
  expect(sim.startTrip(), isFalse);
  return sim
    ..choose(0)
    ..step(4);
}

void _sealShrine(Simulation sim) {
  for (final (x, y) in [(4, 3), (5, 2), (6, 3), (5, 4)]) {
    expect(sim.build('wall', x, y), isTrue);
  }
}

void main() {
  test(
    'El alba solo propone un viaje. El jugador puede cancelarlo y reanudarlo',
    () {
      for (final seed in [1, 4, 405, 817, 240425]) {
        final s = _rise(Simulation(seed: seed, difficulty: 'Héroe'));
        expect(s.dawnTrip, DawnTrip.shrine);
        expect(s.canRide, isFalse);
        expect(s.moving, isFalse);
        expect(s.startTrip(), isTrue);
        s.step(.25);
        s.move(-1, 0);
        expect(s.targetX, isNull);
        s.move(0, 0);
        expect(s.tripComplete, isFalse);
        expect(s.startTrip(), isTrue);
        s.step(.15);
        final loaded = _resume(s)..step(5);
        expect(loaded.tripComplete, isTrue);
        expect(loaded.canRide, isTrue);
        expect(loaded.pets, isEmpty);
        expect(loaded.noticeAction, NoticeAction.companions);
        expect(_resume(loaded).startTrip(), isFalse);
        expect(_resume(loaded).dawnTrip, DawnTrip.shrine);
      }
    },
  );

  test('Si ya visitó el santuario o lo tapó, la guía sugiere la aldea', () {
    for (final blocked in [true, false]) {
      final s = Simulation(seed: 405, difficulty: 'Héroe');
      if (blocked) {
        _sealShrine(s);
      } else {
        expect(s.visit('shrine'), isTrue);
        s.step(4);
        expect(s.canRide, isTrue);
      }
      _rise(s);
      expect(s.dawnTrip, DawnTrip.village);
      expect(s.startTrip(), isTrue);
      s.step(8);
      expect(s.tripComplete, isTrue);
      expect(s.refugees, isNotEmpty);
      expect(s.residents, isEmpty);
    }
  });

  test('No repite visitas hechas por adelantado ni ignora la niebla', () {
    final s = Simulation(seed: 405, difficulty: 'Héroe');
    for (final site in ['shrine', 'village']) {
      expect(s.visit(site), isTrue);
      s.step(9);
    }
    expect(_rise(s).dawnTrip, isNull);
    final data = Simulation(seed: 405, difficulty: 'Héroe').toJson();
    data['known'] = [
      [1, 1],
      [5, 3],
    ];
    final isolated = Simulation.fromJson(data);
    expect(_rise(isolated).dawnTrip, isNull);
    expect(isolated.startTrip(), isFalse);
  });

  test(
    'Revalida el camino y el peligro al tocar sin mover ni teletransportar',
    () {
      final s = _rise(Simulation(seed: 405, difficulty: 'Héroe'));
      s.units.add(Unit('skeleton', 1, 2, 90));
      expect(s.startTrip(), isFalse);
      s.units.clear();
      _sealShrine(s);
      final before = (s.x, s.y);
      expect(s.startTrip(), isFalse);
      expect(s.message, contains('Sin ruta'));
      expect(s.targetX, isNull);
      expect((s.x, s.y), before);
      expect(s.tripComplete, isFalse);
    },
  );

  test('Si el héroe revive de día la expedición se calcula desde el altar', () {
    final s = Simulation(seed: 405, difficulty: 'Héroe')
      ..respawn = 3
      ..hp = 0;
    _rise(s);
    expect(s.respawn, 0);
    expect(s.dawnTrip, DawnTrip.shrine);
    expect(s.moving, isFalse);
  });
}
