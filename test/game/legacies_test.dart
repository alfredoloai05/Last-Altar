import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/domain/workshop.dart';
import 'package:last_altar/game/simulation.dart';

Simulation _newGame() => Simulation(seed: 724, difficulty: 'Héroe');
Simulation _roundTrip(Simulation s) =>
    Simulation.fromJson(jsonDecode(jsonEncode(s.toJson())));

void main() {
  test('El cambio de fase nunca mueve una zona que ya ha sido anunciada', () {
    for (final kind in [
      'minotaur',
      'hydra',
      'medusa',
      'hades',
      'titan',
      'abyss',
    ]) {
      final s = _newGame()
        ..x = 8
        ..y = 8;
      final u = Unit(kind, 4, 0, 600, boss: true)..special = 0;
      s.units.add(u);
      s.step(.05);
      expect(u.wind, greaterThan(0));
      u.hp = 304;
      s.step(.05);
      expect(u.phase, 1);
      expect(u.flanks, isEmpty);
      s.step(1.52);
      expect(u.phase, 2);
      u.special = 0;
      s.step(.10);
      expect(u.wind, greaterThan(0));
      final side = u.flanks.single;
      final r = _roundTrip(s);
      final b = r.units.first;
      expect(b.phase, 2);
      expect(b.flanks.single, side);
      r.x = side.$1;
      r.y = side.$2;
      b.hp = 130;
      r.step(.1);
      expect(b.phase, 2);
      r.step(1.13);
      expect(r.hp, lessThan(r.maxHp), reason: kind);
      r.step(.1);
      expect(b.phase, 3, reason: kind);
      expect(b.flanks, hasLength(2));
    }
  });

  test(
    'Dedicación, bonificación por pareja y trío, desgaste y pérdida de pieza',
    () {
      for (final dedication in Regalia.values) {
        final s = _newGame();
        final w = Workshop(s)
          ..equipStarterSword()
          ..create(10, 1)
          ..create(12, 1);
        w.equip(w.bag[1]);
        w.equip(w.bag[2]);
        final start = Map.of(s.resources);
        expect(w.dedicate(w.bag.first, dedication), contains('día'));
        expect(s.resources, start);
        s.day = 6;
        s.resources.updateAll((k, v) => 64);
        final before = Map.of(s.extra);
        for (final item in w.bag) {
          expect(w.dedicate(item, dedication), contains('consagrada'));
          expect(w.dedicate(item, dedication), contains('ya tiene'));
        }
        expect(w.setCount(dedication), 3);
        final r = _roundTrip(s);
        final rw = Workshop(r)..refresh();
        final (a, b) = switch (dedication) {
          Regalia.aegis => ('armor', 'engineering'),
          Regalia.hunt => ('crit', 'haste'),
          Regalia.oracle => ('magic', 'regen'),
        };
        expect(r.extra[a], greaterThan(before[a]));
        expect(r.extra[b], greaterThan(before[b]));
        rw.bag.first['life'] = 0;
        rw.refresh();
        expect(rw.setCount(dedication), 2);
        expect(r.extra[b], before[b]);
        rw.equip(rw.bag[1]);
        expect(rw.setCount(dedication), 1);
        expect(r.extra[a], lessThanOrEqualTo(before[a]));
      }
    },
  );

  test(
    'Una maestría depende de las dos habilidades aprendidas en esta campaña',
    () {
      final s = _newGame();
      for (final m in masteries.entries) {
        final skills = s.extra['learned'] as List;
        skills.add(m.value.$1);
        expect(s.mastered(m.key), false);
        skills.add(m.value.$2);
        expect(s.mastered(m.key), true);
        expect(s.sacrificeSkill(), true);
        expect(s.mastered(m.key), false);
        skills.add(m.value.$2);
      }
      s.units.add(Unit('golem', 2, 1, 800));
      final r = _roundTrip(s)..cast(1);
      expect(r.energy, 76);
      expect(r.mastered('Hechicero'), true);
      expect(_newGame().mastered('Hechicero'), false);
    },
  );

  test('Una runa de arma a distancia solo cuenta el blanco principal', () {
    final s = _newGame();
    s.gainIngredient('shard', 2);
    final w = Workshop(s)..create(4, 0);
    w.equip(w.bag.first);
    s.inscribe(inscriptions[1]);
    s.energy = 30;
    s.units.add(Unit('runner', 3, 1, 1000));
    s.attack();
    expect(s.energy, 33);
    s.cast(1);
    expect(s.energy, 5);
  });

  test(
    'El nivel de llama cambia la invasión, y las oleadas especiales siempre se anuncian',
    () {
      final forecasts = <String>{};
      for (int day = 6; day <= 90; day += 6) {
        final normal = _newGame()..day = day;
        final test = _roundTrip(normal);
        final omen = test.forecast;
        forecasts.add(omen);
        test.setFlame(5);
        normal.skipDay();
        test.skipDay();
        expect(test.nightEvent, omen);
        expect(
          test.toJson()['remaining'],
          greaterThan(normal.toJson()['remaining']),
        );
        expect(test.omenHint, isNotEmpty);
      }
      expect(forecasts, containsAll(['Asedio', 'Cacería', 'Marea ósea']));
    },
  );
}
