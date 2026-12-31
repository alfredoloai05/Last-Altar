import 'package:material_ui/material_ui.dart' hide Simulation;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/game/simulation.dart';
import 'package:last_altar/render/scene.dart';
import 'package:last_altar/ui/hud.dart';
import 'package:last_altar/ui/journal.dart';

class _Campaign {
  final sim = Simulation(seed: 473, difficulty: 'Héroe');
  late final scene = AltarScene(sim);
  final refresh = ValueNotifier<int>(0);
  final panels = <String>[];
  final pauses = <bool>[];
  int speed = 1, strikes = 0;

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
            onAttack: () => strikes++,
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
  testWidgets('El objetivo fijado se quita sin reactivar las lecciones', (
    t,
  ) async {
    final game = _Campaign();
    final sim = game.sim;
    final pact = vows.singleWhere((v) => v.id == 'pact');
    sim.setOutingHidden(true);
    sim.pinVow(pact);
    await game.mount(t, size: const Size(568, 320));
    final hint = find.byKey(const ValueKey('pinned-goal'));
    expect(hint, findsOneWidget);
    expect(find.byKey(const ValueKey('outing-guide')), findsNothing);
    for (final other in ['minimap', 'movement-stick', 'basic-attack']) {
      final area = t.getRect(find.byKey(ValueKey(other)));
      expect(t.getRect(hint).overlaps(area), isFalse);
    }
    await _tap(t, find.textContaining(pact.task));
    expect(game.panels.last, 'map');
    expect(sim.moving, isFalse);
    await _tap(t, find.byTooltip('Quitar objetivo'));
    expect(sim.outingHidden, isTrue);
    expect(sim.pinnedVow, isNull);
    expect(hint, findsNothing);
  });

  testWidgets('Las pistas se pueden ocultar y retomar desde el diario', (
    t,
  ) async {
    final game = _Campaign();
    final sim = game.sim;
    await game.mount(t, size: const Size(568, 320));
    final guide = find.byKey(const ValueKey('outing-guide'));
    expect(guide, findsOneWidget);
    final hint = t.getRect(guide);
    for (final other in ['minimap', 'movement-stick', 'basic-attack']) {
      expect(hint.overlaps(t.getRect(find.byKey(ValueKey(other)))), isFalse);
    }
    await _tap(t, find.byTooltip('Ocultar pistas'));
    expect(guide, findsNothing);
    expect(sim.outingHidden, isTrue);
    await t.pumpWidget(
      MaterialApp(
        home: Journal(sim: sim, close: () {}),
      ),
    );
    await _tap(t, find.bySemanticsLabel('Guía'));
    expect(find.text('Mostrar pistas').hitTestable(), findsOneWidget);
    await _tap(t, find.text('Mostrar pistas'));
    expect(sim.showOuting, isTrue);
    expect(find.text('Ocultar pistas'), findsOneWidget);
  });

  testWidgets('La guía cede el control al construir, al combatir y al talar', (
    t,
  ) async {
    final game = _Campaign();
    await game.mount(t);
    final guide = find.byKey(const ValueKey('outing-guide'));
    expect(guide, findsOneWidget);
    await _tap(t, find.text('Construir'));
    expect(guide, findsNothing);
    await _tap(t, find.byTooltip('Cerrar construcción'));
    expect(guide, findsOneWidget);
    final sim = game.sim;
    sim.units.add(Unit('skeleton', 2, 2, 15));
    await game.repaint(t);
    expect(guide, findsNothing);
    sim.units.clear();
    sim.target(1, 4);
    sim.step(.4);
    await game.repaint(t);
    expect(guide, findsOneWidget);
    expect(sim.outingStep, OutingStep.wood);
    sim.step(2);
    await game.repaint(t);
    expect(guide, findsNothing);
    expect(find.textContaining('Almacén central'), findsOneWidget);
  });

  testWidgets(
    'Los toques quedan dentro del área segura de un móvil horizontal',
    (t) async {
      final game = _Campaign();
      t.view.padding = const FakeViewPadding(left: 59, right: 59, bottom: 21);
      addTearDown(t.view.resetPadding);
      await game.mount(t, size: const Size(852, 393));
      game.sim.canRide = true;
      game.sim.notifyAction('Santuario descubierto', NoticeAction.companions);
      await game.repaint(t);
      await _tap(t, find.byTooltip('Más atajos'));
      final buttons = [
        find.byKey(const ValueKey('movement-stick')),
        find.byKey(const ValueKey('basic-attack')),
        find.byKey(const ValueKey('minimap')),
        find.byTooltip('Velocidad'),
        find.byTooltip('Menú del guardián'),
        find.byTooltip('Pausa'),
        find.byTooltip('Equipo'),
        find.byTooltip('Compañeros'),
        find.byTooltip('Montura'),
        find.byTooltip('Comercio'),
        find.text('Compañeros'),
        find.byTooltip('Anochecer'),
      ];
      final bounds = <Rect>[];
      for (final button in buttons) {
        final rect = t.getRect(button);
        expect(rect.left, greaterThanOrEqualTo(59));
        expect(rect.right, lessThanOrEqualTo(852 - 59));
        expect(rect.bottom, lessThanOrEqualTo(393 - 21));
        for (final other in bounds) {
          expect(rect.overlaps(other), isFalse, reason: '$rect y $other');
        }
        bounds.add(rect);
      }
      await _tap(t, find.text('Compañeros'));
      expect(game.panels, ['pets']);
      await _tap(t, find.byKey(const ValueKey('basic-attack')));
      expect(game.strikes, 1);
      expect(game.sim.targetX, isNull);
    },
  );

  testWidgets('Un dedo mueve y otro golpea una sola vez, incluso al mantener', (
    t,
  ) async {
    final game = _Campaign();
    await game.mount(t, size: const Size(568, 320));
    final enemy = Unit('skeleton', 2.2, 1, 200);
    game.sim.units.add(enemy);
    game.sim.step(.25);
    expect(enemy.hp, 200);
    final stick = t.getCenter(find.byKey(const ValueKey('movement-stick')));
    final attack = t.getCenter(find.byKey(const ValueKey('basic-attack')));
    final left = await t.startGesture(stick, pointer: 1);
    await left.moveBy(const Offset(14, 0));
    final right = await t.startGesture(attack, pointer: 2);
    final after = enemy.hp;
    expect(after, lessThan(200));
    expect(game.sim.moving, isTrue);
    expect(game.strikes, 1);
    game.sim.step(.15);
    expect(game.sim.x, greaterThan(1));
    expect(game.sim.y, lessThan(1));
    await left.up();
    game.sim.step(1.25);
    await game.repaint(t);
    expect(enemy.hp, after);
    expect(game.sim.moving, isFalse);
    expect(game.strikes, 1);
    await right.up();
    expect(game.strikes, 1);
    await t.tapAt(attack);
    await t.tapAt(attack);
    await t.pump();
    expect(game.strikes, 2);
    expect(enemy.hp, lessThan(after));
    expect(game.sim.targetX, isNull);
    expect(game.sim.extra['hits'], 2);
  });

  testWidgets('J requiere soltar la tecla y se bloquea en el menú', (t) async {
    final game = _Campaign();
    await game.mount(t);
    await t.sendKeyDownEvent(LogicalKeyboardKey.keyJ);
    game.sim.step(1);
    await t.sendKeyRepeatEvent(LogicalKeyboardKey.keyJ);
    await t.sendKeyUpEvent(LogicalKeyboardKey.keyJ);
    expect(game.strikes, 1);
    await _tap(t, find.text('Menú'));
    await t.sendKeyEvent(LogicalKeyboardKey.keyJ);
    expect(game.strikes, 1);
    await _tap(t, find.byTooltip('Cerrar'));
    await t.sendKeyEvent(LogicalKeyboardKey.keyJ);
    expect(game.strikes, 2);
  });

  testWidgets('El joystick admite pasos cortos, carrera y zona muerta', (
    t,
  ) async {
    final game = _Campaign();
    await game.mount(t);
    final anchor = t.getCenter(find.byKey(const ValueKey('movement-stick')));
    final finger = await t.startGesture(anchor);
    await finger.moveBy(const Offset(2, 0));
    game.sim.step(.1);
    expect(game.sim.moving, isFalse);
    await finger.moveTo(anchor + const Offset(12, 0));
    game.sim.step(.1);
    final slow = game.sim.x - 1;
    expect(slow, greaterThan(0));
    await finger.moveTo(anchor + const Offset(37, 0));
    game.sim.step(.1);
    expect(game.sim.x - 1 - slow, greaterThan(2 * slow));
    await finger.cancel();
    expect(game.sim.moving, isFalse);
  });

  testWidgets('Aldea, santuario y equipo tienen avisos accionables', (t) async {
    final game = _Campaign();
    await game.mount(t);
    final sim = game.sim;
    sim.target(5, 3);
    sim.step(4);
    await game.repaint(t);
    expect(sim.noticeAction, NoticeAction.companions);
    expect(Simulation.fromJson(sim.toJson()).noticeAction, sim.noticeAction);
    await _tap(t, find.text('Compañeros'));
    expect(game.panels, ['pets']);
    expect(sim.message, isEmpty);
    sim.target(-4, -5);
    sim.step(7);
    await game.repaint(t);
    await _tap(t, find.text('Comerciar'));
    expect(game.panels, ['pets', 'trade']);
    sim.notifyAction('Arma rota', NoticeAction.repair);
    await game.repaint(t);
    await _tap(t, find.text('Ver arma'));
    expect(game.panels.last, 'repair');
    sim.notifyAction('Hallazgo', NoticeAction.equipment);
    await game.repaint(t);
    await _tap(t, find.text('Ver equipo'));
    expect(game.panels.last, 'found');
    sim.notifyAction('Hallazgo', NoticeAction.equipment);
    await game.repaint(t);
    await _tap(t, find.byTooltip('Ocultar aviso'));
    expect(sim.noticeAction, isNull);
    expect(sim.targetX, isNull);
    expect(game.panels, ['pets', 'trade', 'repair', 'found']);
  });

  testWidgets('Atajos, menú y minimapa llevan al panel solicitado', (t) async {
    final game = _Campaign();
    await game.mount(t, size: const Size(568, 320));
    for (final name in ['Equipo', 'Compañeros', 'Comercio']) {
      if (name != 'Equipo') await _tap(t, find.byTooltip('Más atajos'));
      await _tap(t, find.byTooltip(name));
    }
    await _tap(t, find.byKey(const ValueKey('minimap')));
    for (final name in ['Forja', 'Habilidades', 'Atributos']) {
      await _tap(t, find.text('Menú'));
      await _tap(t, find.text(name));
    }
    expect(game.panels, [
      'equipment',
      'pets',
      'trade',
      'map',
      'forge',
      'skills',
      'hero',
    ]);
    expect(game.sim.targetX, isNull);
  });

  testWidgets('La velocidad sigue accesible en una sala de pantalla compacta', (
    t,
  ) async {
    final game = _Campaign();
    game.sim.inDungeon = true;
    await game.mount(t, size: const Size(568, 320));
    final speed = find.byTooltip('Velocidad');
    final menu = find.byTooltip('Menú del guardián');
    expect(t.getRect(speed).right, lessThan(t.getRect(menu).left));
    await _tap(t, speed);
    expect(game.speed, 2);
    expect(game.pauses, isEmpty);
    await _tap(t, menu);
    expect(game.pauses, [true]);
  });

  testWidgets(
    'Las torres indican el día de mejora y lo que consume la fusión',
    (t) async {
      final game = _Campaign();
      final sim = game.sim;
      sim.resources.updateAll((_, _) => 100);
      expect(sim.build('archer', 2, 0), isTrue);
      expect(sim.build('archer', -2, 0), isTrue);
      await game.mount(t);
      await t.tapAt(game.scene.worldToScreen(const Offset(2, 0)));
      await t.pump();
      expect(find.text('Mejora · Día 3'), findsOneWidget);
      expect(find.text('Fusión · Día 3'), findsOneWidget);
      await _tap(t, find.text('Fusión · Día 3'));
      expect(sim.structures, hasLength(3));
      sim.day = 3;
      await game.repaint(t);
      await _tap(t, find.text('Fusionar'));
      expect(find.textContaining('(-2, 0)'), findsOneWidget);
      await _tap(t, find.text('Cancelar'));
      expect(sim.structures.length, 3);
      await _tap(t, find.text('Fusionar'));
      await _tap(t, find.text('Fusionar').last);
      expect(sim.structures.length, 2);
      expect(sim.structures.last.level, 2);
    },
  );

  testWidgets('La noche solo se adelanta después de aceptar', (tester) async {
    final game = _Campaign();
    await game.mount(tester);
    await _tap(tester, find.byTooltip('Anochecer'));
    expect(game.pauses, [true]);
    await _tap(tester, find.text('Cancelar'));
    expect(game.sim.night, isFalse);
    expect(game.pauses, [true, false]);
    await _tap(tester, find.byTooltip('Anochecer'));
    await _tap(tester, find.text('Iniciar la noche'));
    expect(game.sim.night, isTrue);
    expect(find.text('Noche 1'), findsOneWidget);
    expect(find.byTooltip('Anochecer'), findsNothing);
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
    expect(game.pauses, isEmpty);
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
    await game.repaint(tester);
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

  testWidgets(
    'Construir permite desplazar, repetir, cambiar plano y volver al héroe sin explorar',
    (t) async {
      final game = _Campaign();
      final s = game.sim;
      s.resources.updateAll((_, _) => 500);
      await game.mount(t, size: const Size(800, 400));
      final scene = game.scene;
      final known = s.toJson()['known'];
      final before = s.resources['wood'];
      const tile = Offset(2, 0);
      final start = scene.worldToScreen(tile);
      await _tap(t, find.text('Construir'));
      await _tap(t, find.text('Muros'));
      await t.dragFrom(const Offset(450, 161), const Offset(-140, -30));
      await t.pump();
      expect(find.text('Planos'), findsOneWidget);
      expect(scene.pending, isNull);
      expect(s.resources['wood'], before);
      expect(scene.worldToScreen(tile).dx, lessThan(start.dx - 90));
      expect(
        scene.screenToWorld(scene.worldToScreen(tile)).dx,
        closeTo(2, 1e-6),
      );
      await t.tapAt(scene.worldToScreen(tile));
      await t.pump();
      expect(scene.pending, tile);
      expect(find.text('Planos'), findsOneWidget);
      final focus = scene.viewFocus;
      await _tap(t, find.text('Colocar'));
      expect(s.structures.last.x, 2);
      expect(scene.viewFocus, focus);
      expect(scene.pending, isNull);
      await t.tapAt(scene.worldToScreen(const Offset(0, 2)));
      await t.pump();
      await _tap(t, find.text('Colocar'));
      expect(s.structures, hasLength(3));
      await _tap(t, find.text('Planos'));
      await _tap(t, find.text('Torres'));
      expect(scene.viewFocus, focus);
      await _tap(t, find.byTooltip('Centrar en el altar'));
      expect(scene.viewFocus, Offset.zero);
      await _tap(t, find.byTooltip('Centrar en el héroe'));
      expect(scene.worldToScreen(tile), start);
      expect(s.targetX, isNull);
      expect(s.toJson()['known'], known);
      expect(s.moving, isFalse);
      await _tap(t, find.byTooltip('Cerrar construcción'));
      expect(scene.worldToScreen(tile), start);
    },
  );

  testWidgets(
    'Abrir los planos durante una caminata mantiene el suelo inmóvil',
    (t) async {
      final game = _Campaign();
      await game.mount(t, size: const Size(800, 400));
      final hero = game.sim;
      const tile = Offset(2, 0);
      hero.target(0, 2);
      final before = Offset(hero.x, hero.y);
      final screen = game.scene.worldToScreen(tile);
      await _tap(t, find.text('Construir'));
      hero.step(.16);
      await game.repaint(t);
      expect(Offset(hero.x, hero.y), isNot(before));
      expect(game.scene.viewFocus, before);
      expect(
        (game.scene.worldToScreen(tile) - screen).distance,
        lessThan(1e-6),
      );
      await _tap(t, find.byTooltip('Centrar en el héroe'));
      final center = Offset(hero.x, hero.y);
      expect(game.scene.viewFocus, center);
      hero.step(.16);
      await game.repaint(t);
      expect(game.scene.viewFocus, center);
      await _tap(t, find.byTooltip('Cerrar construcción'));
      expect(game.scene.viewFocus, Offset(hero.x, hero.y));
      expect(game.scene.viewFocus, isNot(center));
    },
  );

  testWidgets(
    'Salir del encuadre retira el destino sin gastar ni abandonar el plano',
    (t) async {
      final game = _Campaign();
      final s = game.sim;
      s.resources.updateAll((_, _) => 100);
      await game.mount(t, size: const Size(800, 400));
      await _tap(t, find.text('Construir'));
      await _tap(t, find.text('Muros'));
      await _tap(t, find.byTooltip('Plegar planos'));
      await t.tapAt(game.scene.worldToScreen(const Offset(2, 0)));
      await t.pump();
      expect(find.text('Colocar'), findsOneWidget);
      await t.dragFrom(const Offset(680, 162), const Offset(-630, 0));
      await t.pump();
      expect(find.text('Colocar'), findsNothing);
      expect(game.scene.pending, isNull);
      expect(game.scene.preview, 'wall');
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(s.structures, hasLength(1));
      expect(s.resources['stone'], 100);
    },
  );

  testWidgets(
    'El zoom de planos sigue la pinza y al cerrar restaura la cámara',
    (t) async {
      final game = _Campaign();
      await game.mount(t, size: const Size(800, 400));
      final scene = game.scene;
      final start = scene.worldToScreen(Offset.zero);
      await _tap(t, find.text('Construir'));
      final a = await t.startGesture(const Offset(260, 160), pointer: 1);
      final b = await t.startGesture(const Offset(340, 160), pointer: 2);
      for (var i = 0; i < 4; i++) {
        await a.moveBy(const Offset(-9, 0));
        await b.moveBy(const Offset(20, 0));
        await t.pump();
      }
      await a.up();
      await b.up();
      await t.pump();
      expect(scene.zoom, greaterThan(1));
      expect(scene.pending, isNull);
      expect(game.sim.targetX, isNull);
      expect(game.sim.structures, hasLength(1));
      await _tap(t, find.byTooltip('Cerrar construcción'));
      expect(scene.zoom, 1);
      expect(scene.worldToScreen(Offset.zero), start);
    },
  );

  test('Reubicar preserva nivel, bendición, vida y posición en la campaña', () {
    final sim = Simulation(seed: 95, difficulty: 'Aprendiz')..day = 11;
    sim.resources.updateAll((_, _) => 150);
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
      game.sim.target(13, -2);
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

  testWidgets('El plano guiado centra el altar y solo cobra al confirmar', (
    t,
  ) async {
    final game = _Campaign();
    final sim = game.sim;
    final scene = game.scene;
    sim.target(1, 4);
    sim.step(10);
    await game.mount(t, size: const Size(568, 320));
    final guide = find.byKey(const ValueKey('preparation-guide'));
    expect(find.textContaining('Extrae piedra'), findsOneWidget);
    await t.tapAt(scene.worldToScreen(const Offset(3, -3)));
    sim.step(10);
    await game.repaint(t);
    final hero = Offset(sim.x, sim.y);
    final before = {...sim.resources};
    final price = sim.cost('archer');
    final hint = t.getRect(guide);
    for (final key in ['minimap', 'movement-stick', 'basic-attack']) {
      expect(hint.overlaps(t.getRect(find.byKey(ValueKey(key)))), isFalse);
    }
    await _tap(t, find.text('Abrir plano · Arqueros'));
    expect(scene.viewFocus, Offset.zero);
    expect(scene.preview, 'archer');
    expect(guide, findsNothing);
    await t.dragFrom(const Offset(430, 142), const Offset(-47, -14));
    await t.pump();
    expect(scene.viewFocus, isNot(Offset.zero));
    await t.tapAt(scene.worldToScreen(Offset.zero));
    await t.pump();
    await _tap(t, find.text('Colocar'));
    expect(sim.prepDefense, isFalse);
    await t.tapAt(scene.worldToScreen(const Offset(2, 0)));
    await t.pump();
    expect(sim.resources, before);
    await _tap(t, find.text('Colocar'));
    expect(sim.prepDefense, isTrue);
    expect(sim.structures.last.type, 'archer');
    for (final e in price.entries) {
      expect(sim.stock(e.key), before[e.key]! - e.value);
    }
    await _tap(t, find.text('Volver al héroe'));
    expect(scene.preview, isNull);
    expect(scene.viewFocus, hero);
    sim.step(4);
    await game.repaint(t);
    expect(find.textContaining('rocío'), findsOneWidget);
    await t.tapAt(scene.worldToScreen(const Offset(3, 2)));
    sim.step(10);
    await game.repaint(t);
    await _tap(t, find.text('Preparar Néctar'));
    expect(game.panels.single, 'nectar');
    expect(sim.bottles(nectarSlot), 0);
    expect(t.takeException(), isNull);
  });

  testWidgets('La pista se adapta al almacén y permite cerrar sin gastar', (
    t,
  ) async {
    final game = _Campaign();
    final s = game.sim;
    s.target(1, 4);
    s.step(7);
    s.target(-4, 2);
    s.step(7);
    s.resources.updateAll((_, _) => 0);
    await game.mount(t, size: const Size(915, 412));
    expect(find.text('Madera ×4  ·  Piedra ×3'), findsOneWidget);
    s.resources.addAll(s.cost('wall'));
    await game.repaint(t);
    final before = {...s.resources};
    await _tap(t, find.text('Abrir plano · Muralla'));
    expect(game.scene.preview, 'wall');
    await _tap(t, find.text('Planos'));
    expect(find.text('Puerta'), findsOneWidget);
    await _tap(t, find.byTooltip('Cerrar construcción'));
    await _tap(t, find.byTooltip('Ocultar pistas'));
    expect(game.scene.preview, isNull);
    expect(s.outingHidden, isTrue);
    expect(s.resources, before);
    expect(s.prepStep, PrepStep.defense);
  });

  testWidgets(
    'La invitación espera la recompensa, deja andar y abre Compañeros',
    (t) async {
      final game = _Campaign();
      final s = game.sim
        ..night = true
        ..step(1 / 30);
      await game.mount(t, size: const Size(568, 320));
      final trip = find.byKey(const ValueKey('dawn-trip'));
      expect(find.text('Primera expedición · Ir al santuario'), findsOneWidget);
      expect(trip, findsNothing);
      await _tap(t, find.text(s.choices.first.split(' · ').first));
      expect(s.moving, isFalse);
      expect(trip, findsNothing);
      s.step(4);
      await game.repaint(t);
      expect(trip, findsOneWidget);
      await _tap(t, trip);
      expect(s.moving, isTrue);
      expect(trip, findsNothing);
      s.step(6);
      await game.repaint(t);
      expect(s.canRide, isTrue);
      expect(trip, findsNothing);
      expect(s.noticeAction, NoticeAction.companions);
      await _tap(t, find.text('Compañeros').first);
      expect(game.panels.single, 'pets');
    },
  );

  testWidgets('Una guía oculta no reaparece en combate ni en la recompensa', (
    t,
  ) async {
    final game = _Campaign();
    final s = game.sim..setOutingHidden(true);
    s.units.add(Unit('skeleton', 2, 1, 90));
    await game.mount(t);
    expect(find.byKey(const ValueKey('combat-guide')), findsNothing);
    s.units.clear();
    s
      ..night = true
      ..step(1 / 30);
    await game.repaint(t);
    expect(find.textContaining('Primera expedición'), findsNothing);
    s
      ..choose(0)
      ..step(4);
    await game.repaint(t);
    expect(find.byKey(const ValueKey('dawn-trip')), findsNothing);
    expect(s.moving, isFalse);
    s.setOutingHidden(false);
    await game.repaint(t);
    expect(find.byKey(const ValueKey('dawn-trip')), findsOneWidget);
  });

  testWidgets('El acceso a la forja no fabrica ni insiste al volver', (
    t,
  ) async {
    final game = _Campaign();
    final s = game.sim;
    s
      ..target(1, 4)
      ..step(10)
      ..target(3, -3)
      ..step(10);
    expect(s.build('wall', 2, 0), isTrue);
    s.gainIngredient('dew', 1);
    expect(s.brew(nectarSlot), isTrue);
    s
      ..gain('iron', 6)
      ..dismissNotice();
    await game.mount(t);
    final stock = {...s.resources};
    await _tap(t, find.text('Forja una espada'));
    expect(game.panels.single, 'forge');
    await game.repaint(t);
    expect(find.text('Forja una espada'), findsNothing);
    expect(s.resources, stock);
    expect(s.extra['lesson:forge'], isNull);
  });
}
