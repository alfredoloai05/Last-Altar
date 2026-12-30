import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Simulation;
import 'package:last_altar/game/simulation.dart';
import 'package:last_altar/ui/explore.dart';
import 'package:last_altar/ui/journal.dart';
import 'package:last_altar/ui/sanctum.dart';

void main() {
  for (final size in [const Size(568, 320), const Size(852, 393)]) {
    testWidgets('Objetivos, mapa, diario y recompensa en $size', (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = size;
      addTearDown(t.view.reset);
      final s = Simulation(seed: 405, difficulty: 'Héroe');
      final salve = vows.singleWhere((v) => v.id == 'salve');
      String page = 'play';
      void open(String destination, {Settler? resident}) => page = destination;
      void close() => page = 'play';
      Future<void> show(Widget panel) async {
        await t.pumpWidget(MaterialApp(home: Scaffold(body: panel)));
        await t.pumpAndSettle();
      }

      Future<void> tap(Finder control) async {
        await t.ensureVisible(control);
        await t.pumpAndSettle();
        await t.tap(control);
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
      }

      Widget goals() =>
          Sanctum(sim: s, start: 'goals', open: open, close: close);

      await show(goals());
      await tap(find.text('Fijar objetivo'));
      expect(s.pinnedVow, same(vows.first));
      await tap(find.text(salve.title).first);
      await tap(find.text('Fijar este'));
      expect(s.pinnedVow, same(salve));
      await tap(find.text('Ver ruta'));
      expect(page, 'map');
      expect(s.moving, isFalse);

      await show(ExplorePanel(sim: s, pets: false, open: open, close: close));
      expect(find.text(salve.task), findsOneWidget);
      expect(find.text('0/1'), findsOneWidget);
      expect(s.moving, isFalse);
      await tap(find.text('Centrar'));
      await tap(find.text('Volver al objetivo'));
      await tap(find.text('Seguir ruta'));
      expect(page, 'play');
      expect(s.moving, isTrue);
      s.step(4);
      expect(s.stock('dew'), greaterThan(0));

      await show(Journal(sim: s, open: open, close: close));
      await tap(
        size.width < 620
            ? find.bySemanticsLabel('Objetivos')
            : find.text('Objetivos'),
      );
      expect(find.text('Objetivo fijado'), findsOneWidget);
      await tap(find.text('Preparar Néctar'));
      expect(page, 'nectar');
      expect(s.earned(salve), isFalse);
      await show(Sanctum(sim: s, start: page, open: open, close: close));
      await tap(find.text('Preparar y equipar'));
      expect(s.earned(salve), isTrue);
      await tap(find.text('Objetivos'));
      await tap(find.text('Cobrar recompensa'));
      expect(s.fulfilled(salve), isTrue);
      expect(s.pinnedVow, isNull);
      expect(s.claimVow(salve), isFalse);
    });
  }

  testWidgets('El mapa vuelve a Compañeros sin reabrir el panel', (t) async {
    final s = Simulation(seed: 405, difficulty: 'Héroe')
      ..pinVow(vows.singleWhere((v) => v.id == 'pact'));
    expect(s.visit('shrine'), isTrue);
    s.step(4);
    final opened = <String>[];
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ExplorePanel(
            sim: s,
            pets: true,
            open: opened.add,
            close: () {},
          ),
        ),
      ),
    );
    await t.tap(find.text('Mapa'));
    await t.pumpAndSettle();
    expect(find.text('Mapa del mundo'), findsOneWidget);
    await t.tap(find.text('Cuidar criatura'));
    await t.pumpAndSettle();
    expect(find.text('Rescatar · 2 hierbas'), findsOneWidget);
    expect(opened, isEmpty);
  });

  testWidgets('La niebla oculta la ubicación de un santuario aislado', (
    t,
  ) async {
    final data = Simulation(seed: 405, difficulty: 'Héroe').toJson()
      ..['known'] = [
        [1, 1],
        [2, 1],
      ];
    final s = Simulation.fromJson(data)
      ..pinVow(vows.singleWhere((v) => v.id == 'pact'));
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ExplorePanel(sim: s, pets: false, close: () {}),
        ),
      ),
    );
    expect(find.textContaining('Borde de la niebla'), findsOneWidget);
    expect(find.textContaining('5, 3'), findsNothing);
    expect(find.text('Explorar el borde'), findsOneWidget);
    expect(s.moving, isFalse);
    expect(s.canRide, isFalse);
  });
}
