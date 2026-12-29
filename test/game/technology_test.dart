import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/game/simulation.dart';

void main() {
  test(
    'El prisma se desbloquea al alba, se conserva y solo funciona de día',
    () {
      final s = Simulation(seed: 454, difficulty: 'Héroe');
      expect(s.build('prism', 2, 0), isFalse);
      s.day = 3;
      expect(s.build('prism', 2, 0), isTrue);
      s.step(.1);
      expect(s.resources['crystal'], 9);
      expect(s.structures.last.wear, closeTo(.025, .001));
      final later = Simulation.fromJson(s.toJson())..day = 11;
      later.structures.last.cd = 0;
      later.step(.1);
      expect(later.structures.last.wear, closeTo(.04, .001));
      expect(later.structures.last.cd, lessThan(37));
      later.skipDay();
      later.structures.last.cd = 0;
      later.step(.1);
      expect(later.resources['crystal'], 10);
    },
  );
}
