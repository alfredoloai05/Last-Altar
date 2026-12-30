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
    expect(find.text('Ocultar pistas'), findsOneWidget);
    expect(find.text('Gestos · 0/5'), findsOneWidget);
    await t.scrollUntilVisible(
      find.text('5/5'),
      130,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('5/5'), findsOneWidget);
    expect(find.text('Preparación completada'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets(
    'El diario mantiene los accesos opcionales con las pistas ocultas',
    (t) async {
      t.view.physicalSize = const Size(568, 320);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final sim = Simulation(seed: 405, difficulty: 'Héroe')
        ..setOutingHidden(true)
        ..night = true
        ..step(1 / 30)
        ..choose(0)
        ..step(4);
      sim.gain('iron', 6);
      bool closed = false;
      String? opened;
      await t.pumpWidget(
        MaterialApp(
          home: Journal(
            sim: sim,
            close: () {
              closed = true;
            },
            open: (route, {resident}) {
              opened = route;
            },
          ),
        ),
      );
      await t.tap(find.bySemanticsLabel('Guía'));
      await t.pump();
      final stock = {...sim.resources};
      await t.tap(find.text('Forja una espada'));
      expect(opened, 'forge');
      expect(sim.resources, stock);
      expect(sim.extra['lesson:forge'], isNull);
      expect(sim.moving, isFalse);
      await t.tap(find.text('Ir al santuario'));
      expect(closed, isTrue);
      expect(sim.moving, isTrue);
      sim.step(5);
      expect(sim.tripComplete, isTrue);
      expect(sim.outingHidden, isTrue);
    },
  );
}
