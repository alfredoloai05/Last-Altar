import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/game/simulation.dart';
import 'package:last_altar/ui/city.dart';
import 'package:material_ui/material_ui.dart' hide Simulation;

Future<void> _tap(WidgetTester t, String label) async {
  final text = find.text(label).first;
  await t.ensureVisible(text);
  await t.pumpAndSettle();
  await t.tap(text);
  await t.pumpAndSettle();
  expect(t.takeException(), isNull);
}

Future<void> _open(WidgetTester t, CityPanel panel, Size size) async {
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
          child: Padding(padding: const EdgeInsets.all(12), child: panel),
        ),
      ),
    ),
  );
  await _tap(t, 'Barrios');
}

void main() {
  testWidgets(
    'Al volver del mapa reabre el barrio elegido aunque haya otros avisos',
    (t) async {
      final s = Simulation(seed: 417, difficulty: 'Héroe');
      final wall = Structure('wall', 0, 4, 260);
      s.structures.addAll([Structure('mine', -3, 0, 140)..wear = 1, wall]);
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CityPanel(
              sim: s,
              close: () {},
              initialDistrict: District.of(wall),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('Muralla · Nv. 1'), findsOneWidget);
      await _tap(t, 'Cultivos');
      await _tap(t, 'Metas');
      await _tap(t, 'Barrios');
      expect(find.textContaining('Despensa'), findsOneWidget);
    },
  );
  for (final size in [const Size(568, 320), const Size(852, 393)]) {
    testWidgets(
      'Consulta los cinco barrios y abre el edificio correcto en $size',
      (t) async {
        final s = Simulation(seed: 417, difficulty: 'Héroe');
        final mine = Structure('mine', -3, 0, 150)..wear = 1;
        final gate = Structure('gate', 0, 3, 250)..hp = 30;
        s.structures.addAll([
          Structure('house', -1, -1, 140),
          mine,
          Structure('wall', 1, 3, 300),
          gate,
          Structure('farm', 3, -1, 140),
        ]);
        Structure? located, managed;
        Settler? picked;
        var trade = false;
        await _open(
          t,
          CityPanel(
            sim: s,
            close: () {},
            locate: (b) => located = b,
            manage: (post, who) {
              managed = post;
              picked = who;
            },
            trade: () => trade = true,
          ),
          size,
        );
        expect(find.text('Repara para reanudar la producción'), findsOneWidget);
        await _tap(t, 'Ubicar');
        expect(located, mine);
        await _tap(t, 'Gestionar');
        expect(managed, mine);
        expect(picked, isNull);
        expect(mine.wear, 1);
        await _tap(t, 'Defensa');
        expect(find.text('Reparación · 30/250 de vida'), findsOneWidget);
        await _tap(t, 'Ubicar');
        expect(located, gate);
        await _tap(t, 'Comercio');
        await _tap(t, 'Comerciar');
        expect(trade, isTrue);
        await _tap(t, 'Cultivos');
        expect(find.textContaining('Despensa'), findsOneWidget);
        await _tap(t, 'Viviendas');
        expect(find.text('0/2 camas'), findsWidgets);
        await _tap(t, 'Servicios');
        expect(find.text('Camino al reino'), findsOneWidget);
        await _tap(t, 'Metas');
        expect(find.textContaining('Requisitos'), findsOneWidget);
      },
    );
  }

  testWidgets('Un vecino sin cama sigue visible y la mazmorra impide ubicar', (
    t,
  ) async {
    final s = Simulation(seed: 417, difficulty: 'Héroe');
    const who = Settler.doros;
    s.extra['folk'] = <String, dynamic>{who.name: <String, dynamic>{}};
    s.resources.updateAll((_, _) => 50);
    s.structures.add(Structure('house', -1, -1, 140));
    expect(s.welcome(who), isTrue);
    s.structures.last.hp = 0;
    s.structures.add(Structure('wall', -2, -1, 200));
    s.inDungeon = true;
    Settler? picked;
    await _open(
      t,
      CityPanel(
        sim: s,
        close: () {},
        locate: (_) {},
        manage: (_, person) => picked = person,
        trade: () {},
      ),
      const Size(568, 320),
    );
    expect(find.textContaining('Sin cama'), findsOneWidget);
    await _tap(t, 'Atender');
    expect(picked, who);
    await _tap(t, 'Defensa');
    expect(find.text('Ubicar'), findsNothing);
    await _tap(t, 'Comercio');
    expect(find.text('Comerciar'), findsNothing);
    await _tap(t, 'Talleres');
    expect(find.textContaining('Construye una mina'), findsOneWidget);
  });
}
