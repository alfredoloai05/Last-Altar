import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/game/simulation.dart';
import 'package:last_altar/render/scene.dart';
import 'package:last_altar/ui/hud.dart';
import 'package:material_ui/material_ui.dart' hide Simulation;

class _Battle {
  final sim = Simulation(seed: 37, difficulty: 'Héroe')
    ..canRide = true
    ..extra['weapon'] = 'Espada'
    ..dismissNotice();
  late final scene = AltarScene(sim);
  final pulse = ValueNotifier<int>(0);
  int swings = 0;

  Future<void> mount(WidgetTester tester) async {
    tester.view.physicalSize = const Size(568, 320);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(pulse.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GameHud(
            sim: sim,
            scene: scene,
            refresh: pulse,
            onPanel: (_) {},
            onSpeed: (_) {},
            speed: 1,
            onPause: (_) {},
            onAttack: () => swings++,
          ),
        ),
      ),
    );
    await tester.pump();
    await advance(tester, .1);
  }

  Future<void> advance(WidgetTester tester, double seconds) async {
    sim.step(seconds);
    pulse.value++;
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  final charger = find.byKey(const ValueKey('charge-attack'));
  final attack = find.byKey(const ValueKey('basic-attack'));
  final shield = find.byTooltip('Bloquear');

  testWidgets('Vibración solo al acertar y cuando está activada', (t) async {
    final b = _Battle();
    await b.mount(t);
    final pulses = <String>[];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'HapticFeedback.vibrate') {
        pulses.add(call.arguments as String);
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await t.tap(attack);
    expect(pulses, isEmpty);
    await b.advance(t, .6);
    b.sim.units.add(Unit('skeleton', 2, 1, 500)..cd = 60);
    await t.tap(attack);
    await b.advance(t, .6);
    expect(pulses, hasLength(1));
    b.sim.extra['haptics'] = false;
    await t.tap(attack);
    expect(b.swings, 3);
    expect(pulses, hasLength(1));
  });

  testWidgets('Los controles de combate no se superponen en formato compacto', (
    t,
  ) async {
    final b = _Battle();
    await b.mount(t);
    expect(find.byTooltip(b.sim.abilities.first), findsNothing);
    await t.tap(find.byTooltip('Mostrar hechizos'));
    await t.pump();
    final occupied = <Rect>[];
    for (final finder in [
      charger,
      attack,
      shield,
      find.byTooltip('Poción'),
      find.byTooltip('Montura'),
      for (final spell in b.sim.abilities) find.byTooltip(spell),
    ]) {
      final area = t.getRect(finder);
      for (final prior in occupied) {
        expect(area.overlaps(prior), isFalse, reason: '$area solapa $prior');
      }
      occupied.add(area);
    }
  });

  testWidgets(
    'Mantener carga no ataca hasta soltar. Cancelar o abrir el menú la descarta',
    (t) async {
      final b = _Battle();
      await b.mount(t);
      b.sim.units.add(Unit('skeleton', 2, 1, 400)..cd = 60);
      final center = t.getCenter(charger);
      final first = await t.startGesture(center, pointer: 1);
      await b.advance(t, 1.4);
      expect(b.swings, 0);
      expect(find.text('Suelta'), findsOneWidget);
      await first.up();
      expect(b.swings, 1);
      expect((b.sim.shots.single as HeroStrike).charged, isTrue);
      final second = await t.startGesture(center, pointer: 2);
      await b.advance(t, 1.4);
      await second.cancel();
      expect(b.sim.charging, isFalse);
      expect(b.swings, 1);
      await t.sendKeyDownEvent(LogicalKeyboardKey.keyK);
      await b.advance(t, 1);
      expect(b.sim.chargeReady, isTrue);
      await t.tap(find.text('Menú'));
      await t.pump();
      await t.sendKeyUpEvent(LogicalKeyboardKey.keyK);
      expect(b.sim.charging, isFalse);
      expect(b.swings, 1);
    },
  );

  testWidgets('Deslizar el escudo esquiva hacia la derecha y no bloquea', (
    t,
  ) async {
    final b = _Battle();
    await b.mount(t);
    final from = b.scene.worldToScreen(const Offset(1, 1));
    final drag = await t.startGesture(t.getCenter(shield));
    await drag.moveBy(const Offset(34, 1));
    await b.advance(t, .22);
    final to = b.scene.worldToScreen(const Offset(1, 1));
    expect(to.dx, lessThan(from.dx - 40));
    expect(to.dy, closeTo(from.dy, .01));
    expect(b.sim.guard, 0);
    await b.advance(t, 2.1);
    await drag.moveBy(const Offset(-51, 0));
    await drag.up();
    expect(b.sim.dodging, isFalse);
    expect(b.sim.guard, 0);
    await t.tap(shield);
    expect(b.sim.guard, greaterThan(0));
  });

  testWidgets('Tocar al enemigo con zoom lo marca sin iniciar un viaje', (
    t,
  ) async {
    final b = _Battle();
    await b.mount(t);
    final marked = Unit('skeleton', 2.5, 1, 400);
    b.sim.units.addAll([Unit('skeleton', 1, 2, 400), marked]);
    for (final zoom in [.7, 1.25, 2.3]) {
      b.scene.zoom = zoom;
      final at = b.scene
          .worldToScreen(Offset(marked.x, marked.y))
          .translate(0, -16 * zoom);
      await t.tapAt(at);
      await t.pump();
      expect(b.sim.markedEnemy, same(marked));
      expect(b.sim.targetX, isNull);
      expect(b.swings, 0);
      await t.tapAt(at);
      expect(b.sim.markedEnemy, isNull);
    }
  });

  testWidgets('Cada gesto guía al siguiente sin bloquear los controles', (
    t,
  ) async {
    final b = _Battle();
    final s = b.sim;
    final foe = Unit('skeleton', 2.25, 1, 750)..cd = 60;
    s.units.add(foe);
    await b.mount(t);
    final guide = find.byKey(const ValueKey('combat-guide'));
    expect(find.textContaining('Marca un rival'), findsOneWidget);
    for (final f in [
      attack,
      charger,
      shield,
      find.byKey(const ValueKey('movement-stick')),
      find.byKey(const ValueKey('minimap')),
    ]) {
      expect(t.getRect(guide).overlaps(t.getRect(f)), isFalse);
    }
    await t.tapAt(
      b.scene.worldToScreen(Offset(foe.x, foe.y)).translate(0, -13),
    );
    await t.pump();
    expect(s.markedEnemy, same(foe));
    expect(b.swings, 0);
    expect(find.textContaining('Ataque manual'), findsOneWidget);
    await t.tap(attack);
    await b.advance(t, .05);
    expect(find.textContaining('Golpe cargado'), findsOneWidget);
    final finger = await t.startGesture(t.getCenter(charger));
    await b.advance(t, .22);
    expect(find.text('Mantén hasta que brille.'), findsOneWidget);
    await b.advance(t, .5);
    expect(find.text('¡Suelta ahora!'), findsOneWidget);
    await finger.up();
    await b.advance(t, .08);
    expect(find.textContaining('Bloquea el golpe'), findsOneWidget);
    await t.tap(shield);
    await b.advance(t, .1);
    expect(guide, findsNothing);
    await b.advance(t, 2.3);
    expect(find.textContaining('Desliza desde el escudo'), findsOneWidget);
    await t.drag(shield, const Offset(40, 1));
    await b.advance(t, .08);
    expect(s.dodging, isTrue);
    expect(CombatLesson.values.every(s.practiced), isTrue);
    expect(guide, findsNothing);
    expect(b.swings, 2);
  });
}
