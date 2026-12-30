import 'dart:ui' as ui;

import 'package:flame/game.dart' show GameWidget, Vector2;
import 'package:flutter/widgets.dart' hide Simulation;
import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/game/simulation.dart';
import 'package:last_altar/render/scene.dart';

void main() {
  testWidgets(
    'Un golpe manual tiene poses propias y los disparos ajenos no mueven al héroe',
    (tester) async {
      final sim = Simulation(seed: 800, difficulty: 'Héroe')
        ..extra['weapon'] = 'Espada'
        ..extra['particles'] = false;
      final game = AltarScene(sim);
      await tester.runAsync(game.loadScenery);
      await tester.pumpWidget(GameWidget(game: game));
      await tester.pump();
      game.onGameResize(Vector2(320, 200));
      Future<int?> frame() async {
        final before = sim.toJson();
        final recorder = ui.PictureRecorder();
        game.render(ui.Canvas(recorder));
        final picture = recorder.endRecording();
        final hash = await tester.runAsync(() async {
          final image = await picture.toImage(320, 200);
          final bytes = await image.toByteData();
          image.dispose();
          return Object.hashAll(bytes!.buffer.asUint32List());
        });
        picture.dispose();
        expect(sim.toJson(), before);
        return hash;
      }

      final idle = await frame();
      // An arrow from a companion at the hero's feet is already off screen.
      sim.shots.add(Shot('arrow', sim.x, sim.y, 20, -20, .3)..life = .18);
      expect(await frame(), idle);
      sim.shots.clear();
      sim.attack();
      final frames = <int?>{idle, await frame()};
      for (int i = 0; i < 3; i++) {
        sim.step(.07);
        frames.add(await frame());
      }
      expect(frames, hasLength(5));
      sim.step(.5);
      expect(await frame(), idle);

      // At (0, 3) the skeleton is behind the tree at (1, 4), outside
      // melee range. Only the first targeting hint fades the canopy here.
      final foe = Unit('skeleton', 0, 3, 100);
      sim.units.add(foe);
      expect(sim.combatLesson, CombatLesson.mark);
      expect(sim.attackTarget, isNull);
      final visible = await frame();
      sim.setOutingHidden(true);
      expect(await frame(), isNot(visible));
      sim.setOutingHidden(false);
      expect(await frame(), visible);
      expect(game.enemyAt(game.worldToScreen(const Offset(0, 3))), same(foe));
      sim.units.clear();
      expect(await frame(), idle);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'Los aspectos cambian el dibujo y conservan las reglas de juego',
    (tester) async {
      final sim = Simulation(seed: 5, difficulty: 'Héroe')..affinity = -75;
      sim.extra['weapon'] = 'Espada y escudo';
      sim.structures.add(Structure('archer', 2, -2, 120)..level = 4);
      final game = AltarScene(sim);
      await tester.runAsync(game.loadScenery);
      await tester.pumpWidget(GameWidget(game: game));
      await tester.pump();
      game.onGameResize(Vector2(600, 320));
      final before = sim.toJson();
      Future<int?> capture(int outfit, int style) async {
        sim.extra['outfit'] = outfit;
        sim.extra['style'] = style;
        final recorder = ui.PictureRecorder();
        game.render(ui.Canvas(recorder));
        final pic = recorder.endRecording();
        final value = await tester.runAsync(() async {
          final bitmap = await pic.toImage(600, 320);
          final pixels = await bitmap.toByteData();
          bitmap.dispose();
          return Object.hashAll(pixels!.buffer.asUint32List());
        });
        pic.dispose();
        return value;
      }

      final original = await capture(0, 0);
      final variants = {
        original,
        await capture(1, 0),
        await capture(2, 0),
        await capture(0, 1),
        await capture(0, 2),
      };
      expect(variants.length, 5);
      expect(await capture(0, 0), original);
      sim.extra.remove('outfit');
      sim.extra.remove('style');
      expect(sim.toJson(), before);
      await tester.pumpWidget(
        Row(
          textDirection: TextDirection.ltr,
          children: [
            for (final style in [0, 1, 2])
              SizedBox.square(
                dimension: 64,
                child: fortressPortrait(style, sim.affinity),
              ),
          ],
        ),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'El zoom conserva las coordenadas y la construcción usa el suelo',
    (tester) async {
      final sim = Simulation(seed: 123, difficulty: 'Héroe');
      final game = AltarScene(sim);
      await tester.runAsync(game.loadScenery);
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
      await tester.runAsync(game.loadScenery);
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
