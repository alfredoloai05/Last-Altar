import 'dart:ui' as ui;

import 'package:flame/game.dart' show GameWidget, Vector2;
import 'package:flutter/widgets.dart' hide Simulation;
import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/game/simulation.dart';
import 'package:last_altar/render/scene.dart';

void main() {
  testWidgets('La muralla conecta esquinas, ramales y puertas en su casilla', (
    tester,
  ) async {
    final sim = Simulation(seed: 417, difficulty: 'Héroe')
      ..extra['particles'] = false
      ..extra['shadows'] = false;
    final scene = AltarScene(sim);
    await tester.runAsync(scene.loadScenery);
    await tester.pumpWidget(GameWidget(game: scene));
    await tester.pump();
    scene.pauseEngine();
    scene.onGameResize(Vector2(800, 400));
    const tile = Offset(-3, 0);

    // At scale 1, the nearest neighbour is centred 32 px to either side.
    // Only sample the middle 16 px so adding a wall cannot pass the test
    // merely by drawing its own sprite next to the unchanged central one.
    Future<int> centre({bool crownOnly = false}) async {
      final before = sim.toJson();
      final p = scene.worldToScreen(tile);
      final recorder = ui.PictureRecorder();
      scene.render(ui.Canvas(recorder)..translate(8 - p.dx, 44 - p.dy));
      final picture = recorder.endRecording();
      final hash = await tester.runAsync(() async {
        // The green or red placement diamond extends into the lower half
        // of an existing wall. Compare only its crown for adjacent previews.
        final image = await picture.toImage(16, crownOnly ? 20 : 44);
        final pixels = await image.toByteData();
        image.dispose();
        return Object.hashAll(pixels!.buffer.asUint32List());
      });
      picture.dispose();
      expect(sim.toJson(), before);
      return hash!;
    }

    final post = Structure('wall', -3, 0, 260);
    final left = Structure('wall', -4, 0, 260);
    final right = Structure('wall', -3, -1, 260);
    sim.structures.addAll([post, left]);
    for (final level in [1, 3, 5]) {
      post.level = level;
      final end = await centre();
      sim.structures.add(right);
      final corner = await centre();
      expect(corner, isNot(end), reason: 'Esquina de nivel $level');
      sim.structures.add(Structure('wall', -2, 0, 260));
      final tee = await centre();
      sim.structures.add(Structure('wall', -3, 1, 260));
      final cross = await centre();
      expect({end, corner, tee, cross}, hasLength(4));
      sim.structures.removeLast();
      expect(await centre(), tee);
      sim.structures.removeLast();
      expect(await centre(), corner);
      right.hp = 0;
      expect(await centre(), end);
      right.hp = 260;
      sim.structures.removeLast();
      sim.structures.add(Structure('gate', -3, -1, 220));
      expect(await centre(), corner);
      sim.structures.removeLast();
    }
    expect(
      scene.targetPoint(scene.worldToScreen(tile).translate(0, -15)),
      tile,
    );

    // A valid preview also bends the existing neighbour, without charging
    // for the corner. An unaffordable proposal must leave it straight.
    scene.preview = 'wall';
    final straight = await centre(crownOnly: true);
    const branch = Offset(-3, -1);
    expect(sim.buildIssue('wall', -3, -1), isNull);
    scene.pending = branch;
    final preview = await centre(crownOnly: true);
    expect(preview, isNot(straight));
    final wood = sim.resources['wood']!;
    sim.resources['wood'] = 0;
    expect(sim.buildIssue('wall', -3, -1), isNotNull);
    expect(await centre(crownOnly: true), straight);
    sim.resources['wood'] = wood;
    scene.pending = null;
    expect(await centre(crownOnly: true), straight);
    sim.structures.add(right);
    expect(await centre(crownOnly: true), preview);
    sim.structures.removeLast();

    // Previewing a move from the adjacent tile must not link the ghost to
    // the wall's old position. Cancelling the move restores the preview.
    sim.structures.remove(post);
    expect(sim.buildIssue('wall', -3, 0), isNull);
    scene.pending = tile;
    final end = await centre();
    sim.structures.add(right);
    final corner = await centre();
    expect(corner, isNot(end));
    expect(sim.canRelocate(right, -3, 0), isTrue);
    scene.relocating = right;
    expect(await centre(), end);
    scene.relocating = null;
    expect(await centre(), corner);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
