import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/game/simulation.dart';
import 'package:last_altar/ui/explore.dart';
import 'package:last_altar/ui/sanctum.dart';
import 'package:material_ui/material_ui.dart' hide Simulation;

void main() {
  for (final size in [const Size(568, 320), const Size(852, 393)]) {
    testWidgets('Del Ojo de Mármol a las vetas del mapa en $size', (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = size;
      if (size.width > 800) {
        t.view.padding = const FakeViewPadding(left: 50, right: 50, bottom: 19);
      }
      addTearDown(t.view.reset);
      final s = Simulation(seed: 240425, difficulty: 'Héroe');
      var page = 'goals';
      var offerings = 0;
      void open(String route) => page = route;
      void close() => page = 'play';

      Future<void> show(String route) async {
        expect(page, route);
        final panel = switch (route) {
          'map' || 'survey' => ExplorePanel(
            sim: s,
            pets: false,
            survey: route == 'survey',
            close: close,
            open: open,
          ),
          'play' => const SizedBox.shrink(),
          _ => Sanctum(
            sim: s,
            start: route,
            close: close,
            open: open,
            onSuccess: () => offerings++,
          ),
        };
        await t.pumpWidget(MaterialApp(home: Scaffold(body: panel)));
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
      }

      Future<void> tap(String label) async {
        final control = find.text(label);
        await t.ensureVisible(control);
        await t.pumpAndSettle();
        await t.tap(control);
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
      }

      await show('goals');
      await tap(marbleVow.title);
      expect(find.text('Localiza la cantera de Mármol'), findsOneWidget);
      await tap('Fijar objetivo');
      await tap('Ver ruta');
      await show('map');
      expect(find.textContaining('Borde de la niebla'), findsOneWidget);
      for (var i = 0; i < 12 && !s.canOfferMarble; i++) {
        if (s.marbleCarried) {
          expect(find.text('1/2'), findsOneWidget);
        } else if (s.quarryKnown) {
          expect(find.textContaining('Cantera de Mármol'), findsOneWidget);
        }
        await tap(s.quarryKnown ? 'Seguir ruta' : 'Explorar el borde');
        await show('play');
        for (var j = 0; j < 240 && s.moving; j++) {
          s.step(.25);
        }
        expect(s.moving, isFalse);
        open('map');
        await show('map');
      }

      expect(s.marbleCarried, isTrue);
      expect(s.marbleVeins, isEmpty);
      await tap('Ver ofrenda');
      await show('marble');
      expect(find.text('Ojo de Mármol recuperado'), findsOneWidget);
      await tap('Entregar el Ojo');
      expect(s.fulfilled(marbleVow), isTrue);
      expect(s.pinnedVow, isNull);
      expect(find.text('4 vetas marcadas'), findsOneWidget);
      expect(find.text('Entregar el Ojo'), findsNothing);
      final marks = s.marbleVeins;
      expect(marks.toSet(), hasLength(4));
      await tap('Ver vetas');
      await show('survey');
      for (final (x, y) in marks) {
        expect(s.revealed(x, y), isTrue);
        final kind = s.feature(x, y) == 'iron' ? 'Hierro' : 'Cristal';
        final label = '$kind  ·  $x, $y';
        await tap(label);
        expect(find.text(label), findsOneWidget);
        expect(s.moving, isFalse);
        await tap('Todas las vetas');
      }

      open('marble');
      await show('marble');
      expect(find.text('Ver vetas'), findsOneWidget);
      expect(find.text('Entregar el Ojo'), findsNothing);
      expect(find.text('Cobrar recompensa'), findsNothing);
      expect(offerings, 1);
      expect(s.offerMarble(), isFalse);
      expect(s.marbleVeins, marks);
    });
  }
}
