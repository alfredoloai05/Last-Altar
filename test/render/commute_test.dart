import 'dart:ui' as ui;

import 'package:flame/game.dart' show GameWidget, Vector2;
import 'package:flutter/widgets.dart' hide Simulation;
import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/game/simulation.dart';
import 'package:last_altar/render/scene.dart';

Simulation _village(List<Settler> people, List<Structure> buildings) {
  final sim = Simulation(seed: 417, difficulty: 'Héroe')
    ..extra['particles'] = false
    ..extra['folk'] = <String, dynamic>{
      for (final who in people) who.name: <String, dynamic>{},
    };
  sim.resources.updateAll((_, v) => 100);
  sim.structures.addAll(buildings);
  for (final who in people) {
    expect(sim.welcome(who), isTrue);
  }
  return sim;
}

Future<AltarScene> _mount(WidgetTester tester, Simulation sim) async {
  final scene = AltarScene(sim);
  await tester.runAsync(scene.loadScenery);
  await tester.pumpWidget(GameWidget(game: scene));
  await tester.pump();
  scene.pauseEngine();
  scene.onGameResize(Vector2(568, 320));
  return scene;
}

void _render(AltarScene scene, double seconds) {
  final sim = scene.sim;
  sim.phaseLeft = sim.dayLength - seconds;
  final before = sim.toJson();
  final recorder = ui.PictureRecorder();
  scene.render(ui.Canvas(recorder));
  recorder.endRecording().dispose();
  expect(sim.toJson(), before);
}

Settler? _at(AltarScene scene, double x, double y) {
  final p = scene.worldToScreen(Offset(x, y));
  return scene.residentAt(p.translate(0, -13 * scene.tileWidth / 64));
}

void main() {
  testWidgets('Irene vuelve a casa y regresa al turno con el reloj del día', (
    tester,
  ) async {
    const who = Settler.irene;
    final post = Structure('farm', -3, 2, 125);
    final sim = _village([who], [Structure('house', 1, 3, 140), post]);
    expect(sim.setWork(who, post), isTrue);
    final scene = await _mount(tester, sim);
    for (final (seconds, x) in [
      (0.0, -3.0),
      (12.5, -2.5),
      (14.0, -1.0),
      (16.0, 0.0),
      (19.5, -.5),
      (22.0, -3.0),
    ]) {
      _render(scene, seconds);
      expect(_at(scene, x, 3), who, reason: 'Segundo $seconds');
    }
    // A repaint or UI animation cannot advance a paused shift.
    for (var i = 0; i < 15; i++) {
      scene.update(.1);
    }
    scene.zoom = 1.15;
    _render(scene, 14);
    expect(_at(scene, -1, 3), who);
    scene.reduceMotion = true;
    _render(scene, 14);
    expect(_at(scene, -3, 3), who);
    scene.reduceMotion = false;
    sim.units.add(Unit('skeleton', 1, 2, 50));
    _render(scene, 14);
    expect(_at(scene, -1, 3), isNull);
    sim.units.clear();
    sim.night = true;
    _render(scene, 14);
    expect(_at(scene, -1, 3), isNull);
    expect(_at(scene, -3, 3), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Una calle bloqueada se recalcula, una puerta deja pasar', (
    tester,
  ) async {
    const who = Settler.irene;
    final post = Structure('farm', -3, 2, 125);
    final sim = _village([who], [Structure('house', 1, 3, 140), post]);
    expect(sim.setWork(who, post), isTrue);
    final scene = await _mount(tester, sim);
    _render(scene, 13);
    expect(_at(scene, -2, 3), who);
    sim.structures.add(Structure('wall', -2, 3, 260));
    _render(scene, 13);
    expect(_at(scene, -2, 3), isNull);
    sim.structures.last = Structure('gate', -2, 3, 220);
    _render(scene, 13);
    expect(_at(scene, -2, 3), who);
    sim.structures.last = Structure('gate', 2, 4, 220);
    sim.structures.addAll([
      Structure('wall', -2, 3, 260),
      Structure('wall', -4, 3, 260),
      Structure('wall', -3, 4, 260),
    ]);
    _render(scene, 16);
    expect(_at(scene, -3, 3), who);
    expect(_at(scene, 0, 3), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('La cama sigue el orden de acogida y el móvil limita el grupo', (
    tester,
  ) async {
    final sim = _village(
      [Settler.melia, Settler.doros, Settler.irene, Settler.thais],
      [Structure('house', -3, 0, 140), Structure('house', -1, 2, 140)],
    );
    final scene = await _mount(tester, sim);
    _render(scene, 4);
    expect(_at(scene, -1, 3), Settler.irene);
    expect(_at(scene, -3, 1), Settler.melia);
    expect(_at(scene, -2, 0), Settler.doros);
    expect(_at(scene, 0, 2), isNull);
    sim.day = 2;
    _render(scene, 4);
    expect(_at(scene, -1, 3), Settler.thais);
    expect(_at(scene, 0, 2), isNull);
    scene.onGameResize(Vector2(852, 393));
    _render(scene, 4);
    expect(_at(scene, 0, 2), Settler.thais);
    expect(sim.residents, hasLength(4));
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
