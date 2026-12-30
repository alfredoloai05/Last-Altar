import 'dart:ui' as ui;
import 'package:flame/game.dart' show GameWidget, Vector2;
import 'package:flutter/widgets.dart' hide Simulation;
import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/domain/workshop.dart';
import 'package:last_altar/game/simulation.dart';
import 'package:last_altar/render/scene.dart';

void main() {
  test('La sacudida respeta el contacto, el zoom y el modo construcción', () {
    final s = Simulation(seed: 42, difficulty: 'Héroe')
      ..extra['weapon'] = 'Martillo'
      ..units.add(Unit('golem', 2, 1, 900)..cd = 60);
    final scene = AltarScene(s);
    final hero = Offset(s.x, s.y);
    final center = scene.worldToScreen(hero);
    expect(s.attack(), isTrue);
    final blow = s.impacts.single;
    expect(blow.impulse, greaterThan(0));
    expect(scene.worldToScreen(hero), center);
    s.step(blow.delay + .02);
    final offset = scene.worldToScreen(hero) - center;
    expect(offset.distance, inExclusiveRange(0.0, 3.0));
    scene.zoom = 2;
    expect(scene.worldToScreen(hero), center + offset);
    expect((scene.worldPoint(center + offset) - hero).distance, lessThan(1e-6));
    scene.reduceMotion = true;
    expect(scene.worldToScreen(hero), center);
    scene.reduceMotion = false;
    scene.preview = 'wall';
    expect(scene.worldToScreen(hero), center);
    scene.preview = null;
    s.step(.2);
    expect(scene.worldToScreen(hero), center);
    expect(Simulation.fromJson(s.toJson()).impacts, isEmpty);
  });
  test(
    'Se puede marcar al titán por la cabeza sin capturar toques del suelo',
    () {
      final monster = Unit('titan', 2, 1, 900, boss: true);
      final s = Simulation(seed: 17, difficulty: 'Héroe')..units.add(monster);
      final scene = AltarScene(s);
      for (final zoom in [.85, 1.7]) {
        scene.zoom = zoom;
        final foot = scene.worldToScreen(Offset(monster.x, monster.y));
        final k = scene.tileWidth / 64;
        expect(scene.enemyAt(foot.translate(0, -125 * k)), monster);
        expect(scene.enemyAt(foot.translate(0, -160 * k)), isNull);
        expect(scene.enemyAt(foot.translate(0, 10 * k)), isNull);
      }
    },
  );
  test('La cifra de vulnerabilidad usa el daño real contra el núcleo', () {
    final monster = Unit('titan', 2, 1, 900, boss: true)..wind = .5;
    final s = Simulation(seed: 17, difficulty: 'Héroe')
      ..extra['weapon'] = 'Poder divino'
      ..units.add(monster);
    s.attack();
    final hit = s.impacts.single;
    expect(hit.exposed, isTrue);
    expect(hit.boss, isTrue);
    expect(hit.element, 'divine');
    expect(hit.damage, (monster.maxHp - monster.hp).round());
    expect(hit.delay, greaterThan(.1));
    final restored = Simulation.fromJson(s.toJson());
    expect(restored.impacts, isEmpty);
    expect(restored.units.single.hp, monster.hp);
  });
  testWidgets(
    'Las diez armas tienen fotogramas propios sin alterar la campaña',
    (tester) async {
      final s = Simulation(seed: 88, difficulty: 'Héroe');
      final scene = AltarScene(s);
      await tester.runAsync(scene.loadScenery);
      await tester.pumpWidget(GameWidget(game: scene));
      await tester.pump();
      scene.onGameResize(Vector2(420, 280));
      final frames = <int>{};
      for (final weapon in classes.take(10)) {
        final type = switch (weapon) {
          'Arco' => 'arrow',
          'Bastón' => 'fire',
          'Poder divino' => 'divine',
          'Hoja corrupta' => 'void',
          _ => 'hit',
        };
        final swing = HeroStrike(
          type,
          s.x,
          s.y,
          2,
          0,
          seconds: .3,
          weapon: weapon,
          combo: 3,
          critical: false,
        )..life = .18;
        s.shots
          ..clear()
          ..add(swing);
        final before = s.toJson();
        final recorder = ui.PictureRecorder();
        scene.render(ui.Canvas(recorder));
        final picture = recorder.endRecording();
        final hash = await tester.runAsync(() async {
          final image = await picture.toImage(420, 280);
          final data = await image.toByteData();
          image.dispose();
          return Object.hashAll(data!.buffer.asUint32List());
        });
        picture.dispose();
        expect(frames.add(hash!), isTrue, reason: weapon);
        expect(s.toJson(), before);
      }
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
