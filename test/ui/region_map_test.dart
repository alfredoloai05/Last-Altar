import 'dart:ui' as ui;

import 'package:flame/game.dart' show GameWidget, Vector2;
import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/game/simulation.dart';
import 'package:last_altar/render/scene.dart';
import 'package:last_altar/ui/explore.dart';
import 'package:material_ui/material_ui.dart' hide Simulation;

void main() {
  testWidgets(
    'El mapa centra la memoria sin mover al héroe en pantalla pequeña',
    (t) async {
      t.view.physicalSize = const Size(568, 320);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final s = Simulation(seed: 417, difficulty: 'Héroe')
        ..day = 6
        ..phaseLeft = 196
        ..x = 36
        ..y = 21;
      s.target(s.x, s.y);
      s.step(.08);
      s.choose(0);
      s.move(1, 0);
      s.step(.7);
      s.move(0, 0);
      final snapshot = s.toJson();
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ExplorePanel(sim: s, pets: false, close: () {}),
          ),
        ),
      );
      final season = find.text('Verano · 1/5');
      await t.ensureVisible(season);
      await t.tap(season);
      await t.pump();
      final entry = find.text('Día 6 · Faro restaurado');
      await t.ensureVisible(entry);
      await t.pump();
      await t.tap(entry);
      await t.pump();
      expect(find.text('Faro encendido  ·  36, 21'), findsOneWidget);
      expect(s.toJson(), snapshot);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'Incendio, aldea, caminante y faro se pintan sin avanzar la campaña',
    (t) async {
      final s = Simulation(seed: 417, difficulty: 'Héroe')
        ..day = 6
        ..phaseLeft = 196;
      final scene = AltarScene(s);
      await t.runAsync(scene.loadScenery);
      await t.pumpWidget(GameWidget(game: scene));
      await t.pump();
      scene.pauseEngine();
      scene.onGameResize(Vector2(568, 320));
      for (final (x, y) in [(18, 17), (-21, 0), (36, 21)]) {
        s.x = x.toDouble();
        s.y = y.toDouble();
        s.target(s.x, s.y);
        s.step(.08);
        if (x == 36) s.choose(0);
        for (final reduced in [false, true]) {
          scene.reduceMotion = reduced;
          final snapshot = s.toJson();
          final recorder = ui.PictureRecorder();
          scene.render(ui.Canvas(recorder));
          recorder.endRecording().dispose();
          expect(s.toJson(), snapshot);
        }
        if (s.choices.isNotEmpty) s.choose(2);
      }
      await t.pumpWidget(const SizedBox.shrink());
    },
  );
}
