import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/game/simulation.dart';
import 'package:last_altar/game/world.dart' show hashCell;

Simulation _reload(Simulation s) =>
    Simulation.fromJson(jsonDecode(jsonEncode(s.toJson())));

void _arrivalsAtDawn(Simulation s, int day) {
  s.day = day - 1;
  s.night = true;
  s.step(.04);
  expect(s.day, day);
  s.choose(0);
}

void main() {
  for (final seed in [417, 405, 796]) {
    test(
      'Conserva las doce primeras visitas y amplía hasta 24 sin repetir · $seed',
      () {
        var s = Simulation(seed: seed, difficulty: 'Héroe');
        s.resources.updateAll((k, v) => 200);
        for (final x in [-2, 2]) {
          for (final y in [0, 1]) {
            s.structures.add(Structure('house', x, y, 160)..level = 5);
          }
        }
        expect(s.beds, 24);
        final original = Settler.values.take(12).toList();
        final seen = <Settler>{};
        for (var i = 0; i < 24; i++) {
          _arrivalsAtDawn(s, 3 * (i + 1));
          final newcomer = s.refugees.single;
          if (i < 12) {
            // Replay the exact draw on the old twelve-person list.
            final expected = original.removeAt(
              hashCell(i, 71, seed) % original.length,
            );
            expect(newcomer, expected);
          } else {
            expect(newcomer.index, greaterThanOrEqualTo(12));
          }
          expect(seen.add(newcomer), isTrue);
          if (i == 10 || i == 11 || i == 16) s = _reload(s);
          expect(s.welcome(newcomer), isTrue);
        }
        _arrivalsAtDawn(s, 75);
        expect(s.refugees, isEmpty);
        expect(_reload(s).residents.toSet(), seen);
        expect(seen.map((p) => p.title).toSet(), hasLength(24));
        expect(seen.map((p) => p.profession).toSet(), hasLength(24));
        expect(seen.map((p) => p.story).toSet(), hasLength(24));
        for (final p in seen) {
          expect(p.specialties, hasLength(2));
          expect(p.specialties.every(workplaces.containsKey), isTrue);
        }
      },
    );
  }
}
