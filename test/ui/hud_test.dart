import 'package:material_ui/material_ui.dart' hide Simulation;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/game/simulation.dart';
import 'package:last_altar/render/scene.dart';
import 'package:last_altar/ui/hud.dart';

class _Campaign {
  final sim = Simulation(seed: 473, difficulty: 'Héroe');
  late final scene = AltarScene(sim);
  final refresh = ValueNotifier<int>(0);
  final panels = <String>[];
  final pauses = <bool>[];
  int speed = 1;

  Future<void> mount(
    WidgetTester tester, {
    Size size = const Size(640, 320),
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(refresh.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GameHud(
            sim: sim,
            scene: scene,
            refresh: refresh,
            onPanel: panels.add,
            onPause: pauses.add,
            onSpeed: (value) => speed = value,
            speed: speed,
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
  }

  Future<void> repaint(WidgetTester tester) async {
    refresh.value++;
    await tester.pump(const Duration(milliseconds: 110));
  }
}

Future<void> _tap(WidgetTester tester, Finder target) async {
  await tester.tap(target);
  await tester.pump();
}

void main() {
  testWidgets('La noche solo se adelanta después de aceptar', (tester) async {
    final game = _Campaign();
    await game.mount(tester);
    await _tap(tester, find.text('Anochecer'));
    expect(game.pauses, [true]);
    await _tap(tester, find.text('Cancelar'));
    expect(game.sim.night, isFalse);
    expect(game.pauses, [true, false]);
    await _tap(tester, find.text('Anochecer'));
    await _tap(tester, find.text('Iniciar la noche'));
    expect(game.sim.night, isTrue);
    expect(find.text('Noche 1'), findsOneWidget);
    expect(find.text('Anochecer'), findsNothing);
    expect(game.pauses, [true, false, true, false]);
  });

  testWidgets('El menú pausa y permite consultar recursos y abrir paneles', (
    tester,
  ) async {
    final game = _Campaign();
    await game.mount(tester);
    await _tap(tester, find.byTooltip('Menú del guardián'));
    expect(game.pauses, [true]);
    expect(find.textContaining('Madera'), findsOneWidget);
    await _tap(tester, find.text('Cómo jugar'));
    expect(find.textContaining('Explora', findRichText: true), findsOneWidget);
    await _tap(tester, find.byTooltip('Atrás'));
    await _tap(tester, find.text('Compañeros'));
    expect(game.panels, ['pets']);
    expect(game.pauses, [true, false]);
    await _tap(tester, find.byTooltip('Velocidad'));
    expect(game.speed, 2);
    await _tap(tester, find.byTooltip('Pausa'));
    expect(game.panels.last, 'pause');
  });

  testWidgets('Se previsualiza, coloca y desmonta una defensa', (tester) async {
    final game = _Campaign();
    await game.mount(tester, size: const Size(800, 400));
    await _tap(tester, find.text('Construir'));
    await _tap(tester, find.text('Muros'));
    expect(game.scene.preview, 'wall');
    final tile = game.scene.worldToScreen(const Offset(2, 0));
    final before = game.sim.resources['wood']!;
    await tester.tapAt(tile);
    await tester.pump();
    expect(game.scene.pending, const Offset(2, 0));
    expect(game.sim.structures, hasLength(1));
    await _tap(tester, find.text('Colocar'));
    expect(game.sim.structures, hasLength(2), reason: game.sim.message);
    expect(game.sim.structures.last.type, 'wall');
    expect(game.sim.resources['wood'], lessThan(before));
    await _tap(tester, find.byTooltip('Cerrar construcción'));
    expect(game.scene.preview, isNull);
    expect(game.scene.pending, isNull);
    await tester.tapAt(tile);
    await tester.pump();
    await _tap(tester, find.text('Desmontar'));
    await _tap(tester, find.text('Desmontar').last);
    expect(game.sim.structures, hasLength(1));
    expect(game.sim.structures.single.type, 'altar');
  });

  testWidgets('El mapa táctil y el joystick usan la proyección isométrica', (
    tester,
  ) async {
    final game = _Campaign();
    await game.mount(tester);
    final tile = game.scene.worldToScreen(const Offset(0, 2));
    await tester.tapAt(tile);
    await tester.pump();
    expect(game.sim.targetX, 0);
    expect(game.sim.targetY, 2);
    final stick = tester.getCenter(
      find.byKey(const ValueKey('movement-stick')),
    );
    final gesture = await tester.startGesture(stick);
    await gesture.moveBy(const Offset(25, 0));
    game.sim.step(.1);
    expect(game.sim.x, greaterThan(1));
    expect(game.sim.y, lessThan(1));
    await gesture.up();
    expect(game.sim.moving, isFalse);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyS);
    expect(game.sim.moving, isTrue);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyS);
    expect(game.sim.moving, isFalse);
  });

  testWidgets('Se elige una habilidad sin activar el mundo de fondo', (
    tester,
  ) async {
    final game = _Campaign();
    game.sim.gainXp(game.sim.xpNext);
    final expected = game.sim.choices.first.split(' · ').first;
    await game.mount(tester, size: const Size(1024, 768));
    expect(find.text('Elige una habilidad'), findsOneWidget);
    expect(find.text('Construir'), findsNothing);
    await _tap(tester, find.text(expected));
    expect(game.sim.choices, isEmpty);
    expect(game.sim.extra['learned'], [expected]);
    expect(find.text('Construir'), findsOneWidget);
    expect(game.sim.targetX, isNull);
  });

  testWidgets('Interior, jefe y resurrección se adaptan a pantalla compacta', (
    tester,
  ) async {
    final game = _Campaign();
    await game.mount(tester, size: const Size(568, 320));
    game.sim.inDungeon = true;
    game.sim.units.add(Unit('minotaur', 4, 2, 160, boss: true));
    await game.repaint(tester);
    expect(find.text('Construir'), findsNothing);
    expect(find.text('Salir'), findsOneWidget);
    expect(find.text('Minotauro'), findsOneWidget);
    await _tap(tester, find.byTooltip('Velocidad'));
    expect(game.speed, 1);
    game.sim.respawn = 4;
    await game.repaint(tester);
    expect(find.text('Renaces en 4 s'), findsOneWidget);
    expect(find.byTooltip('Bloquear'), findsNothing);
  });

  testWidgets('Combate manual, bloqueo y presentación de jefe omisible', (
    tester,
  ) async {
    final game = _Campaign();
    await game.mount(tester);
    final sim = game.sim;
    sim.hp = 40;
    await _tap(tester, find.byTooltip('Poción'));
    expect(sim.hp, greaterThan(40));
    await _tap(tester, find.byTooltip('Bloquear'));
    expect(sim.guard, greaterThan(0));
    sim.units.add(Unit('skeleton', 2, 1, 300));
    await _tap(tester, find.byTooltip('Corte'));
    expect(sim.units.single.hp, lessThan(300));
    expect(sim.cooldowns.first, greaterThan(0));
    sim.summonBoss();
    await game.repaint(tester);
    expect(sim.showingBoss, isTrue);
    await _tap(tester, find.text('Toca para omitir'));
    expect(sim.showingBoss, isFalse);
    expect(sim.bossAlive, isTrue);
    expect(find.text('Minotauro'), findsOneWidget);
  });

  testWidgets('El gesto de dos dedos cambia el zoom sin iniciar un viaje', (
    tester,
  ) async {
    final game = _Campaign();
    await game.mount(tester);
    final first = await tester.startGesture(const Offset(290, 158), pointer: 1);
    final second = await tester.startGesture(
      const Offset(350, 158),
      pointer: 2,
    );
    await first.moveBy(const Offset(-20, 0));
    await second.moveBy(const Offset(20, 0));
    await first.moveBy(const Offset(-30, 0));
    await second.moveBy(const Offset(30, 0));
    await first.up();
    await second.up();
    await tester.pump();
    expect(game.scene.zoom, greaterThan(1));
    expect(game.sim.targetX, isNull);
  });
}
