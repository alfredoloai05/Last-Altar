import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/game/navigation.dart';
import 'package:last_altar/game/world.dart';

void main() {
  test('Hay dos vetas de Ceniza accesibles antes de llegar a la fragua', () {
    for (final seed in [
      0,
      1,
      405,
      240425,
      0x7fffffff,
      for (int i = 1; i <= 50; i++) i * 9173,
    ]) {
      final w = World(seed);
      final deposits = w.ashVeins;
      expect(deposits.toSet(), hasLength(2), reason: 'Semilla $seed');
      bool blocked(Cell p) =>
          p == (0, 0) ||
          const {'water', 'rock'}.contains(w.tile(p.$1, p.$2).land);
      Cell start = (1, 1);
      for (final p in deposits) {
        expect(w.tile(p.$1, p.$2), (land: 'ash', feature: 'iron'));
        expect(dist2(0, 0, p.$1, p.$2), inInclusiveRange(225, 400));
        expect(w.myths.containsKey(p), isFalse);
        expect(
          findPath(start, p, blocked),
          isNotEmpty,
          reason: 'Semilla $seed, veta $p',
        );
        start = p;
      }
      final forge = w.myths.entries
          .singleWhere((e) => e.value == 'hephaestus')
          .key;
      expect(
        findPath(start, forge, blocked),
        isNotEmpty,
        reason: 'Semilla $seed',
      );
    }
  });

  test('El afloramiento conserva caminos, lugares y mapas anteriores', () {
    for (final seed in [9, 34, 87, 144, 405]) {
      final original = World(seed, revision: 2);
      final w = World(seed, revision: 4);
      expect(original.ashVeins, isEmpty);
      expect(World(seed, revision: 1).ashVeins, isEmpty);
      expect(w.myths, original.myths);
      for (int x = -19; x <= 19; x++) {
        for (int y = -19; y <= 19; y++) {
          final before = original.tile(x, y);
          final after = w.tile(x, y);
          if (before == after) continue;
          expect(x.abs() > 14 || y.abs() > 14, isTrue);
          expect(specialties.containsKey(before.land), isTrue);
          expect(w.myths.containsKey((x, y)), isFalse);
          expect(after.land, 'ash');
          if (before.feature.isNotEmpty) expect(after.feature, before.feature);
        }
      }
    }
  });

  test(
    'La posición no cambia al cargar en otro orden o descartar regiones',
    () {
      final w = World(107)..tile(-15, 6);
      final expected = World(107).ashVeins;
      expect(w.ashVeins, expected);
      for (int i = 1; i <= 30; i++) {
        w.tile(i * World.side, 7);
      }
      for (final (x, y) in expected) {
        expect(w.tile(x, y), (land: 'ash', feature: 'iron'));
      }
      expect(w.regionCount, lessThanOrEqualTo(25));
    },
  );
}
