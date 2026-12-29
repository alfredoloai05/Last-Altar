import 'dart:ui' as ui;

import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/domain/workshop.dart' show classes;
import 'package:last_altar/render/scene.dart' show HeroPortrait, HeroBadge;

void main() {
  testWidgets(
    'Cada rasgo, aspecto, arma y grado de afinidad actualiza el retrato sin recortes',
    (tester) async {
      final key = GlobalKey();
      const base = {
        'gender': 0,
        'skin': 1,
        'hair': 0,
        'face': 0,
        'outfit': 0,
        'weapon': 'Puños',
      };

      // Reuse one portrait and freeze the animation so only the selected
      // feature can account for a difference in the rendered pixels.
      Future<String> capture(Map<String, dynamic> look, int affinity) async {
        final before = Map.of(look);
        await tester.pumpWidget(
          Center(
            child: RepaintBoundary(
              key: key,
              child: SizedBox(
                width: 124,
                height: 120,
                child: HeroPortrait(appearance: look, affinity: affinity),
              ),
            ),
          ),
        );
        final boundary =
            key.currentContext!.findRenderObject() as RenderRepaintBoundary;
        final data = await tester.runAsync(() async {
          final image = await boundary.toImage();
          try {
            return await image.toByteData(format: ui.ImageByteFormat.rawRgba);
          } finally {
            image.dispose();
          }
        });
        expect(look, before);
        final rgba = data!.buffer.asUint8List();
        final width = boundary.size.width.toInt();
        final height = boundary.size.height.toInt();
        var opaque = 0;
        for (var i = 0; i < width * height; i++) {
          final alpha = rgba[i * 4 + 3];
          if (alpha == 0) continue;
          final x = i % width, y = i ~/ width;
          if (x == 0 || x == width - 1 || y == 0 || y == height - 1) {
            fail(
              'El dibujo toca el borde en ($x, $y) con $look y afinidad $affinity',
            );
          }
          if (alpha == 255) opaque++;
        }
        expect(opaque, greaterThan(0), reason: 'El personaje debe ser visible');
        return String.fromCharCodes(rgba);
      }

      final initial = await capture({...base}, 0);
      final options = <String, Iterable<Object>>{
        'gender': [0, 1],
        'skin': [0, 1, 2, 3, 4],
        'hair': [0, 1, 2, 3],
        'face': [0, 1, 2, 3],
        'outfit': [0, 1, 2],
        'weapon': classes.take(10),
        'affinity': [-100, -75, -50, -25, 0, 25, 50, 75, 100],
      };
      for (final MapEntry(:key, :value) in options.entries) {
        final seen = <String, Object>{};
        for (final option in value) {
          final pixels = key == 'affinity'
              ? await capture({...base}, option as int)
              : await capture({...base, key: option}, 0);
          if (seen.containsKey(pixels)) {
            fail('Mismos píxeles para $key con ${seen[pixels]} y $option');
          }
          seen[pixels] = option;
        }
      }
      expect(await capture({...base}, 0) == initial, isTrue);
      Map<String, dynamic> armor(int rank, bool equipped) => {
        ...base,
        'bag': [
          {'id': 10, 'rank': rank, 'equipped': equipped},
        ],
      };
      expect(await capture(armor(5, false), 0) == initial, isTrue);
      final cuirasses = <String>{initial};
      for (var rank = 0; rank < 6; rank++) {
        cuirasses.add(await capture(armor(rank, true), 0));
      }
      expect(cuirasses.length, 7);

      // The wings and halo have the largest footprint. Check their full
      // idle cycle as well as the static frames compared above.
      for (final affinity in [-100, 100]) {
        final look = {...base, 'gender': 1, 'hair': 3, 'weapon': 'Lanza'};
        final frames = <String>{};
        for (var i = 0; i < 8; i++) {
          frames.add(await capture(look, affinity));
          await tester.pump(const Duration(milliseconds: 200));
        }
        expect(
          frames.length,
          greaterThan(1),
          reason: 'Falta animación en $affinity',
        );
      }
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'El indicador de vida conserva los rasgos y deja espacio para las coronas',
    (tester) async {
      Future<String> paint(int hair, int affinity) async {
        final recorder = ui.PictureRecorder();
        const size = Size.square(42);
        HeroBadge({
          'gender': 1,
          'hair': hair,
          'outfit': 1,
        }, affinity).paint(ui.Canvas(recorder), size);
        final picture = recorder.endRecording();
        final bytes = await tester.runAsync(() async {
          final image = await picture.toImage(42, 42);
          final raw = await image.toByteData();
          image.dispose();
          return raw!.buffer.asUint8List();
        });
        picture.dispose();
        for (var x = 0; x < 42; x++) {
          expect(
            bytes![x * 4 + 3],
            0,
            reason: 'La coronilla toca el borde del retrato',
          );
        }
        return String.fromCharCodes(bytes!);
      }

      final variants = <String>{};
      for (final a in [-100, 0, 100]) {
        for (var h = 0; h < 4; h++) {
          variants.add(await paint(h, a));
        }
      }
      expect(variants.length, 12);
    },
  );
}
