import 'package:material_ui/material_ui.dart' hide Simulation;
import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/domain/story.dart';
import 'package:last_altar/game/simulation.dart';
import 'package:last_altar/ui/journal.dart';

Simulation _start() => Simulation(seed: 42, difficulty: 'Héroe');

void main() {
  test(
    'Posponer o completar no repite la invitación ni duplica la recompensa',
    () {
      final sim = _start();
      final story = Chronicle(sim);
      expect(hasNewChapter(sim), isTrue);
      story.postpone();
      expect(hasNewChapter(sim), isFalse);
      expect(story.entries, isEmpty);
      sim.day = 2;
      expect(hasNewChapter(sim), isTrue);
      final wood = sim.resources['wood']!;
      expect(story.choose('spark', 0), isTrue);
      expect(sim.resources['wood'], wood + 24);
      expect(story.choose('spark', 0), isFalse);
      expect(hasNewChapter(sim), isFalse);
      final restored = Simulation.fromJson(sim.toJson());
      expect(hasNewChapter(restored), isFalse);
      expect(
        Chronicle(restored).entries.single['decision'],
        'Jurar protección a los mortales',
      );
      restored.day = 3;
      expect(hasNewChapter(restored), isTrue);
      restored.night = true;
      expect(hasNewChapter(restored), isFalse);
    },
  );

  for (final affinity in [-100, 0, 100]) {
    test(
      'Destino persistente y supervivencia posterior con afinidad $affinity',
      () {
        final sim = _start()
          ..day = 101
          ..affinity = affinity;
        final story = Chronicle(sim);
        while (story.current!.id != 'dawn') {
          final id = story.current!.id;
          expect(story.choose(id, id == 'abyss' ? 1 : 0), isTrue);
        }
        sim.affinity = affinity;
        final end = story.current!;
        expect(end.options.length, affinity == 0 ? 3 : 2);
        final hp = sim.maxHp, altar = sim.altarMax;
        expect(story.choose('dawn', affinity == 0 ? 2 : 0), isTrue);
        expect(story.ending, isNotNull);
        expect(sim.maxHp > hp || sim.altarMax > altar, isTrue);
        final fresh = Simulation.fromJson(sim.toJson());
        expect(Chronicle(fresh).ending, story.ending);
        fresh.day++;
        expect(hasNewChapter(fresh), isFalse);
        fresh.skipDay();
        expect(fresh.night, isTrue);
        expect(fresh.over, isFalse);
      },
    );
  }

  test('La invocación del Vacío tiene consecuencias en la simulación', () {
    final sim = _start()..day = 90;
    final story = Chronicle(sim);
    while (story.current!.id != 'abyss') {
      expect(story.choose(story.current!.id, 1), isTrue);
    }
    expect(story.choose('abyss', 0), isTrue);
    expect(sim.units.single.type, 'abyss');
    expect(sim.bossAlive, isTrue);
    expect(hasNewChapter(sim), isFalse);
  });

  testWidgets(
    'El diario registra la decisión, permite leerla y consultar el bestiario',
    (tester) async {
      final sim = _start();
      sim.extra['bestiary'] = ['hydra', 'hydra', 'abyss'];
      var dismissed = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Journal(sim: sim, close: () => dismissed++),
        ),
      );
      await tester.tap(find.text('Jurar protección a los mortales'));
      await tester.pump();
      expect(sim.affinity, 10);
      await tester.tap(find.text('Crónicas'));
      await tester.pump();
      expect(find.textContaining('La última chispa'), findsOneWidget);
      await tester.tap(find.text('Bestiario'));
      await tester.pump();
      expect(find.text('Hidra'), findsOneWidget);
      expect(find.text('Vacío Primordial'), findsOneWidget);
      await tester.tap(find.text('Volver'));
      expect(dismissed, 1);
      expect(tester.takeException(), isNull);
    },
  );
}
