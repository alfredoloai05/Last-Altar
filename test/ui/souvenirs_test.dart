import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Simulation;
import 'package:last_altar/data/souvenirs.dart';
import 'package:last_altar/game/simulation.dart';
import 'package:last_altar/render/scene.dart';
import 'package:last_altar/ui/challenge.dart';
import 'package:last_altar/ui/chronicle_view.dart';
import 'package:last_altar/ui/menu.dart';

void main() {
  test('La cámara respeta la niebla y recupera la vista de construcción', () {
    final s = Simulation(seed: 417, difficulty: 'Caos');
    final scene = AltarScene(s)
      ..pauseEngine()
      ..zoom = 1.2
      ..preview = 'wall'
      ..focusBuild(const Offset(3, 1));
    final before = s.toJson();
    scene.openCamera();
    expect(scene.preview, isNull);
    scene.framePhoto(Offset.zero, 1.7);
    expect(scene.viewFocus, Offset.zero);
    scene.framePhoto(const Offset(500, -399), 2);
    expect(scene.viewFocus, Offset.zero);
    expect(scene.zoom, 1.7);
    scene.closeCamera();
    expect(scene.preview, 'wall');
    expect(scene.zoom, 1.2);
    expect(scene.viewFocus, const Offset(3, 1));
    expect(s.toJson(), before);
  });

  testWidgets(
    'La ficha vertical oculta nombres, conserva el reto y permite cambiar de composición',
    (t) async {
      final game = Simulation(seed: 240425, difficulty: 'Aprendiz')
        ..extra['name'] = 'PRIVADO'
        ..day = 101;
      final run = game.chronicle;
      for (int i = 0; i < 3; i++) {
        await t.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Center(
                child: FittedBox(child: ChronicleCard(run, design: i)),
              ),
            ),
          ),
        );
        expect(find.textContaining('PRIVADO'), findsNothing);
        expect(
          find.textContaining(AltarChallenge.fromRun(run).code),
          findsOneWidget,
        );
        expect(t.getSize(find.byType(ChronicleCard)), const Size(360, 640));
        expect(t.takeException(), isNull);
      }
    },
  );

  testWidgets('Un código compatible en un espacio libre arranca desde cero', (
    t,
  ) async {
    final original = Simulation(seed: 918, difficulty: 'Pesadilla')..day = 47;
    Simulation? result;
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: OpenChallenge(2, () {}, (s) => result = s)),
      ),
    );
    await t.enterText(find.byType(TextField), 'LA1-5-C-AA');
    await t.pump();
    expect(find.textContaining('Revisa el código'), findsOneWidget);
    await t.enterText(
      find.byType(TextField),
      AltarChallenge.fromGame(original).code,
    );
    await t.pump();
    await t.tap(find.text('Comenzar reto'));
    await t.pump();
    expect(result?.seed, 918);
    expect(result?.day, 1);
    expect(result?.difficulty, 'Pesadilla');
    expect(t.takeException(), isNull);
  });

  testWidgets(
    'Los ajustes caben en el teléfono con texto ampliado y área segura',
    (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(568, 320);
      addTearDown(t.view.reset);
      final settings = <String, dynamic>{};
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MediaQuery(
              data: const MediaQueryData(
                padding: EdgeInsets.fromLTRB(38, 0, 38, 12),
                size: Size(568, 320),
                highContrast: true,
                textScaler: TextScaler.linear(1.1),
              ),
              child: Settings(
                settings,
                (key, value) => settings[key] = value,
                () {},
              ),
            ),
          ),
        ),
      );
      expect(find.text('Repetición local'), findsOneWidget);
      expect(find.byType(Slider), findsNWidgets(3));
      expect(t.takeException(), isNull);
    },
  );

  testWidgets('Los últimos instantes son opcionales y se borran al salir', (
    t,
  ) async {
    final key = GlobalKey();
    final moments = LastMoments();
    await t.pumpWidget(
      Center(
        child: RepaintBoundary(
          key: key,
          child: const SizedBox(
            width: 160,
            height: 80,
            child: ColoredBox(color: Colors.amber),
          ),
        ),
      ),
    );
    for (int i = 0; i < 28; i++) {
      moments.sample(key, .25);
      t.binding.scheduleFrame();
      await t.pump(const Duration(milliseconds: 250));
    }
    final copies = moments.snapshot();
    expect(moments.available, isTrue);
    expect(copies.length, LastMoments.limit);
    expect(copies.first.width, 416);
    moments.clear();
    expect(moments.available, isFalse);
    for (final frame in copies) {
      frame.dispose();
    }
  });

  testWidgets(
    'El PNG de la crónica sale a 1080 × 1920 y la cancelación vuelve al juego',
    (t) async {
      final key = GlobalKey();
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: FittedBox(
                child: RepaintBoundary(
                  key: key,
                  child: ChronicleCard(
                    Simulation(seed: 22, difficulty: 'Héroe').chronicle,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      for (int i = 0; i < 4; i++) {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 40)),
        );
        await t.pump(const Duration(milliseconds: 50));
      }
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      bool called = false;
      messenger.setMockMethodCallHandler(Souvenirs.channel, (call) async {
        final args = call.arguments as Map;
        final bytes = ByteData.sublistView(args['bytes'] as Uint8List);
        expect(call.method, 'savePng');
        expect(args['portrait'], true);
        expect(bytes.getUint32(16), 1080);
        expect(bytes.getUint32(20), 1920);
        called = true;
        return false;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(Souvenirs.channel, null),
      );
      expect(
        await t.runAsync(() => Souvenirs.export(key, portrait: true)),
        false,
      );
      expect(called, isTrue);
    },
  );
}
