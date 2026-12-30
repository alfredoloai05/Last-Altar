import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/game/simulation.dart';
import 'package:last_altar/ui/explore.dart';
import 'package:material_ui/material_ui.dart' hide Simulation;

void main() {
  for (final size in [const Size(568, 320), const Size(852, 393)]) {
    testWidgets(
      'Elige tierra y aire, cambia de orden y deja una plaza vacía en $size',
      (t) async {
        t.view.devicePixelRatio = 1;
        t.view.physicalSize = size;
        addTearDown(t.view.reset);
        final s = Simulation(seed: 405, difficulty: 'Héroe')..canRide = true;
        for (final (id, name) in [
          ('wolf', 'Argos'),
          ('eagle', 'Ícaro'),
          ('lion', 'Helios'),
        ]) {
          s.recruit(id);
          s.renamePet(s.pets.last, name);
        }
        await t.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: ExplorePanel(sim: s, pets: true, close: () {}),
            ),
          ),
        );
        Future<void> tap(Finder control) async {
          await t.ensureVisible(control);
          await t.pumpAndSettle();
          await t.tap(control);
          await t.pumpAndSettle();
          expect(t.takeException(), isNull);
        }

        expect(find.text('Guarnición · 1'), findsOneWidget);
        // No explicit selection yet. Dismissing the first companion must
        // not leave a second dismissal button over the airborne one.
        await tap(find.text('Enviar a la guarnición'));
        expect(find.text('Enviar a la guarnición'), findsNothing);
        expect(s.escort(CompanionSlot.air)!.title, 'Ícaro');
        await tap(find.text('Elegir · Tierra'));
        expect(s.escort(CompanionSlot.land)!.title, 'Argos');
        await tap(find.bySemanticsLabel('Tierra · Helios'));
        expect(find.textContaining('Argos regresa'), findsOneWidget);
        expect(s.escort(CompanionSlot.land)!.title, 'Argos');
        await tap(find.text('Elegir · Tierra'));
        expect(s.escort(CompanionSlot.land)!.title, 'Helios');
        expect(s.garrison.single.title, 'Argos');
        await tap(find.text('Atacar'));
        expect(find.textContaining('9 casillas'), findsOneWidget);
        await tap(find.text('Permanecer'));
        expect(find.textContaining('1,28 casillas'), findsOneWidget);
        await tap(find.text('Seguir'));
        expect(s.pets.last.order, 'Seguir');
        await tap(find.text('Enviar a la guarnición'));
        expect(s.escort(CompanionSlot.land), isNull);
        expect(s.escort(CompanionSlot.air)!.title, 'Ícaro');
        expect(find.text('Guarnición · 2'), findsOneWidget);
        await tap(find.text('Vínculo · 0'));
        expect(find.textContaining('Afinidad 0 · Físico'), findsOneWidget);
        expect(find.text('Rugido'), findsOneWidget);
      },
    );
  }
  testWidgets(
    'La primera adopción explica el destino y permite dar un nombre',
    (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(568, 320);
      addTearDown(t.view.reset);
      final s = Simulation(seed: 405, difficulty: 'Héroe')..extra['taming'] = 1;
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ExplorePanel(sim: s, pets: true, close: () {}),
          ),
        ),
      );
      for (final text in [
        'Rescatar · 2 hierbas',
        'Domesticar',
        'Poner nombre',
      ]) {
        final control = find.text(text);
        await t.ensureVisible(control);
        await t.pumpAndSettle();
        await t.tap(control);
        await t.pumpAndSettle();
      }
      await t.enterText(find.byType(TextFormField), 'Argos');
      await t.tap(find.text('Guardar'));
      await t.pumpAndSettle();
      expect(s.escort(CompanionSlot.land)!.title, 'Argos');
      expect(t.takeException(), isNull);
    },
  );
}
