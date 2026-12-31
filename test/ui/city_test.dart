import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/game/simulation.dart';
import 'package:last_altar/ui/hud_kit.dart';
import 'package:last_altar/ui/settlement.dart';
import 'package:material_ui/material_ui.dart' hide Simulation;

Simulation _camp() {
  final s = Simulation(seed: 417, difficulty: 'Héroe')..day = 6;
  s.resources.updateAll((_, _) => 100);
  const people = [Settler.doros, Settler.irene];
  s.extra['folk'] = <String, dynamic>{
    for (final who in people) who.name: <String, dynamic>{},
  };
  s.structures.addAll([
    Structure('house', 2, 1, 140),
    Structure('wall', 2, 0, 140),
    Structure('mine', -2, 0, 140),
  ]);
  for (final who in people) {
    expect(s.welcome(who), isTrue);
  }
  expect(s.setWork(Settler.doros, s.structures.last), isTrue);
  expect(s.cityReady, isTrue);
  return s;
}

Future<void> _open(
  WidgetTester t,
  Simulation sim, {
  Size size = const Size(568, 320),
  Structure? post,
}) async {
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = size;
  if (size.width >= 800) {
    t.view.padding = const FakeViewPadding(left: 50, right: 50, bottom: 19);
  }
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SettlementPanel(sim: sim, initialPost: post, close: () {}),
      ),
    ),
  );
  await _tap(t, 'Progreso');
}

Future<void> _tap(WidgetTester t, String label) async {
  final target = find.text(label);
  await t.ensureVisible(target);
  await t.pumpAndSettle();
  await t.tap(target);
  await t.pumpAndSettle();
  expect(t.takeException(), isNull);
}

bool _enabled(WidgetTester t, String label) =>
    t
        .widget<HudAction>(
          find.byWidgetPredicate((w) => w is HudAction && w.label == label),
        )
        .tap !=
    null;

void main() {
  testWidgets(
    'La ruta del altar entra en Progreso y permite volver al refugio',
    (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(568, 320);
      addTearDown(t.view.reset);
      final s = _camp();
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SettlementPanel(sim: s, initialGrowth: true, close: () {}),
          ),
        ),
      );
      expect(find.text('Metas'), findsOneWidget);
      await _tap(t, 'Servicios');
      expect(find.text('Camino al reino'), findsOneWidget);
      expect(find.text('Reino'), findsOneWidget);
      await t.tap(find.byTooltip('Volver al refugio'));
      await t.pumpAndSettle();
      expect(find.text('Refugio'), findsOneWidget);
      expect(
        t
            .widget<HudAction>(find.widgetWithText(HudAction, 'Progreso'))
            .emphasis,
        isTrue,
      );
      expect(t.takeException(), isNull);
    },
  );

  for (final size in [const Size(568, 320), const Size(852, 393)]) {
    testWidgets(
      'En $size se comparan mejoras, se confirma una y se vuelve a la mina',
      (t) async {
        final s = _camp();
        final pantry = s.pantrySpace;
        await _open(t, s, size: size, post: s.structures.last);
        expect(find.text('Campamento'), findsOneWidget);
        expect(find.text('Requisitos · 4/4'), findsOneWidget);
        expect(_enabled(t, 'Mejorar a Aldea'), isFalse);
        await _tap(t, 'Baluartes');
        await _tap(t, 'Mejorar a Aldea');
        expect(find.textContaining('dura toda la campaña'), findsOneWidget);
        await _tap(t, 'Cancelar');
        expect(s.cityChoices, isEmpty);
        await _tap(t, 'Talleres');
        await _tap(t, 'Mejorar a Aldea');
        await _tap(t, 'Confirmar');
        expect(s.cityRank, CityRank.village);
        expect(find.text('Nuevo rango · Aldea'), findsOneWidget);
        expect(find.text('Talleres ×1'), findsOneWidget);
        expect(s.pantrySpace, pantry + 2);
        await _tap(t, 'Metas');
        expect(find.text('Próximo rango · Fuerte'), findsOneWidget);
        await _tap(t, 'Jefes derrotados');
        expect(find.textContaining('El primero llega'), findsOneWidget);
        await t.tap(find.byTooltip('Volver al refugio'));
        await t.pumpAndSettle();
        expect(find.text('Aldea'), findsOneWidget);
        expect(find.textContaining('Mina · Nv.'), findsOneWidget);
        expect(s.workplace(Settler.doros), s.structures.last);
        expect(t.takeException(), isNull);
      },
    );
  }
  testWidgets('Las metas indican el siguiente paso sin regalar rangos', (
    t,
  ) async {
    final s = Simulation(seed: 417, difficulty: 'Héroe')..day = 151;
    await _open(t, s);
    expect(find.textContaining('Construye o mejora casas'), findsOneWidget);
    await _tap(t, 'Oficios productivos');
    expect(find.textContaining('Dos minas'), findsOneWidget);
    await _tap(t, 'Baluartes');
    expect(_enabled(t, 'Mejorar a Aldea'), isFalse);
    await _tap(t, 'Servicios');
    expect(find.textContaining('primer servicio'), findsOneWidget);
    expect(s.cityRank, CityRank.camp);
  });
  testWidgets('De noche se puede consultar, sin ascender', (t) async {
    final s = _camp()..night = true;
    await _open(t, s);
    await _tap(t, 'Baluartes');
    expect(_enabled(t, 'Mejorar a Aldea'), isFalse);
    expect(find.textContaining('Solo puedes ascender'), findsOneWidget);
    expect(s.cityChoices, isEmpty);
  });
  testWidgets('Un puesto perdido abre recuperación y conserva el beneficio', (
    t,
  ) async {
    final s = _camp();
    expect(s.advanceCity(CityRank.village, CityPolicy.bastions), isTrue);
    s.structures.last.wear = 1;
    await _open(t, s);
    expect(find.text('Recupera los servicios'), findsOneWidget);
    expect(find.textContaining('Repara el edificio'), findsOneWidget);
    expect(find.textContaining('Baluartes ×1'), findsOneWidget);
    expect(s.cityRank, CityRank.village);
  });
  testWidgets(
    'El reino muestra obras y reparaciones, sin ofrecer más ascensos',
    (t) async {
      final s = _camp();
      s.extra['cityCharter'] = [
        for (int i = 0; i < 6; i++) CityPolicy.values[i % 2].name,
      ];
      await _open(t, s);
      expect(find.text('Rango máximo'), findsOneWidget);
      expect(find.text('Metas'), findsNothing);
      expect(find.text('Baluartes ×3'), findsOneWidget);
      expect(find.text('Talleres ×3'), findsOneWidget);
      await t.ensureVisible(find.textContaining('El reino sigue en pie'));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    },
  );
}
