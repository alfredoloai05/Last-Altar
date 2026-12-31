import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/main.dart';
import 'package:last_altar/data/archive.dart';
import 'package:last_altar/ui/hud.dart';
import 'package:last_altar/ui/hero_sheet.dart';
import 'package:last_altar/ui/journal.dart';
import 'package:last_altar/ui/city.dart';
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
  final records = <String, RunChronicle>{};
  @override
  Future<List<RunChronicle>> chronicles({
    int offset = 0,
    int limit = 20,
  }) async => records.values.skip(offset).take(limit).toList();
  @override
  final slots = <int, Data>{};
  @override
  final settings = <String, dynamic>{};
  @override
  Data totals([Data? plus]) => {'bestiary': <String>[]};
  @override
  Future<void> save(int slot, Simulation s) async {
    if (s.over) {
      records[s.extra['runId'] ?? identityHashCode(s).toString()] = s.chronicle;
      slots.remove(slot);
    } else {
      slots[slot] = s.toJson();
    }
  }

  @override
  Future<Simulation> load(int slot) async => Simulation.fromJson(slots[slot]!);
}

void main() {
  testWidgets('Despejar ruinas desde el mundo y ubicar la mina desde Barrios', (
    t,
  ) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(852, 393);
    t.view.padding = const FakeViewPadding(left: 50, right: 50, bottom: 19);
    addTearDown(t.view.reset);
    final archive = _Memory();
    final s = Simulation(seed: 417, difficulty: 'Héroe')
      ..extra['journalDay'] = 1
      ..setOutingHidden(true);
    s.resources.addAll({'wood': 50, 'stone': 50, 'iron': 10});
    expect(s.build('mine', -3, 0), isTrue);
    s.dismissNotice();
    await archive.save(1, s);
    await t.pumpWidget(
      MaterialApp(home: Scaffold(body: Realm(archive, audio: false))),
    );
    await t.tap(find.text('Continuar'));
    await pumpUntil(
      t,
      find.byWidgetPredicate((w) => w is GameHud && w.scene.isLoaded),
    );
    final hud = t.widget<GameHud>(find.byType(GameHud));
    final game = hud.sim;
    await t.tapAt(hud.scene.worldToScreen(Offset.zero));
    await t.pump();
    await t.tap(find.text('Progreso'));
    await t.pump();
    await t.tap(find.text('Barrios'));
    await t.pump();
    await t.tap(find.text('Talleres'));
    await t.pump();
    expect(find.text('Mina · Nv. 1'), findsOneWidget);
    final time = game.elapsed;
    await t.tap(find.text('Ubicar'));
    await t.pump();
    expect(find.text('Mina  ·  -3, 0'), findsOneWidget);
    expect(find.textContaining('Nivel 1 · Vida'), findsOneWidget);
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.byTooltip('Cerrar'));
    await t.pump();
    expect(find.text('Mina · Nv. 1'), findsOneWidget);
    expect(game.elapsed, time);
    await t.tap(find.text('Ubicar'));
    await t.pump();
    final map = find.byKey(const ValueKey('world-map'));
    await t.tapAt(t.getCenter(map) + const Offset(-52, 0));
    await t.pump();
    await t.tap(find.text('Despejar · +2 piedra'));
    await t.pump();
    expect(map, findsNothing);
    expect(find.byType(CityPanel), findsNothing);
    expect(game.moving, isTrue);
    // Tap the sprite directly to confirm it resolves to the same tile.
    final stone = game.stock('stone');
    await t.tapAt(
      hud.scene.worldToScreen(const Offset(-5, 0)).translate(0, -9),
    );
    game.step(5);
    expect(game.stock('stone'), stone + 2);
    expect(game.feature(-5, 0), isEmpty);
    await t.pumpWidget(const SizedBox.shrink());
    expect(t.takeException(), isNull);
  });
  testWidgets(
    'El altar abre el progreso directamente y congela la simulación',
    (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(568, 320);
      addTearDown(t.view.reset);
      final a = _Memory();
      final original = Simulation(seed: 417, difficulty: 'Héroe')
        ..extra['journalDay'] = 1;
      await a.save(1, original);
      await t.pumpWidget(
        MaterialApp(home: Scaffold(body: Realm(a, audio: false))),
      );
      await t.tap(find.text('Continuar'));
      await pumpUntil(
        t,
        find.byWidgetPredicate((w) => w is GameHud && w.scene.isLoaded),
      );
      final game = t.widget<GameHud>(find.byType(GameHud));
      await t.tapAt(game.scene.worldToScreen(Offset.zero));
      await t.pump();
      await t.tap(find.text('Progreso'));
      await t.pump();
      expect(find.byType(CityPanel), findsOneWidget);
      expect(find.text('Próximo rango · Aldea'), findsOneWidget);
      final time = game.sim.elapsed;
      await t.pump(const Duration(seconds: 1));
      expect(game.sim.elapsed, time);
      await t.tap(find.byTooltip('Volver al refugio'));
      await t.pump();
      expect(find.text('Refugio'), findsOneWidget);
      await t.pumpWidget(const SizedBox.shrink());
      expect(t.takeException(), isNull);
    },
  );
  for (final size in [const Size(568, 320), const Size(852, 393)]) {
    testWidgets('Caída, legado y segunda oportunidad en ${size.width}', (
      t,
    ) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = size;
      if (size.width > 800) {
        t.view.padding = const FakeViewPadding(left: 50, right: 50, bottom: 19);
      }
      addTearDown(t.view.reset);
      final a = _Memory();
      final old = Simulation(seed: 405, difficulty: 'Héroe')
        ..extra['name'] = 'Nerea'
        ..day = 5
        ..kills = 22
        ..x = 6
        ..y = 6
        ..night = true
        ..altarHp = 1
        ..units.add(Unit('ram', 1, 0, 200));
      await a.save(1, old);
      await a.save(2, Simulation(seed: 311, difficulty: 'Caos'));
      // Leave the endangered campaign as the latest one.
      a.slots[1]!['savedAt'] = 900;
      await t.pumpWidget(
        MaterialApp(home: Scaffold(body: Realm(a, audio: false))),
      );
      Future<void> tap(String label) async {
        await t.tap(find.text(label).first);
        await t.pump(const Duration(milliseconds: 60));
      }

      await tap('Continuar');
      await pumpUntil(t, find.text('El altar ha caído'));
      expect(a.slots.keys, [2]);
      expect(a.records.values.single.lastAttack, 'Demoledor');
      await tap('Hitos y cifras');
      expect(find.text('Bajas  22'), findsOneWidget);
      await tap('Ficha');
      await t.pump(const Duration(milliseconds: 350));
      await t.tap(find.byTooltip('Cerrar ficha'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 350));
      await tap('Volver al menú');
      await pumpUntil(t, find.text('Legado'));
      await tap('Legado');
      await tap('Crónicas de campaña');
      await pumpUntil(t, find.textContaining('Semilla 405'));
      await t.tap(find.textContaining('Semilla 405').first);
      await t.pump();
      expect(find.text('Crónica del último altar'), findsOneWidget);
      await tap('Repetir semilla');
      await pumpUntil(t, find.byType(Journal));
      final restarted = t.widget<GameHud>(find.byType(GameHud)).sim;
      expect(restarted.seed, old.seed);
      expect(restarted.level, 1);
      expect(restarted.kills, 0);
      expect(restarted.day, 1);
      expect(restarted.extra['name'], 'Nerea');
      expect(restarted.extra['bag'], hasLength(1));
      expect(a.records, hasLength(1));
      expect((await a.load(2)).seed, 311);
      await t.pumpWidget(const SizedBox.shrink());
      expect(t.takeException(), isNull);
    });
  }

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

  testWidgets(
    'Foto y repetición desde pausa conservan el reloj y el encuadre',
    (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(568, 320);
      t.view.padding = const FakeViewPadding(left: 38, right: 38, bottom: 12);
      addTearDown(t.view.reset);
      final a = _Memory()..settings.addAll({'replay': true, 'larger': true});
      await a.save(
        1,
        Simulation(seed: 417, difficulty: 'Héroe')
          ..extra['journalDay'] = 1
          ..setOutingHidden(true),
      );
      await t.pumpWidget(
        MaterialApp(home: Scaffold(body: Realm(a, audio: false))),
      );
      await t.tap(find.text('Continuar'));
      await pumpUntil(
        t,
        find.byWidgetPredicate((w) => w is GameHud && w.scene.isLoaded),
      );
      final hud = t.widget<GameHud>(find.byType(GameHud));
      for (int i = 0; i < 8; i++) {
        await t.pump(const Duration(milliseconds: 150));
      }
      await t.tap(find.byTooltip('Pausa'));
      await t.pump();
      final time = hud.sim.elapsed;
      final original = (hud.scene.zoom, hud.scene.viewFocus);
      Future<void> press(String label) async {
        final target = find.text(label).first;
        await t.ensureVisible(target);
        await t.pump();
        await t.tap(target);
        await t.pump(const Duration(milliseconds: 300));
      }

      await press('Modo foto');
      final pan = find.byKey(const ValueKey('photo-pan'));
      await t.drag(pan, const Offset(55, 0));
      await t.pump();
      expect(hud.scene.viewFocus, isNot(original.$2));
      await t.tap(pan);
      await t.pump();
      expect(find.text('Guardar PNG'), findsNothing);
      await t.tap(pan);
      await t.pump();
      await press('Volver a pausa');
      expect((hud.scene.zoom, hud.scene.viewFocus), original);
      await press('Últimos instantes');
      await t.pump(const Duration(seconds: 1));
      await t.tap(find.byTooltip('Cerrar repetición'));
      await t.pump(const Duration(milliseconds: 500));
      expect(hud.sim.elapsed, time);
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
