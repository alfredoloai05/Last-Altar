import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/game/simulation.dart';

Simulation _campaign(int day, [String difficulty = 'Héroe']) {
  final s = Simulation(seed: 144, difficulty: difficulty)..day = day;
  s.phaseLeft = s.dayLength;
  return s;
}

void _explore(Simulation s) {
  s.move(1, 0);
  s.step(3.4);
  s.move(0, 0);
  expect(s.x, greaterThan(8));
}

void main() {
  test('El primer día y el refugio están a salvo. No se acumulan rondas', () {
    final first = _campaign(1);
    _explore(first);
    first.step(first.phaseLeft - .1);
    expect(first.units, isEmpty);
    expect(first.hp, first.maxHp);

    final home = _campaign(2);
    home.step(home.dayLength * .8);
    expect(home.units, isEmpty);
    _explore(home);
    home.step(home.phaseLeft - .1);
    expect(home.units, isEmpty);
    home.skipDay();
    expect(home.units, isEmpty);
  });

  test(
    'El 5 % de la invasión normal se reparte en encuentros individuales',
    () {
      for (final mode in ['Aprendiz', 'Héroe', 'Pesadilla']) {
        final s = _campaign(25, mode);
        _explore(s);
        final before = s.toJson()['rng'];
        var total = 0;
        while (s.phaseLeft > 1) {
          s.step(1);
          if (s.units.isEmpty) continue;
          final scout = s.units.single;
          expect(scout.guardian, isTrue);
          expect(scout.boss, isFalse);
          expect(scout.rank, 25);
          expect(s.revealed(scout.x.round(), scout.y.round()), isTrue);
          expect(s.hp, s.maxHp);
          total++;
          scout.hp = 0;
        }
        expect(total, (s.invasionSize() * .05).round());
        expect(s.toJson()['rng'], before);
        expect(s.altarHp, s.altarMax);
      }
    },
  );

  test('Guardar antes y después del encuentro conserva una sola ronda', () {
    final s = _campaign(2);
    _explore(s);
    final resumed = Simulation.fromJson(s.toJson());
    while (s.units.isEmpty && s.phaseLeft > 1) {
      s.step(.1);
      resumed.step(.1);
    }
    final scout = s.units.single;
    expect((scout.x - s.x).abs() + (scout.y - s.y).abs(), greaterThan(5));
    expect(resumed.units.single.toJson(), scout.toJson());
    final after = Simulation.fromJson(resumed.toJson());
    expect(after.units.single.guardian, isTrue);
    after.units.single.hp = 0;
    after.step(after.phaseLeft - .1);
    expect(after.units, isEmpty);
    expect(after.hp, after.maxHp);
  });

  test('No se suma otra patrulla a una emboscada ni se bloquea el alba', () {
    final s = _campaign(11);
    _explore(s);
    final guardian = Unit('skeleton', s.x + 1, s.y, 100)
      ..guardian = true
      ..cd = 1000;
    s.units.add(guardian);
    s.step(s.phaseLeft - .1);
    expect(s.units, [guardian]);
    s.skipDay();
    final end = Simulation.fromJson(s.toJson()..['remaining'] = 0);
    end.step(.1);
    expect(end.night, isFalse);
    expect(end.day, 12);
  });
}
