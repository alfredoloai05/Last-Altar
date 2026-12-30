import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Simulation;
import 'package:last_altar/game/simulation.dart';
import 'package:last_altar/ui/explore.dart';

void main() {
  testWidgets(
    'Desde Mapa se sigue la pista, se viaja y se descifra el sello en móvil',
    (t) async {
      final sim = Simulation(seed: 72, difficulty: 'Héroe');
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(568, 320);
      addTearDown(t.view.reset);
      var closed = false;
      Future<void> open({bool discovery = false}) async {
        await t.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: ExplorePanel(
                key: ValueKey(discovery),
                sim: sim,
                pets: false,
                discoveries: discovery,
                close: () => closed = true,
              ),
            ),
          ),
        );
        await t.pump();
      }

      Future<void> tap(String name) async {
        await t.tap(find.text(name));
        await t.pump();
      }

      await open();
      await tap('Leyendas');
      expect(find.text('Jardín de Perséfone'), findsOneWidget);
      await tap('Ir al lugar');
      expect(closed, isTrue);
      sim.step(9);
      expect(sim.noticeAction, NoticeAction.discovery);
      await open(discovery: true);
      await tap('Brote');
      expect(find.textContaining('El sello se apaga'), findsOneWidget);
      await tap('Semilla');
      await tap('Brote');
      await tap('Flor');
      expect(sim.legendSolved('persephone'), isTrue);
      expect(find.text('Sello recuperado'), findsOneWidget);
      expect(find.text('Leyendas · 1/7'), findsOneWidget);
      expect(find.textContaining('Plano de Jardín'), findsOneWidget);
      await tap('Mapa');
      expect(find.byKey(const ValueKey('world-map')), findsOneWidget);
      await tap('Ver leyenda');
      expect(find.text('Sello recuperado'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );
}
