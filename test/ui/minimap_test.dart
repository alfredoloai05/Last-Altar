import 'package:flame/game.dart' show Vector2;
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/widgets.dart' hide Simulation;
import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/game/simulation.dart';
import 'package:last_altar/render/scene.dart';
import 'package:last_altar/ui/minimap.dart';

class _Chart {
  final sim = Simulation(seed: 240425, difficulty: 'Héroe');
  late final scene = AltarScene(sim);
  final key = GlobalKey();

  Future<int> draw(WidgetTester tester) async {
    await tester.pumpWidget(
      Center(
        child: RepaintBoundary(
          key: key,
          child: MiniMap(scene: scene),
        ),
      ),
    );
    final surface =
        key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final hash = await tester.runAsync(() async {
      final bitmap = await surface.toImage(pixelRatio: 2);
      final pixels = await bitmap.toByteData();
      bitmap.dispose();
      return Object.hashAll(pixels!.buffer.asUint32List());
    });
    return hash!;
  }
}

void main() {
  testWidgets('La orientación respeta la cámara isométrica a cualquier zoom', (
    tester,
  ) async {
    final game = _Chart().scene;
    game.onGameResize(Vector2(800, 400));
    for (final zoom in [.7, 1.0, 1.45, 2.3]) {
      game.zoom = zoom;
      for (final tile in [
        const Offset(1, -1),
        const Offset(2, 2),
        const Offset(-3.2, 1.8),
      ]) {
        final projected =
            game.worldToScreen(tile) - game.worldToScreen(Offset.zero);
        final chart = mapProjection(tile.dx, tile.dy);
        expect((chart - projected / (8 * zoom)).distance, lessThan(1e-6));
      }
    }
  });

  testWidgets(
    'La niebla oculta portales y enemigos hasta entrar en territorio conocido',
    (tester) async {
      final chart = _Chart();
      await tester.runAsync(chart.scene.loadScenery);
      final s = chart.sim;
      final before = s.toJson();
      final world = await chart.draw(tester);
      expect(s.toJson(), before);
      // (9, 9) falls inside the chart, just beyond the initial reveal radius.
      expect(s.revealed(9, 9), isFalse);
      final foe = Unit('skeleton', 9, 9, 40);
      s.units.add(foe);
      s.portals.add((9, 9));
      expect(await chart.draw(tester), world);

      foe.x = 6;
      foe.y = 2;
      final marked = await chart.draw(tester);
      expect(marked, isNot(world));
      foe.boss = true;
      expect(await chart.draw(tester), isNot(marked));
      foe.hp = 0;
      expect(await chart.draw(tester), world);
      s.portals.add((-3, 2));
      expect(await chart.draw(tester), isNot(world));
    },
  );

  testWidgets('Una multitud superpuesta conserva una marca y destaca al jefe', (
    tester,
  ) async {
    final chart = _Chart();
    final group = chart.sim.units;
    group.add(Unit('skeleton', 6, 2, 40));
    final single = await chart.draw(tester);
    group.addAll(List.generate(999, (_) => Unit('skeleton', 6, 2, 40)));
    expect(await chart.draw(tester), single);
    group.last.boss = true;
    expect(await chart.draw(tester), isNot(single));
  });

  testWidgets('La patrulla se mueve en el minimapa aun sin enemigos', (
    tester,
  ) async {
    const who = Settler.thais;
    final chart = _Chart();
    final s = chart.sim
      ..day = 6
      ..extra['folk'] = <String, dynamic>{who.name: <String, dynamic>{}};
    s.resources.updateAll((_, v) => 100);
    final post = Structure('barracks', -2, 0, 140);
    s.structures.addAll([
      Structure('house', 2, 0, 140),
      post,
      Structure('gate', -4, 0, 220),
    ]);
    expect(s.welcome(who), isTrue);
    expect(s.setWork(who, post), isTrue);
    expect(s.commandSquad(1, GuardOrder.patrol, gate: (-4, 0)), isTrue);
    s.skipDay();
    s.units.clear();
    final first = await chart.draw(tester);
    s.step(.4);
    s.units.clear();
    expect(s.guardPosition(who)?.moving, isTrue);
    expect(await chart.draw(tester), isNot(first));
  });

  testWidgets(
    'La flecha gira antes de dar el primer paso y la bandera sigue el destino',
    (tester) async {
      final chart = _Chart();
      final s = chart.sim;
      final initial = await chart.draw(tester);
      s.move(-1, 1);
      expect(await chart.draw(tester), isNot(initial));
      expect((s.x, s.y), (1.0, 1.0));
      s.move(1, 0);
      expect(await chart.draw(tester), initial);
      s.target(3, 0);
      expect(await chart.draw(tester), isNot(initial));
      s.move(1, 0);
      expect(await chart.draw(tester), initial);
    },
  );

  testWidgets('El árbol desaparece al talarlo y vuelve al regenerarse', (
    tester,
  ) async {
    final chart = _Chart();
    await tester.runAsync(chart.scene.loadScenery);
    final s = chart.sim;
    s.target(1, 4);
    for (int i = 0; i < 60 && !s.gathering; i++) {
      s.step(1 / 30);
    }
    expect(s.gathering, isTrue);
    s.move(1, 0);
    s.move(0, 0);
    final forest = await chart.draw(tester);
    s.target(1, 4);
    s.step(2);
    expect(s.feature(1, 4), isEmpty);
    expect(await chart.draw(tester), isNot(forest));
    s.day += 3;
    expect(s.feature(1, 4), 'wood');
    expect(await chart.draw(tester), forest);
  });

  testWidgets('Un cambio estructural actualiza el plano sin mover al héroe', (
    tester,
  ) async {
    final chart = _Chart();
    await tester.runAsync(chart.scene.loadScenery);
    final initial = await chart.draw(tester);
    final s = chart.sim;
    final tower = Structure('archer', -2, 1, 100);
    s.structures.add(tower);
    final built = await chart.draw(tester);
    expect(built, isNot(initial));
    tower.level = 5;
    expect(await chart.draw(tester), isNot(built));
    tower.hp = 0;
    expect(await chart.draw(tester), initial);
  });

  testWidgets(
    'La mazmorra excluye el exterior y muestra el botín al despejar la sala',
    (tester) async {
      final chart = _Chart();
      await tester.runAsync(chart.scene.loadScenery);
      final s = chart.sim;
      s.target(13, -2);
      s.step(6);
      expect(s.inDungeon, isTrue);
      s.units.clear();
      final room = await chart.draw(tester);
      s.structures.add(Structure('archer', 3, 2, 60));
      s.portals.add((2, 1));
      expect(await chart.draw(tester), room);
      s.step(.04);
      expect(s.feature(0, -3), 'chest');
      expect(await chart.draw(tester), isNot(room));
    },
  );
}
