import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Simulation;
import 'package:last_altar/game/simulation.dart';
import 'package:last_altar/ui/settlement.dart';

void main() {
  testWidgets('Del cuartel a la mina sin duplicar el turno de Doros', (
    t,
  ) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(568, 320);
    addTearDown(t.view.reset);
    final s = Simulation(seed: 417, difficulty: 'Héroe');
    s.resources.updateAll((k, v) => 100);
    s.visit('village');
    s.step(6);
    expect(s.build('house', 2, 0), isTrue);
    expect(s.build('mine', -2, 0), isTrue);
    final mine = s.structures.last;
    s.day = 6;
    s.resources.updateAll((key, value) => 200);
    expect(s.welcome(Settler.doros), isTrue);
    expect(s.setWork(Settler.doros, mine), isTrue);
    expect(s.build('barracks', 3, 0), isTrue, reason: s.message);
    final barracks = s.structures.last;
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SettlementPanel(sim: s, initialPost: barracks, close: () {}),
        ),
      ),
    );
    Future<void> tap(String label) async {
      final f = find.text(label);
      await t.ensureVisible(f);
      await t.pump();
      await t.tap(f);
      await t.pump();
    }

    expect(
      find.textContaining('Mina (-2, 0) perderá el bono de +25 %'),
      findsOneWidget,
    );
    expect(s.workerAt(mine), Settler.doros);
    expect(s.workerAt(barracks), isNull);
    await tap('Movilizar a Doros');
    expect(find.textContaining('En armas 1 de 1'), findsOneWidget);
    expect(s.workerAt(mine), isNull);
    expect(s.workerAt(barracks), Settler.doros);
    await tap('Volver');
    await tap('Mina · -2, 0');
    expect(
      find.textContaining('se quedará sin guardia nocturna'),
      findsOneWidget,
    );
    expect(s.mobilized(Settler.doros), isTrue);
    await tap('Devolver a Doros al trabajo');
    expect(s.mobilized(Settler.doros), isFalse);
    expect(s.workerAt(mine), Settler.doros);
    expect(s.workerAt(barracks), isNull);
    expect(s.residents, [Settler.doros]);
    expect(t.takeException(), isNull);
  });
}
