import 'dart:ui' as ui;

import 'package:flame/game.dart' show Vector2;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Simulation;
import 'package:last_altar/game/simulation.dart';
import 'package:last_altar/render/scene.dart';
import 'package:last_altar/ui/explore.dart';
import 'package:last_altar/ui/hud.dart';
import 'package:last_altar/ui/market.dart';
import 'package:last_altar/ui/settlement.dart';

Future<void> _mount(WidgetTester t, Widget panel) async {
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = const Size(568, 320);
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(home: Scaffold(body: panel)));
}

Future<void> _tap(WidgetTester t, Finder target) async {
  await t.ensureVisible(target);
  await t.pump();
  await t.tap(target);
  await t.pump();
}

void main() {
  testWidgets(
    'Tocar al habitante abre su ficha y el inmueble sigue siendo seleccionable',
    (t) async {
      final s = Simulation(seed: 405, difficulty: 'Héroe');
      s.visit('village');
      s.step(6);
      s.target(1, 1);
      s.step(6);
      s.build('house', -2, 0);
      final who = s.refugees.single;
      expect(s.welcome(who), isTrue);
      final scene = AltarScene(s);
      await t.runAsync(scene.loadScenery);
      final pulse = ValueNotifier(0);
      addTearDown(pulse.dispose);
      final opened = <Settler>[];
      await _mount(
        t,
        GameHud(
          sim: s,
          scene: scene,
          refresh: pulse,
          onPanel: (_) {},
          onResident: opened.add,
          speed: 1,
          onPause: (_) {},
          onSpeed: (_) {},
        ),
      );
      await t.pump();
      await t.pump(const Duration(milliseconds: 120));
      final house = scene.worldToScreen(const Offset(-2, 0));
      final person = house - Offset(scene.tileWidth * .53, 0);
      expect(scene.residentAt(person), who);
      await t.tapAt(person);
      await t.pump();
      expect(opened, [who]);
      expect(s.targetX, isNull);
      await t.tapAt(house);
      await t.pump();
      expect(find.text('Reubicar'), findsOneWidget);
      await _tap(t, find.byTooltip('Cerrar estructura'));
      await _tap(t, find.text('Construir'));
      await t.tapAt(person);
      await t.pump();
      expect(opened, [who]);
      expect(scene.pending, isNotNull);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets('El atajo de vivienda abre los seis planos en móvil compacto', (
    t,
  ) async {
    final s = Simulation(seed: 405, difficulty: 'Héroe')..day = 6;
    final scene = AltarScene(s);
    final pulse = ValueNotifier(0);
    addTearDown(pulse.dispose);
    final panels = <String>[];
    Widget hud(int request) => GameHud(
      sim: s,
      scene: scene,
      refresh: pulse,
      onPanel: panels.add,
      speed: 1,
      onPause: (_) {},
      onSpeed: (_) {},
      houseRequest: request,
    );
    await _mount(t, hud(0));
    await t.pumpWidget(MaterialApp(home: Scaffold(body: hud(1))));
    await t.pump(const Duration(milliseconds: 100));
    for (final plan in villagePlans.values) {
      expect(find.text(plan.title), findsOneWidget);
    }
    expect(scene.preview, 'house');
    final tile = scene.worldToScreen(const Offset(2, 0));
    await t.tapAt(tile);
    await t.pump();
    await _tap(t, find.text('Colocar'));
    expect(s.beds, 2);
    await _tap(t, find.byTooltip('Cerrar construcción'));
    await t.tapAt(tile);
    await t.pump();
    await _tap(t, find.byTooltip('Refugio'));
    expect(panels, ['settlement']);
    expect(t.takeException(), isNull);
  });

  testWidgets('El mercader abre el refugio cuando hay viajeros', (t) async {
    final s = Simulation(seed: 405, difficulty: 'Héroe');
    s.visit('village');
    s.step(6);
    bool opened = false;
    await _mount(t, Market(s, false, () {}, onRefuge: () => opened = true));
    await _tap(t, find.text('Refugio · 1'));
    expect(opened, isTrue);
    expect(t.takeException(), isNull);
  });

  testWidgets('Refugio en móvil compacto permite acoger y asignar trabajo', (
    t,
  ) async {
    final s = Simulation(seed: 405, difficulty: 'Héroe');
    s.resources.updateAll((k, v) => 150);
    s.visit('village');
    s.step(6);
    final who = s.refugees.single;
    s.build('house', 2, 0);
    s.build('mine', -2, 0);
    await _mount(t, SettlementPanel(sim: s, close: () {}));
    await _tap(t, find.textContaining('Acoger ·'));
    expect(s.residents.single, who);
    await _tap(t, find.text('Mina · -2, 0'));
    expect(s.workplace(who), isNull);
    await _tap(t, find.text('Asignar a ${who.title}'));
    expect(s.workplace(who), s.structures.last);
    await _tap(t, find.text('Dejar el puesto'));
    expect(s.workplace(who), isNull);
    await _tap(t, find.text('Edificios'));
    expect(find.text('Cuartel'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('Desde la mina, Doros confirma su turno tras ver la diferencia', (
    t,
  ) async {
    final s = Simulation(seed: 417, difficulty: 'Héroe');
    s.resources.updateAll((k, v) => 100);
    s.visit('village');
    s.step(6);
    s.build('house', 2, 0);
    s.build('mine', -2, 0);
    final mine = s.structures.last;
    await _mount(t, SettlementPanel(sim: s, initialPost: mine, close: () {}));
    await _tap(t, find.textContaining('Acoger ·'));
    expect(
      find.textContaining('30 s sin personal · 24 s con Doros'),
      findsOneWidget,
    );
    expect(s.workerAt(mine), isNull);
    await _tap(t, find.text('Asignar a Doros'));
    expect(s.workerAt(mine), Settler.doros);
    expect(find.textContaining('Hierro ×1 en 24 s de día'), findsOneWidget);
    await _tap(t, find.text('Volver'));
    expect(find.text('Dejar el puesto'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets(
    'El refugio vacío ofrece crear vivienda o viajar al primer encuentro',
    (t) async {
      final s = Simulation(seed: 405, difficulty: 'Héroe');
      bool build = false, close = false;
      await _mount(
        t,
        SettlementPanel(
          sim: s,
          close: () => close = true,
          buildHouse: () => build = true,
        ),
      );
      await _tap(t, find.text('Construir en la aldea'));
      expect(build, isTrue);
      await _tap(t, find.text('Ir a la aldea'));
      expect(close, isTrue);
      expect(s.moving, isTrue);
      expect(s.refugees, isEmpty);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets('En la ficha compacta se puede entrenar, equipar y llamar', (
    t,
  ) async {
    final s = Simulation(seed: 405, difficulty: 'Héroe');
    s.resources.updateAll((k, v) => 15);
    s.recruit('lion');
    final pet = s.pets.first;
    pet.bond!.trust = 3;
    var closed = false;
    await _mount(
      t,
      ExplorePanel(sim: s, pets: true, close: () => closed = true),
    );
    await _tap(t, find.text('Vínculo · 3'));
    await _tap(t, find.text('Entrenar · 3'));
    expect(s.trust(pet), 5);
    await _tap(t, find.textContaining('Coraza ·'));
    expect(pet.bond!.armor, isTrue);
    await _tap(t, find.textContaining('Activar ·'));
    expect(closed, isTrue);
    expect(s.invulnerable, 2);
    expect(t.takeException(), isNull);
  });

  testWidgets('Un nombre editado se conserva al cambiar la orden', (t) async {
    final s = Simulation(seed: 405, difficulty: 'Héroe');
    s.recruit('wolf');
    await _mount(t, ExplorePanel(sim: s, pets: true, close: () {}));
    await _tap(t, find.text('Vínculo · 0'));
    await _tap(t, find.byTooltip('Cambiar nombre'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextFormField), 'Argos');
    await _tap(t, find.text('Guardar'));
    await t.pumpAndSettle();
    await _tap(t, find.text('Órdenes'));
    await _tap(t, find.text('Atacar'));
    expect(s.pets.single.title, 'Argos');
    expect(s.pets.single.order, 'Atacar');
    expect(t.takeException(), isNull);
  });

  testWidgets('Edificios y habitantes se dibujan sin cambiar la campaña', (
    t,
  ) async {
    final s = Simulation(seed: 405, difficulty: 'Héroe');
    s.resources.updateAll((k, v) => 300);
    s.visit('village');
    s.step(6);
    s.day = 6;
    for (final (i, type) in villagePlans.keys.indexed) {
      expect(s.build(type, i - 3, i == 3 ? 2 : 0), isTrue);
    }
    final who = s.refugees.single;
    s.welcome(who);
    s.setWork(who, s.structures.last);
    s.x = 1;
    s.y = 1;
    final game = AltarScene(s);
    await t.runAsync(game.loadScenery);
    game.onGameResize(Vector2(640, 320));
    for (final night in [false, true]) {
      s.night = night;
      final before = s.toJson();
      final recorder = ui.PictureRecorder();
      game.render(ui.Canvas(recorder));
      recorder.endRecording().dispose();
      expect(s.toJson(), before);
    }
    expect(t.takeException(), isNull);
  });
}
