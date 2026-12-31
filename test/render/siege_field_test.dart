import 'dart:ui' as ui;
import 'package:flame/game.dart' show GameWidget, Vector2;
import 'package:flutter/widgets.dart' hide Simulation;
import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/game/simulation.dart';
import 'package:last_altar/render/scene.dart';

void main() {
  testWidgets(
    'El aviso y el terreno sobreviven al guardado sin movimiento ni partículas',
    (t) async {
      final s = Simulation(seed: 417, difficulty: 'Héroe')
        ..extra['particles'] = false
        ..units.add(Unit('poseidon', 4, 0, 2000, boss: true)..special = 0)
        ..step(.45);
      final restored = Simulation.fromJson(s.toJson());
      final game = AltarScene(restored)..reduceMotion = true;
      await t.runAsync(game.loadScenery);
      await t.pumpWidget(GameWidget(game: game));
      await t.pump();
      game.pauseEngine();
      game.onGameResize(Vector2(480, 260));
      Future<int?> frame() async {
        final before = restored.toJson();
        final recorder = ui.PictureRecorder();
        game.render(Canvas(recorder));
        final picture = recorder.endRecording();
        final hash = await t.runAsync(() async {
          final image = await picture.toImage(480, 260);
          final data = await image.toByteData();
          image.dispose();
          return Object.hashAll(data!.buffer.asUint32List());
        });
        picture.dispose();
        expect(restored.toJson(), before);
        return hash;
      }

      final warning = await frame();
      final shot = restored.shots.removeLast();
      expect(shot.type, 'warn');
      expect(shot.source, isNull);
      expect(await frame(), isNot(warning));
      restored.shots.add(shot);
      restored.step(1.68);
      final boss = restored.siegeField!;
      final water = await frame();
      boss.siege!.field = 0;
      expect(await frame(), isNot(water));
      // The thunder avatar uses a different, square sheet.
      boss.type = 'zeus';
      boss.special = 0;
      restored.step(.1);
      expect(await frame(), isNot(water));
      await t.pumpWidget(const SizedBox.shrink());
    },
  );
}
