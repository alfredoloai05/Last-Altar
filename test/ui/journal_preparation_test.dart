import 'package:material_ui/material_ui.dart' hide Simulation;
import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/game/simulation.dart';
import 'package:last_altar/ui/journal.dart';

void main() {
  testWidgets('El diario permite retomar las pistas hasta preparar el Néctar', (
    t,
  ) async {
    t.view.physicalSize = const Size(568, 320);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final sim = Simulation(seed: 473, difficulty: 'Héroe');
    Future<void> openGuide() async {
      await t.pumpWidget(
        MaterialApp(
          home: Journal(key: UniqueKey(), sim: sim, close: () {}),
        ),
      );
      await t.tap(find.bySemanticsLabel('Guía'));
      await t.pump();
    }

    sim.target(1, 4);
    sim.step(7);
    sim.setOutingHidden(true);
    await openGuide();
    expect(find.text('2/5'), findsOneWidget);
    expect(find.textContaining('Toca una roca'), findsOneWidget);
    await t.tap(find.text('Mostrar pistas'));
    await t.pump();
    expect(sim.showPreparation, isTrue);

    expect(sim.build('wall', 2, 0), isTrue);
    sim.target(-4, 2);
    sim.step(7);
    await openGuide();
    expect(find.text('4/5'), findsOneWidget);
    expect(find.textContaining('Rocío sagrado ×1'), findsOneWidget);
    expect(find.text('Ocultar pistas'), findsOneWidget);

    sim.gainIngredient('dew', 1);
    expect(sim.brew(nectarSlot), isTrue);
    await openGuide();
    expect(find.text('5/5'), findsOneWidget);
    expect(find.text('Guía completada'), findsOneWidget);
    expect(find.text('Ocultar pistas'), findsNothing);
    expect(t.takeException(), isNull);
  });
}
