import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/game/simulation.dart';
import 'package:last_altar/game/world.dart';

void main() {
  test('Mismo generador y salida en cada modo sin ventajas ni nombres', () {
    for (final mode in ['Aprendiz', 'Héroe', 'Pesadilla', 'Caos']) {
      for (final v in [1, World.latest]) {
        final first =
            Simulation(seed: 2147483646, difficulty: mode, worldRevision: v)
              ..day = 45
              ..level = 8
              ..extra['name'] = 'Personal'
              ..extra['bag'] = [
                {'id': 7},
              ]
              ..resources['gold'] = 150;
        final code = AltarChallenge.fromRun(first.chronicle).code;
        expect(code, AltarChallenge.fromGame(first).code);
        expect(code, isNot(contains('Personal')));
        final fresh = AltarChallenge.parse(' ${code.toLowerCase()} ')!.start();
        final expected = Simulation(
          seed: first.seed,
          difficulty: mode,
          worldRevision: v,
        );
        expect(fresh.extra['bag'], isNull);
        expect(fresh.day, 1);
        expect(fresh.level, 1);
        expect(fresh.difficulty, mode);
        expect(fresh.resources, expected.resources);
        expect(fresh.altarHp, expected.altarHp);
        expect(fresh.toJson()['worldRevision'], v);
        for (var i = -25; i < 25; i += 2) {
          expect(fresh.terrain(i, 3), first.terrain(i, 3));
          expect(fresh.feature(i, 3), first.feature(i, 3));
        }
      }
    }
  });
  test('Se rechazan erratas, versiones futuras y datos ajenos', () {
    final code = AltarChallenge.fromGame(
      Simulation(seed: 12, difficulty: 'Héroe'),
    ).code;
    for (final bad in [
      '',
      'LA1',
      'LA1-5-X-0-00',
      code.replaceFirst('H', 'P'),
      code.replaceFirst('LA1', 'LA2'),
      code + '0',
      'a' * 200,
      code.replaceFirst('-5-', '-77-'),
    ]) {
      expect(AltarChallenge.parse(bad), isNull, reason: bad);
    }
  });
}
