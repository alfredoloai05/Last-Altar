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

  test('Reubicar preserva nivel, bendición, vida y posición en la campaña', () {
    final sim = Simulation(seed: 95, difficulty: 'Aprendiz');
    expect(sim.build('archer', 2, 0), isTrue);
    final tower = sim.structures.last;
    sim.upgrade(tower);
    expect(tower.level, 2);
    expect(sim.build('poison', 2, 1), isTrue);
    sim.fuse(tower);
    expect(tower.blessing, 'Colmillo');
    tower.hp -= 25;
    tower.cd = 2.3;
    tower.wear = .17;
    final count = sim.built;
    final xp = sim.xp;
    final stock = Map.of(sim.resources);
    final expected = {...tower.toJson(), 'x': 0, 'y': 2};
    expect(sim.relocate(tower, 0, 2), isTrue);
    expect(sim.built, count);
    expect(sim.xp, xp);
    expect(sim.resources, stock);
    expect(sim.structures.last.toJson(), expected);
    expect(
      sim.relocate(tower, 1, 2),
      isFalse,
      reason: 'La referencia anterior ya no pertenece al mundo.',
    );
    expect(sim.build('wall', 0, 2), isFalse);
    expect(sim.build('wall', 2, 0), isTrue);
    final saved = Simulation.fromJson(sim.toJson());
    expect(saved.structures[1].toJson(), expected);
    expect(saved.build('gate', 0, 2), isFalse);
  });

  test('El altar, la niebla y las casillas ocupadas impiden el traslado', () {
    final sim = Simulation(seed: 95, difficulty: 'Aprendiz');
    expect(sim.build('wall', 2, 0), isTrue);
    expect(sim.build('gate', 0, 2), isTrue);
    final wall = sim.structures[1];
    final old = wall.toJson();
    expect(sim.relocate(sim.structures.first, 2, 2), isFalse);
    sim.portals = [(2, 2)];
    sim.units.add(Unit('skeleton', 2, 1, 60));
    for (final (x, y) in [
      (0, 0),
      (0, 2),
      (1, 1),
      (2, 0),
      (2, 1),
      (2, 2),
      (4, -1),
      (99, 99),
    ]) {
      expect(sim.relocate(wall, x, y), isFalse, reason: 'Casilla ($x,$y)');
      expect(sim.structures[1].toJson(), old);
    }
    sim.inDungeon = true;
    expect(sim.relocate(wall, 1, 2), isFalse);
    sim.inDungeon = false;
    wall.hp = 0;
    expect(sim.relocate(wall, 1, 2), isFalse);
  });

  testWidgets(
    'La confirmación táctil vuelve a verificar la casilla antes de mover',
    (tester) async {
      final game = _Campaign();
      final sim = game.sim;
      expect(sim.build('wall', 2, 0), isTrue);
      sim.resources.updateAll((_, _) => 0);
      await game.mount(tester);
      final scene = game.scene;
      final before = scene.worldToScreen(const Offset(2, 0));
      final after = scene.worldToScreen(const Offset(0, 2));
      await tester.tapAt(before);
      await tester.pump();
      await _tap(tester, find.text('Reubicar'));
      expect(scene.relocating, sim.structures.last);
      await tester.tapAt(after);
      await tester.pump();
      expect(scene.pending, const Offset(0, 2));
      sim.units.add(Unit('skeleton', 0, 2, 10));
      await _tap(tester, find.text('Confirmar traslado'));
      expect(sim.structures.last.x, 2);
      expect(scene.relocating, isNotNull);
      sim.units.clear();
      await game.repaint(tester);
      await _tap(tester, find.text('Confirmar traslado'));
      expect((sim.structures.last.x, sim.structures.last.y), (0, 2));
      expect(scene.relocating, isNull);
      expect(scene.pending, isNull);
      expect(scene.preview, isNull);
      expect(find.text('Construir'), findsOneWidget);
    },
  );

  testWidgets(
    'Cancelar, entrar en una mazmorra o perder el edificio cierra el traslado',
    (tester) async {
      final game = _Campaign();
      expect(game.sim.build('wall', 2, 0), isTrue);
      await game.mount(tester);
      final scene = game.scene;
      Future<void> start() async {
        await tester.tapAt(scene.worldToScreen(const Offset(2, 0)));
        await tester.pump();
        await _tap(tester, find.text('Reubicar'));
        await tester.tapAt(scene.worldToScreen(const Offset(0, 2)));
        await tester.pump();
        expect(scene.relocating, isNotNull);
      }

      await start();
      await _tap(tester, find.text('Cancelar'));
      expect(scene.pending, isNull);
      expect(scene.relocating, isNull);
      expect(game.sim.structures.last.x, 2);
      await start();
      game.sim.target(6, -5);
      game.sim.step(6);
      expect(game.sim.inDungeon, isTrue);
      await game.repaint(tester);
      expect(scene.relocating, isNull);
      expect(scene.preview, isNull);
      game.sim.returnHome();
      game.sim.x = 1;
      game.sim.y = 1;
      await game.repaint(tester);
      await start();
      game.sim.structures.last.hp = 0;
      game.sim.step(.1);
      await game.repaint(tester);
      expect(scene.relocating, isNull);
      expect(scene.pending, isNull);
      expect(find.text('Confirmar traslado'), findsNothing);
    },
  );
}
