import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/domain/workshop.dart';
import 'package:last_altar/game/simulation.dart';
import 'package:last_altar/ui/explore.dart';
import 'package:last_altar/ui/journal.dart';
import 'package:last_altar/ui/sanctum.dart';
import 'package:material_ui/material_ui.dart' hide Simulation;

void main() {
  for (final size in [const Size(568, 320), const Size(852, 393)]) {
    testWidgets('De las vetas a la ficha de Yunque en $size', (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = size;
      if (size.width > 800) {
        t.view.padding = const FakeViewPadding(left: 50, right: 50, bottom: 19);
      }
      addTearDown(t.view.reset);
      final s = Simulation(seed: 240425, difficulty: 'Héroe');
      Workshop(s).equipStarterSword();
      const v = hephaestusVow;
      String page = 'play';
      void open(String route, {Settler? resident}) => page = route;
      void close() => page = 'play';
      Future<void> show(Widget panel) async {
        await t.pumpWidget(MaterialApp(home: Scaffold(body: panel)));
        await t.pumpAndSettle();
      }

      Future<void> tap(String text) async {
        final control = text == 'Objetivos' && size.width < 620
            ? find.bySemanticsLabel(text)
            : find.text(text).first;
        await t.ensureVisible(control);
        await t.pumpAndSettle();
        await t.tap(control);
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
      }

      void travel() {
        for (int i = 0; i < 100 && s.moving; i++) {
          s.step(.25);
        }
        expect(s.moving, isFalse);
      }

      Sanctum workshop(String tab) =>
          Sanctum(sim: s, start: tab, close: close, open: open);
      ExplorePanel explore({bool forge = false}) => ExplorePanel(
        sim: s,
        pets: false,
        discoveries: forge,
        close: close,
        open: open,
        initialLegend: forge ? v.id : null,
      );

      await show(workshop('goals'));
      await tap(v.title);
      expect(find.text('Por localizar'), findsOneWidget);
      await tap('Fijar objetivo');
      await tap('Ver ruta');
      expect(page, 'map');
      await show(explore());
      await tap('Explorar el borde');
      expect(page, 'play');
      travel();
      expect(s.ashIron, 0);
      // Recreate the panel as the game does after each trip.
      await show(const SizedBox.shrink());
      await show(explore());
      await tap('Seguir ruta');
      travel();
      expect(s.ashIron, 2);

      await show(Journal(sim: s, open: open, close: close));
      await tap('Objetivos');
      expect(find.text('Extraído en Ceniza'), findsOneWidget);
      expect(find.text('2/4'), findsWidgets);
      expect(find.text('×4'), findsOneWidget);
      expect(find.text('Localizada'), findsOneWidget);
      await tap('Ver ruta');
      await show(explore());
      await tap('Seguir ruta');
      travel();
      expect(s.ashIron, 4);

      await show(workshop('goals'));
      expect(find.text('Cobrar recompensa'), findsNothing);
      await tap('Ver ruta');
      await show(explore());
      await tap('Seguir ruta');
      travel();
      expect(s.atLegend(v.id), isTrue);
      await show(workshop('goals'));
      await tap('Abrir fragua');
      expect(page, 'hephaestus');
      final iron = s.stock('iron');
      await show(explore(forge: true));
      expect(s.stock('iron'), iron);
      await tap('Entregar ofrenda');
      expect(find.text('Entregar ofrenda'), findsNothing);
      expect(find.text('Sello recuperado'), findsOneWidget);
      expect(s.stock('iron'), iron - 4);
      expect(s.pinnedVow, isNull);
      await tap('Ver Yunque');
      expect(page, 'anvil');
      await show(workshop(page));
      expect(find.text('Grabar runa'), findsOneWidget);
      expect(find.textContaining('70 %'), findsOneWidget);
      expect(s.stock('iron'), iron - 4);
      expect(s.sigil, isEmpty);
    });
  }

  testWidgets('Llegar antes a la fragua permite fijar el encargo sin pagar', (
    t,
  ) async {
    final s = Simulation(seed: 405, difficulty: 'Héroe');
    final (x, y) = s.legendSite(hephaestusVow.id)!;
    s.target(x.toDouble(), y.toDouble());
    for (int i = 0; i < 100 && s.moving; i++) {
      s.step(.5);
    }
    s.gain('iron', 10);
    final before = {...s.resources};
    var closed = false;
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ExplorePanel(
            sim: s,
            pets: false,
            discoveries: true,
            close: () => closed = true,
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Entregar ofrenda'), findsNothing);
    await t.tap(find.text('Fijar encargo'));
    await t.pumpAndSettle();
    expect(closed, isTrue);
    expect(s.pinnedVow, same(hephaestusVow));
    expect(s.resources, before);
    expect(s.ashIron, 0);
  });
}
