import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/data/archive.dart';
import 'package:last_altar/game/simulation.dart';
import 'package:last_altar/ui/menu.dart';
import 'package:material_ui/material_ui.dart' hide Simulation;

class _Campaigns extends Fake implements Archive {
  @override
  final slots = <int, Data>{};
}

Future<void> _show(
  WidgetTester t,
  Archive archive,
  List<Object> actions,
) async {
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [
            Horizon(archive.slots[TitleMenu.newest(archive)]),
            TitleMenu(archive, actions.add, actions.add),
          ],
        ),
      ),
    ),
  );
  expect(find.text('EL ALTAR NO DEBE CAER'), findsOneWidget);
  expect(
    find.bySemanticsLabel(RegExp('Vencodex', caseSensitive: false)),
    findsOneWidget,
  );
  expect(t.takeException(), isNull);
}

void main() {
  testWidgets('La portada sin partidas da acceso a crear, legado y ajustes', (
    t,
  ) async {
    t.view.physicalSize = const Size(852, 394);
    final actions = <Object>[];
    await _show(t, _Campaigns(), actions);
    expect(find.text('Continuar'), findsNothing);
    expect(find.text('Campañas'), findsNothing);
    for (final label in ['Nueva campaña', 'Legado', 'Ajustes']) {
      await t.tap(find.text(label));
      await t.pump();
    }
    expect(actions, ['slots', 'stats', 'options']);
  });

  testWidgets('En una pantalla compacta se puede retomar el último guardado', (
    t,
  ) async {
    t.view.physicalSize = const Size(568, 320);
    t.view.padding = const FakeViewPadding(left: 24, right: 24, bottom: 16);
    final archive = _Campaigns();
    for (final (slot, timestamp) in [(1, 100), (3, 300), (2, 200)]) {
      final game = Simulation(seed: slot, difficulty: 'Pesadilla')
        ..night = true
        ..day = 1234;
      game.extra['name'] = 'Alejandro de Tebas';
      game.extra['savedAt'] = timestamp;
      archive.slots[slot] = game.toJson();
    }
    final actions = <Object>[];
    await _show(t, archive, actions);
    expect(find.text('Nueva campaña'), findsNothing);
    for (final label in ['Continuar', 'Campañas', 'Legado', 'Ajustes']) {
      await t.tap(find.text(label));
      await t.pump();
    }
    expect(actions, [3, 'slots', 'stats', 'options']);
  });

  testWidgets('El eclipse y el logo respetan los ajustes de movimiento', (
    t,
  ) async {
    final archive = _Campaigns();
    Future<void> display({bool motion = true, bool reduced = false}) async {
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MediaQuery(
              data: MediaQueryData(
                size: const Size(800, 360),
                disableAnimations: reduced,
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Horizon(null, animate: motion),
                  TitleMenu(archive, (_) {}, (_) {}, animate: motion),
                ],
              ),
            ),
          ),
        ),
      );
      await t.pump();
      await t.pump(const Duration(milliseconds: 2450));
    }

    await display();
    expect(find.byType(ShaderMask), findsOneWidget);
    await t.pump(const Duration(milliseconds: 1600));
    expect(find.byType(ShaderMask), findsNothing);
    await display(motion: false);
    await t.pumpAndSettle(
      const Duration(milliseconds: 40),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 1),
    );
    expect(find.byType(ShaderMask), findsNothing);
    await display(reduced: true);
    await t.pumpAndSettle(
      const Duration(milliseconds: 40),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 1),
    );
    expect(find.text('EL ALTAR NO DEBE CAER'), findsOneWidget);
    expect(find.byType(ShaderMask), findsNothing);
  });
}
