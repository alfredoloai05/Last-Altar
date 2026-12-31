import 'dart:ui' as ui;

import 'package:flame/game.dart' show GameWidget, Vector2;
import 'package:flutter/widgets.dart' hide Simulation;
import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/game/simulation.dart';
import 'package:last_altar/render/scene.dart';

void main() {
  testWidgets('El arma identifica el rol y el toque sigue a la patrulla', (
    tester,
  ) async {
    const who = Settler.doros;
    final s = Simulation(seed: 417, difficulty: 'Héroe')
      ..day = 6
      ..extra['particles'] = false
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
    s.step(.05);
    final scene = AltarScene(s);
    await tester.runAsync(scene.loadScenery);
    await tester.pumpWidget(GameWidget(game: scene));
    await tester.pump();
    scene.pauseEngine();
    scene.onGameResize(Vector2(640, 320));

    Future<int?> render() async {
      final before = s.toJson();
      final recorder = ui.PictureRecorder();
      scene.render(ui.Canvas(recorder));
      final picture = recorder.endRecording();
      final hash = await tester.runAsync(() async {
        final frame = await picture.toImage(640, 320);
        final bytes = await frame.toByteData();
        frame.dispose();
        return Object.hashAll(bytes!.buffer.asUint32List());
      });
      picture.dispose();
      expect(s.toJson(), before);
      return hash;
    }

    final atPost =
        scene.worldToScreen(const Offset(-2, 0)) -
        Offset(scene.tileWidth * .56, 0);
    final roles = <int?>{};
    for (final role in GuardRole.values) {
      expect(s.organizeGuard(who, role: role, squad: 1), isTrue);
      roles.add(await render());
      expect(scene.residentAt(atPost), who);
    }
    expect(roles, hasLength(3));
    expect(guardMarkers(s), isEmpty);
    s.skipDay();
    expect(guardMarkers(s).single, (x: -2.0, y: 0.0, atRisk: false));
    expect(s.commandSquad(1, GuardOrder.patrol, gate: (-4, 0)), isTrue);
    s.step(.4);
    final guard = s.guardPosition(who)!;
    expect(guardMarkers(s).single, (x: guard.x, y: guard.y, atRisk: false));
    for (final zoom in [.8, 1.25]) {
      scene.zoom = zoom;
      await render();
      final pos = scene.worldToScreen(Offset(guard.x, guard.y));
      final tap = pos.translate(0, -scene.tileWidth * .2);
      expect(scene.residentAt(tap), who);
      final old =
          scene.worldToScreen(const Offset(-2, 0)) -
          Offset(scene.tileWidth * .56, 0);
      expect(scene.residentAt(old), isNull);
      scene.preview = 'wall';
      await render();
      expect(scene.residentAt(tap), isNull);
      scene.preview = null;
    }
    // A wounded guard is sheltered but remains off the field until the
    // player explicitly assumes the risk of a second deployment.
    s.units.add(Unit('archer', guard.x, guard.y, 1000, rank: 1000));
    s.step(.05);
    expect(s.guardWounded(who), isTrue);
    expect(guardMarkers(s), isEmpty);
    final retired = await render();
    final tap = scene.worldToScreen(Offset(guard.x, guard.y));
    expect(scene.residentAt(tap), isNull);
    expect(s.returnWounded(who), isTrue);
    expect(guardMarkers(s).single.atRisk, isTrue);
    expect(await render(), isNot(retired));
    expect(s.withdrawWounded(who), isTrue);
    expect(guardMarkers(s), isEmpty);
    expect(await render(), retired);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
