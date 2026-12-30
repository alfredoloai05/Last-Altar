import 'dart:ui' as ui;

import 'package:flame/game.dart' show GameWidget, Vector2;
import 'package:flutter/widgets.dart' hide Simulation;
import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/game/simulation.dart';
import 'package:last_altar/render/scene.dart';

void main() {
  testWidgets('La luz y la evolución de edificios son locales a la escena', (
    tester,
  ) async {
    final sim = Simulation(seed: 405, difficulty: 'Héroe');
    final scene = AltarScene(sim);
    await tester.runAsync(scene.loadScenery);
    await tester.pumpWidget(GameWidget(game: scene));
    await tester.pump();
    scene.pauseEngine();
    scene.onGameResize(Vector2(480, 256));

    Future<int?> frame() async {
      final before = sim.toJson();
      final recorder = ui.PictureRecorder();
      scene.render(ui.Canvas(recorder));
      final picture = recorder.endRecording();
      final hash = await tester.runAsync(() async {
        final image = await picture.toImage(480, 256);
        final bytes = await image.toByteData();
        image.dispose();
        return Object.hashAll(bytes!.buffer.asUint32List());
      });
      picture.dispose();
      expect(sim.toJson(), before);
      return hash;
    }

    final palettes = <int?>{};
    for (final left in [150.0, 80.0, 8.0]) {
      sim.phaseLeft = left;
      palettes.add(await frame());
    }
    sim.night = true;
    for (final event in [
      '',
      'Eclipse',
      'Luna de sangre',
      'Fractura',
      'Marea ósea',
    ]) {
      sim.nightEvent = event;
      palettes.add(await frame());
    }
    expect(palettes, hasLength(8));

    // With the clock frozen, disabling particles clears transient effects.
    // Restoring them must not replay earlier work or demolitions.
    Future<void> expectTransient() async {
      final active = await frame();
      sim.extra['particles'] = false;
      await frame();
      sim.extra['particles'] = true;
      final settled = await frame();
      expect(active, isNot(settled));
      expect(await frame(), settled);
    }

    final tower = Structure('archer', 2, -1, 120);
    sim.structures.add(tower);
    sim.built++;
    await expectTransient();
    tower.level++;
    await frame();
    scene.update(.1);
    await expectTransient();
    tower.hp = 18;
    await frame();
    tower.hp = 0;
    sim.structures.remove(tower);
    await frame();
    scene.update(.1);
    await expectTransient();
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
