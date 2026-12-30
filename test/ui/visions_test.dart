import 'dart:ui' as ui;

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/domain/story.dart';
import 'package:last_altar/game/simulation.dart';
import 'package:last_altar/ui/journal.dart';
import 'package:last_altar/ui/visions.dart';
import 'package:material_ui/material_ui.dart' hide Simulation;

void main() {
  testWidgets('Las veinte ilustraciones tienen recortes distintos y locales', (
    tester,
  ) async {
    final sheets = {for (final v in Vision.values) v.asset};
    expect(sheets, hasLength(5));
    for (final path in sheets) {
      expect(
        Vision.values.where((v) => v.asset == path).map((v) => v.cell),
        unorderedEquals([0, 1, 2, 3]),
      );
      final size = await tester.runAsync(() async {
        final data = await rootBundle.load(path);
        final bytes = data.buffer.asUint8List(
          data.offsetInBytes,
          data.lengthInBytes,
        );
        expect(String.fromCharCodes(bytes, 8, 12), 'WEBP');
        final codec = await ui.instantiateImageCodec(bytes);
        final image = (await codec.getNextFrame()).image;
        final size = (image.width, image.height);
        image.dispose();
        codec.dispose();
        return size;
      });
      expect(size, (640, 640), reason: path);
    }
  });

  for (final allied in [true, false]) {
    final stance = allied ? 'aliada' : 'hostil';
    test(
      'Las 18 visiones se conservan al volver a la campaña con Atenea $stance',
      () {
        final sim = Simulation(seed: 42, difficulty: 'Héroe')..day = 101;
        final story = Chronicle(sim);
        final expected = {
          'spark': Vision.spark,
          'oracle': Vision.melia,
          'priest': Vision.tiron,
          'keeper': Vision.keeper,
          'guest': Vision.guest,
          'athena': Vision.athena,
          'zeus': Vision.spirit,
          'origin': Vision.origin,
          'traitor': Vision.traitor,
          'beast': Vision.beast,
          'otherworlds': Vision.custodian,
          'eclipse': Vision.persephone,
          'turn': allied ? Vision.ally : Vision.hostile,
          'return': Vision.returnZeus,
          'devastator': Vision.devastator,
          'abyss': Vision.abyss,
          'threshold': Vision.threshold,
          'dawn': Vision.incomplete,
        };
        for (final id in expected.keys) {
          final chapter = story.current!;
          expect(chapter.id, id);
          expect(Vision.forChapter(chapter), expected[id], reason: id);
          // Bury the tablet to keep reading without entering combat.
          expect(story.choose(id, allied && id != 'abyss' ? 0 : 1), isTrue);
        }
        expect(story.current, isNull);
        sim.affinity = allied ? -60 : 60;
        final restored = Chronicle(Simulation.fromJson(sim.toJson()));
        for (final entry in restored.entries) {
          final id = entry['id'];
          if (id == 'return') {
            expect(Vision.forEntry(entry) == Vision.reborn, allied);
          } else {
            expect(Vision.forEntry(entry), expected[id], reason: id);
          }
        }
        final meeting = story.entries.singleWhere((e) => e['id'] == 'turn');
        expect(meeting.remove('athenaAllied'), allied);
        final legacy = Chronicle(Simulation.fromJson(sim.toJson()));
        final prior = legacy.entries.singleWhere((e) => e['id'] == 'turn');
        expect(Vision.forEntry(prior), expected['turn']);
      },
    );
  }

  testWidgets('La regla del altar solo aparece al iniciar la campaña', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(568, 320);
    addTearDown(tester.view.reset);
    final sim = Simulation(seed: 42, difficulty: 'Héroe');
    final rule = find.text(
      'La única condición de derrota definitiva es que destruyan tu altar.',
    );
    final detail = find.text('Mientras siga en pie, puedes resucitar.');
    var closed = false;
    Widget open(Simulation game) => MaterialApp(
      home: Journal(sim: game, close: () => closed = true),
    );

    await tester.pumpWidget(open(sim));
    expect(tester.widget<Text>(rule).style?.fontWeight, FontWeight.bold);
    expect(rule.hitTestable(), findsOneWidget);
    expect(detail.hitTestable(), findsOneWidget);
    expect(
      tester.getBottomLeft(detail).dy,
      lessThan(tester.getTopLeft(find.text('La última chispa')).dy),
    );
    await tester.tap(find.text('Posponer'));
    expect(closed, isTrue);
    await tester.pumpWidget(const SizedBox.shrink());

    final resumed = Simulation.fromJson(sim.toJson());
    await tester.pumpWidget(open(resumed));
    expect(rule, findsNothing);
    expect(detail, findsNothing);
    expect(find.text('La última chispa'), findsOneWidget);
    expect(Chronicle(resumed).entries, isEmpty);
  });

  testWidgets('Ampliar el retrato y volver al diario no consume la decisión', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(568, 320);
    addTearDown(tester.view.reset);
    final sim = Simulation(seed: 42, difficulty: 'Héroe');
    var closes = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Journal(sim: sim, close: () => closes++),
      ),
    );
    await tester.tap(find.byType(VisionPortrait));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Cerrar ilustración'));
    await tester.pumpAndSettle();
    expect(closes, 0);
    expect(Chronicle(sim).entries, isEmpty);
    expect(Chronicle(sim).current?.id, 'spark');
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'En pantalla pequeña la tregua conserva el retrato del encuentro',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(568, 320);
      addTearDown(tester.view.reset);
      final sim = Simulation(seed: 42, difficulty: 'Héroe')..day = 55;
      final story = Chronicle(sim);
      while (story.current!.id != 'turn') {
        expect(story.choose(story.current!.id, 0), isTrue);
      }
      sim.affinity = -1;
      await tester.pumpWidget(
        MaterialApp(
          home: Journal(sim: sim, close: () {}),
        ),
      );
      final portrait = find.byType(VisionPortrait);
      expect(tester.widget<VisionPortrait>(portrait).vision, Vision.hostile);
      final choice = find.text('Negociar una tregua');
      await tester.ensureVisible(choice);
      await tester.pump();
      await tester.tap(choice);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(sim.affinity, 9);
      expect(find.text(story.entries.last['result']), findsOneWidget);
      expect(tester.widget<VisionPortrait>(portrait).vision, Vision.hostile);
      expect(tester.takeException(), isNull);
    },
  );
}
