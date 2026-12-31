import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/game/simulation.dart';
import 'package:last_altar/ui/city.dart';
import 'package:material_ui/material_ui.dart' hide Simulation;

Simulation _settlement({bool fort = true}) {
  final s = Simulation(seed: 417, difficulty: 'Héroe')..day = 7;
  s.resources.updateAll((_, _) => 500);
  const people = [Settler.doros, Settler.irene, Settler.alexis, Settler.nera];
  s.extra['folk'] = <String, dynamic>{
    for (final who in people) who.name: <String, dynamic>{},
  };
  expect(s.build('house', -2, 2), isTrue);
  expect(s.welcome(Settler.doros), isTrue);
  expect(s.welcome(Settler.irene), isTrue);
  expect(s.build('mine', -3, 0), isTrue);
  expect(s.setWork(Settler.doros, s.structures.last), isTrue);
  expect(s.build('wall', 0, -4), isTrue);
  expect(s.advanceCity(CityRank.village, CityPolicy.workshops), isTrue);
  if (!fort) return s;
  s.day = 8;
  expect(s.build('house', 1, 3), isTrue);
  expect(s.welcome(Settler.alexis), isTrue);
  expect(s.welcome(Settler.nera), isTrue);
  expect(s.build('farm', -3, 2), isTrue);
  expect(s.setWork(Settler.irene, s.structures.last), isTrue);
  expect(s.build('barracks', -3, -2), isTrue);
  expect(s.setWork(Settler.alexis, s.structures.last), isTrue);
  expect(s.build('wall', 1, -4), isTrue);
  expect(s.build('gate', 2, -4), isTrue);
  s.bosses = 1;
  expect(s.advanceCity(CityRank.fort, CityPolicy.bastions), isTrue);
  return s;
}

Future<void> _tap(WidgetTester t, Finder target) async {
  await t.ensureVisible(target);
  await t.pumpAndSettle();
  await t.tap(target);
  await t.pumpAndSettle();
  expect(t.takeException(), isNull);
}

Future<void> _services(WidgetTester t, Simulation s, Size size) async {
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = size;
  if (size.width >= 800) {
    t.view.padding = const FakeViewPadding(left: 50, right: 50, bottom: 19);
  }
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SafeArea(
          minimum: const EdgeInsets.all(6),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: CityPanel(sim: s, close: () => fail('Se cerró Progreso')),
          ),
        ),
      ),
    ),
  );
  await _tap(t, find.text('Servicios'));
  expect(find.text('Camino al reino'), findsOneWidget);
}

void _expectView(CityRank rank, int day, CityPolicy policy) {
  expect(find.text('Memoria del altar'), findsOneWidget);
  expect(find.text(rank.label), findsOneWidget);
  expect(find.text('Día $day'), findsOneWidget);
  expect(find.text(policy.label), findsOneWidget);
}

void main() {
  const small = Size(568, 320);
  for (final size in [small, const Size(852, 393)]) {
    testWidgets(
      'Recorrer los ascensos no cambia el reloj ni la campaña en $size',
      (t) async {
        final game = _settlement();
        final before = jsonEncode(game.toJson());
        final clock = (game.day, game.phaseLeft, game.elapsed);
        await _services(t, game, size);
        await _tap(t, find.text('Ver recuerdos'));
        _expectView(CityRank.fort, 8, CityPolicy.bastions);
        await _tap(t, find.byTooltip('Ascenso anterior'));
        _expectView(CityRank.village, 7, CityPolicy.workshops);
        await t.pump(const Duration(seconds: 3));
        await _tap(t, find.byTooltip('Ascenso siguiente'));
        _expectView(CityRank.fort, 8, CityPolicy.bastions);
        await _tap(t, find.byTooltip('Comparar planos'));
        expect(find.text('Aldea  ·  Día 7'), findsOneWidget);
        expect(find.text('Fuerte  ·  Día 8'), findsOneWidget);
        // Neither arrow should replace the other plan with the fixed one.
        await _tap(t, find.byTooltip('Ascenso siguiente'));
        expect(find.text('Aldea  ·  Día 7'), findsOneWidget);
        await _tap(t, find.byTooltip('Ver un plano'));
        _expectView(CityRank.fort, 8, CityPolicy.bastions);
        await _tap(t, find.byTooltip('Volver a Servicios'));
        expect(find.text('Memoria del altar'), findsNothing);
        expect(find.text('Camino al reino'), findsOneWidget);
        expect(find.text('Ver recuerdos'), findsOneWidget);
        expect((game.day, game.phaseLeft, game.elapsed), clock);
        expect(jsonEncode(game.toJson()), before);
      },
    );
  }

  testWidgets('El primer recuerdo se puede abrir sin flechas de navegación', (
    t,
  ) async {
    await _services(t, _settlement(fort: false), small);
    await _tap(t, find.text('Ver recuerdos'));
    _expectView(CityRank.village, 7, CityPolicy.workshops);
    expect(find.byTooltip('Ascenso anterior'), findsNothing);
    expect(find.byTooltip('Ascenso siguiente'), findsNothing);
    await _tap(t, find.byTooltip('Volver a Servicios'));
  });

  testWidgets(
    'Un ascenso antiguo sin plano conserva el rango sin ofrecer recuerdos',
    (t) async {
      final s = _settlement(fort: false);
      s.extra.remove('cityViews');
      final old = Simulation.fromJson(jsonDecode(jsonEncode(s.toJson())));
      await _services(t, old, small);
      expect(find.text('Ver recuerdos'), findsNothing);
      expect(find.text('Talleres ×1'), findsOneWidget);
      expect(old.cityRank, CityRank.village);
      expect(old.cityMilestones, isEmpty);
    },
  );
}
