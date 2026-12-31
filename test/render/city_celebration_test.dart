import 'dart:ui' as ui;

import 'package:flame/game.dart' show GameWidget, Vector2;
import 'package:flutter/widgets.dart' hide Simulation;
import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/game/simulation.dart';
import 'package:last_altar/render/scene.dart';

Simulation _camp() {
  final s = Simulation(seed: 417, difficulty: 'Héroe')..day = 7;
  s.resources.updateAll((_, _) => 100);
  const people = [Settler.doros, Settler.irene];
  s.extra['folk'] = <String, dynamic>{
    for (final who in people) who.name: <String, dynamic>{},
  };
  expect(s.build('house', -2, 2), isTrue);
  for (final who in people) {
    expect(s.welcome(who), isTrue);
  }
  expect(s.build('mine', -3, 0), isTrue);
  expect(s.setWork(Settler.doros, s.structures.last), isTrue);
  expect(s.build('wall', 0, -4), isTrue);
  return s;
}

void main() {
  for (final mode in ['normal', 'sin partículas', 'movimiento reducido']) {
    testWidgets('La llama celebra solo el ascenso en vivo · $mode', (t) async {
      final camp = _camp();
      final live = AltarScene(camp)..pauseEngine();
      expect(camp.advanceCity(CityRank.village, CityPolicy.workshops), isTrue);
      final restored = AltarScene(Simulation.fromJson(camp.toJson()))
        ..pauseEngine();
      final scenes = [live, restored];
      for (final scene in scenes) {
        await t.runAsync(scene.loadScenery);
        scene.sim.extra['particles'] = mode != 'sin partículas';
        scene.reduceMotion = mode == 'movimiento reducido';
      }
      await t.pumpWidget(
        Stack(
          alignment: Alignment.center,
          children: [for (final scene in scenes) GameWidget(game: scene)],
        ),
      );
      await t.pump();
      for (final scene in scenes) {
        scene.pauseEngine();
        scene.onGameResize(Vector2(480, 256));
      }

      Future<int?> frame(AltarScene scene) async {
        final saved = scene.sim.toJson();
        final recorder = ui.PictureRecorder();
        final p = scene.worldToScreen(Offset.zero);
        scene.render(ui.Canvas(recorder)..translate(88 - p.dx, 116 - p.dy));
        final picture = recorder.endRecording();
        final hash = await t.runAsync(() async {
          final image = await picture.toImage(176, 160);
          final bytes = await image.toByteData();
          image.dispose();
          return Object.hashAll(bytes!.buffer.asUint32List());
        });
        picture.dispose();
        expect(scene.sim.toJson(), saved);
        return hash;
      }

      // A paused menu repaint should neither consume nor show the effect.
      expect(await frame(live), await frame(restored));
      for (final scene in scenes) {
        scene.update(.05);
        scene.reduceMotion = false;
        scene.sim.extra['particles'] = true;
        for (int i = 0; i < 6; i++) scene.update(.1);
      }
      final quiet = await frame(restored);
      expect(
        await frame(live),
        mode == 'normal' ? isNot(quiet) : equals(quiet),
      );

      for (final scene in scenes) {
        for (int i = 0; i < 12; i++) scene.update(.1);
      }
      expect(await frame(live), await frame(restored));
      await t.pumpWidget(const SizedBox.shrink());
    });
  }
}
