import 'dart:ui' as ui;

import 'package:flame/game.dart' show GameWidget, Vector2;
import 'package:flutter/widgets.dart' hide Simulation;
import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/game/simulation.dart';
import 'package:last_altar/render/scene.dart';

void main() {
  testWidgets(
    'El zoom conserva las coordenadas y la construcción usa el suelo',
    (tester) async {
      final sim = Simulation(seed: 123, difficulty: 'Héroe');
      final game = AltarScene(sim);
      await tester.pumpWidget(GameWidget(game: game));
      await tester.pump();
      for (final zoom in [.7, 1.0, 1.45, 2.3]) {
        game.zoom = zoom;
        for (final world in [
          Offset.zero,
          const Offset(-3.6, 2.26),
          const Offset(1.2, -1.63),
        ]) {
          final roundTrip = game.worldPoint(game.worldToScreen(world));
          expect((roundTrip - world).distance, lessThan(1e-8));
        }
      }
      game.zoom = 1;
      draw(game);
      const tree = Offset(1, 4);
      final crown = game.worldToScreen(tree) - Offset(0, game.tileWidth * .34);
      expect(game.targetPoint(crown), tree);
      expect(game.worldPoint(crown), isNot(tree));
      game.preview = 'archer';
      game.pending = const Offset(2, 1);
      draw(game);
      expect(sim.structures.length, 1);
      expect(sim.elapsed, 0);
    },
  );

  testWidgets(
    'Todos los biomas, variantes y efectos funcionan sin modificar la campaña',
    (tester) async {
      final sim = Simulation(seed: 504, difficulty: 'Héroe');
      final game = AltarScene(sim);
      await tester.pumpWidget(GameWidget(game: game));
      await tester.pump();
      var i = 0;
      for (final kind in Unit.names.keys) {
        final boss = const {
          'titan',
          'hades',
          'medusa',
          'hydra',
          'minotaur',
        }.contains(kind);
        sim.units.add(
          Unit(
            kind,
            (i % 6 - 2).toDouble(),
            (i ~/ 6 - 1).toDouble(),
            100,
            friendly: i < 5,
            boss: boss,
          )..hp = boss ? 10 : 80,
        );
        i++;
      }
      i = 0;
      for (final kind in [
        'wall',
        'gate',
        'archer',
        'divine',
        'poison',
        'void',
        'catapult',
        'bomb',
        'gas',
        'spikes',
        'frost',
        'quarry',
        'garden',
        'mine',
        'sawmill',
      ]) {
        sim.structures.add(
          Structure(kind, i % 4 + 1, i ~/ 4 - 4, 200)..level = 5,
        );
        i++;
      }
      for (final kind in [
        'arrow',
        'hit',
        'fire',
        'ice',
        'poison',
        'warn',
        'heal',
        'void',
        'divine',
      ]) {
        sim.shots.add(Shot(kind, 1, 1, 0, 0));
      }
      for (final a in [-100, -25, 0, 50, 100]) {
        sim.night = a < 0;
        sim.affinity = a;
        sim.guard = a > 0 ? 1 : 0;
        sim.mounted = a == 100;
        game.update(.08);
        draw(game);
      }
      sim.inDungeon = true;
      draw(game);
      expect(sim.elapsed, 0);
      expect(sim.shots.length, 9);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Retratos del héroe y de sus compañeros', (tester) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Row(
          children: [
            const SizedBox.square(
              dimension: 160,
              child: HeroPortrait(
                appearance: {
                  'skin': 4,
                  'hair': 3,
                  'face': 1,
                  'gender': 1,
                  'weapon': 'Lanza',
                },
                affinity: 100,
              ),
            ),
            SizedBox.square(dimension: 48, child: petPortrait('wolf', -100)),
          ],
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 350));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}

void draw(AltarScene game) {
  game.onGameResize(Vector2(840, 400));
  final recorder = ui.PictureRecorder();
  game.render(ui.Canvas(recorder));
  recorder.endRecording().dispose();
}
