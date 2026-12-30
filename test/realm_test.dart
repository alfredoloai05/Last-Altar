import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/main.dart';
import 'package:last_altar/data/archive.dart';
import 'package:last_altar/ui/hud.dart';
import 'package:last_altar/ui/hero_sheet.dart';
import 'package:last_altar/ui/journal.dart';
import 'package:last_altar/ui/market.dart';
import 'package:last_altar/game/simulation.dart';
import 'package:material_ui/material_ui.dart' hide Simulation;

Future<void> pumpUntil(WidgetTester t, Finder findIt) async {
  for (var i = 0; i < 60; i++) {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 15)),
    );
    await t.pump(const Duration(milliseconds: 30));
    if (findIt.evaluate().isNotEmpty) return;
  }
  expect(findIt, findsOneWidget);
}

// Keep widget tests on the Flutter test clock. Database tests exercise the
// same serialization contract against SQLite and compressed world files.
class _Memory extends Fake implements Archive {
  @override
  final slots = <int, Data>{};
  @override
  final settings = <String, dynamic>{};
  @override
  Data totals([Data? plus]) => {'bestiary': <String>[]};
  @override
  Future<void> save(int slot, Simulation s) async {
    if (s.over) {
      slots.remove(slot);
    } else {
      slots[slot] = s.toJson();
    }
  }

  @override
  Future<Simulation> load(int slot) async => Simulation.fromJson(slots[slot]!);
}

void main() {
  testWidgets(
    'Del santuario, aldea y menú a la sección correcta sin dar rodeos',
    (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(667, 320);
      addTearDown(t.view.reset);
      final a = _Memory();
      final original = Simulation(seed: 240425, difficulty: 'Héroe');
      original.extra['journalDay'] = 1;
      await a.save(1, original);
      await t.pumpWidget(
        MaterialApp(home: Scaffold(body: Realm(a, audio: false))),
      );
      await t.tap(find.text('Continuar'));
      await pumpUntil(
        t,
        find.byWidgetPredicate(
          (widget) => widget is GameHud && widget.scene.isLoaded,
        ),
      );
      final game = t.widget<GameHud>(find.byType(GameHud));
      final sim = game.sim;
      // A saved campaign without a weapon keeps its original gear.
      expect(sim.extra['weapon'], 'Puños');
      Future<void> tap(Finder button) async {
        await t.tap(button);
        await t.pump();
      }

      Future<void> arrive(double x, double y) async {
        sim.target(x, y);
        sim.step(7);
        await t.pump(const Duration(milliseconds: 110));
        await t.pump(const Duration(milliseconds: 110));
      }

      await arrive(5, 3);
      await tap(find.text('Compañeros'));
      expect(find.text('Santuarios'), findsOneWidget);
      expect(find.text('Mapa del mundo'), findsNothing);
      final paused = sim.elapsed;
      await t.pump(const Duration(seconds: 1));
      expect(sim.elapsed, paused);
      await tap(find.byTooltip('Cerrar'));
      await arrive(-4, -5);
      await tap(find.text('Comerciar'));
      expect(find.byType(Market), findsOneWidget);
      expect(find.text('El campamento está vacío'), findsNothing);
      await tap(find.byTooltip('Volver'));
      await tap(find.byTooltip('Equipo'));
      expect(
        t.widget<HeroSheet>(find.byType(HeroSheet)).initialTab,
        HeroTab.equipment,
      );
      await tap(find.byTooltip('Cerrar'));
      for (final (name, expected) in [
        ('Forja', HeroTab.forge),
        ('Habilidades', HeroTab.skills),
      ]) {
        await tap(find.text('Menú'));
        await tap(find.text(name));
        expect(
          t.widget<HeroSheet>(find.byType(HeroSheet)).initialTab,
          expected,
        );
        await tap(find.byTooltip('Cerrar'));
      }
      await t.pumpWidget(const SizedBox.shrink());
      expect(t.takeException(), isNull);
    },
  );

  testWidgets('Campaña, pausa de sistema, guardado y regreso', (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(640, 320);
    addTearDown(t.view.reset);
    final a = _Memory();
    await t.pumpWidget(
      MaterialApp(home: Scaffold(body: Realm(a, audio: false))),
    );
    await t.pump();
    Future<void> tap(String label) async {
      await t.tap(find.text(label).first);
      await t.pump(const Duration(milliseconds: 50));
    }

    await tap('Ajustes');
    expect(find.text('Calidad adaptativa'), findsOneWidget);
    await t.tap(find.byTooltip('Volver'));
    await t.pump();
    await tap('Legado');
    expect(find.text('Bestiario'), findsWidgets);
    await t.tap(find.byTooltip('Volver'));
    await t.pump();
    await tap('Nueva campaña');
    await tap('Crear');
    await t.tap(find.byTooltip('Piel siguiente'));
    await t.pump();
    await tap('Encender la llama');
    await pumpUntil(t, find.byType(Journal));
    final altarRule = find.text('Mientras siga en pie, puedes resucitar.');
    expect(altarRule.hitTestable(), findsOneWidget);
    // The journal can be read while Flame is still decoding the world.
    // Advancing the fake clock alone cannot finish native image decoding.
    await pumpUntil(
      t,
      find.byWidgetPredicate(
        (widget) => widget is GameHud && widget.scene.isLoaded,
        description: 'escena de la campaña cargada',
      ),
    );
    final sim = t.widget<GameHud>(find.byType(GameHud)).sim;
    expect(sim.extra['weapon'], 'Espada');
    expect(sim.extra['bag'], hasLength(1));
    expect(sim.elapsed, 0);
    await t.tap(find.byTooltip('Cerrar diario'));
    await t.pump();
    expect(sim.extra['skin'], 2);
    await t.pump(const Duration(milliseconds: 160));
    await t.pump(const Duration(milliseconds: 100));
    expect(sim.elapsed, greaterThan(0));
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await t.pump();
    expect(find.text('Reanudar'), findsOneWidget);
    final time = sim.elapsed;
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pump(const Duration(seconds: 3));
    expect(sim.elapsed, time);
    await tap('Guardar y salir');
    await pumpUntil(t, find.text('Campañas'));
    await tap('Continuar');
    await pumpUntil(t, find.byType(GameHud));
    expect(altarRule, findsNothing);
    expect(t.widget<GameHud>(find.byType(GameHud)).sim.extra['skin'], 2);
    expect(
      t.widget<GameHud>(find.byType(GameHud)).sim.extra['bag'],
      hasLength(1),
    );
    await t.pump(const Duration(milliseconds: 100));
    await t.pumpWidget(const SizedBox.shrink());
    expect(t.takeException(), isNull);
  });

  testWidgets('El mercado y las ofrendas aplican el intercambio una sola vez', (
    t,
  ) async {
    final s = Simulation(seed: 5, difficulty: 'Héroe');
    s.resources['gold'] = 30;
    Widget show(bool sacrifices) =>
        MaterialApp(home: Scaffold(body: Market(s, sacrifices, () {})));
    await t.pumpWidget(show(false));
    await t.tap(find.textContaining(' de oro').first);
    await t.pump();
    expect(s.resources['gold'], lessThan(30));
    await t.pumpWidget(show(true));
    await t.tap(find.text('Ofrecer').first);
    await t.pump();
    expect(s.maxHp, 120);
    await t.tap(find.text('Confirmar'));
    await t.pump();
    expect(s.maxHp, 108);
    expect(s.affinity, -12);
  });
}
