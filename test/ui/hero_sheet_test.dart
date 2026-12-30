import 'package:material_ui/material_ui.dart' hide Simulation;
import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/domain/workshop.dart';
import 'package:last_altar/game/simulation.dart';
import "package:last_altar/render/scene.dart" show HeroPortrait;
import 'package:last_altar/ui/hero_sheet.dart';

Future<void> _open(
  WidgetTester tester,
  Simulation sim, {
  VoidCallback? close,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(620, 320);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: HeroSheet(sim: sim, close: close ?? () {}),
      ),
    ),
  );
}

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.tap(f);
  await tester.pump();
}

void main() {
  testWidgets(
    'El aviso de rotura lleva al arma aunque esté al final de la mochila',
    (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(620, 320);
      addTearDown(t.view.reset);
      final sim = Simulation(seed: 615, difficulty: 'Héroe');
      final w = Workshop(sim);
      sim.extra['bagUp'] = 10;
      for (var i = 0; i < w.space - 1; i++) {
        w.create(1, 0);
      }
      w.create(4, 0);
      final bow = w.bag.last;
      w.equip(bow);
      bow['life'] = 0;
      w.refresh();
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HeroSheet(
              sim: sim,
              close: () {},
              initialTab: HeroTab.equipment,
              initialItem: w.bag.length - 1,
            ),
          ),
        ),
      );
      await t.pump();
      final selected = find.bySemanticsLabel(RegExp('Arco · Común · .*En uso'));
      expect(selected.hitTestable(), findsOneWidget);
      expect(find.text('Durabilidad 0 / 100'), findsOneWidget);
      await _tap(t, find.text('Reparar'));
      expect(w.bag.last['life'], 100);
      expect(sim.extra['weapon'], 'Arco');
      expect(sim.resources['iron'], 0);
    },
  );

  testWidgets('Reparte atributos y muestra rangos y afinidad irreversible', (
    tester,
  ) async {
    final sim = Simulation(seed: 841, difficulty: 'Héroe')
      ..level = 3
      ..affinity = 100;
    sim.extra['learned'] = ['Furia', 'Furia'];
    final before = sim.maxHp;
    await _open(tester, sim);
    await _tap(tester, find.byTooltip('Aumentar Vitalidad'));
    expect(sim.maxHp, before + 8);
    expect(Workshop(sim).points, 5);
    expect(find.text('Destino irreversible'), findsOneWidget);
    await _tap(tester, find.text('Habilidades'));
    expect(find.text('Furia · rango 2'), findsOneWidget);
    expect(find.text('Corrupción · afinidad opuesta'), findsOneWidget);
    expect(find.text('Domador'), findsOneWidget);
  });
  testWidgets('Consultar un nodo conserva las habilidades y sus rangos', (
    tester,
  ) async {
    final sim = Simulation(seed: 841, difficulty: 'Héroe')..level = 3;
    sim.extra['learned'] = ['Furia', 'Furia'];
    final points = Workshop(sim).points;
    await _open(tester, sim);
    await _tap(tester, find.text('Habilidades'));
    await _tap(tester, find.text('Centella'));
    expect(find.text('Centella · rango 0'), findsOneWidget);
    await _tap(tester, find.text('Furia'));
    expect(find.text('Furia · rango 2'), findsOneWidget);
    expect(sim.extra['learned'], ['Furia', 'Furia']);
    expect(Workshop(sim).points, points);
  });
  testWidgets('Seleccionar un plano solo gasta materiales al fabricar', (
    tester,
  ) async {
    final sim = Simulation(seed: 227, difficulty: 'Aprendiz');
    sim.gain('iron', 6);
    final before = Map.of(sim.resources);
    final w = Workshop(sim);
    await _open(tester, sim);
    await _tap(tester, find.text('Forja'));
    await _tap(tester, find.bySemanticsLabel('Plano de Arco'));
    expect(find.text('Arco'), findsOneWidget);
    expect(sim.resources, before);
    expect(w.bag, isEmpty);
    await _tap(tester, find.text('Fabricar'));
    expect(classes[w.bag.single['id']], 'Arco');
    expect(sim.resources['wood'], lessThan(before['wood']!));
  });
  testWidgets('La forja aplica costes y el equipo se repara, mejora y guarda', (
    tester,
  ) async {
    final sim = Simulation(seed: 227, difficulty: 'Aprendiz')..day = 3;
    sim.gain('crystal', 2);
    sim.gain('wood', 35);
    sim.gain('herb', 4);
    sim.gain('iron', 30);
    sim.gain('gold', 50);
    final w = Workshop(sim);
    await _open(tester, sim);
    await _tap(tester, find.text('Forja'));
    await _tap(tester, find.text('Mejorar'));
    expect(w.value('tools'), 1);
    await _tap(tester, find.text('Fabricar').first);
    expect(w.equipped(0)?['id'], 1);
    w.bag.first['life'] = 12;
    await _tap(tester, find.text('Equipo'));
    await _tap(tester, find.text('Reparar'));
    expect(w.bag.first['life'], 100);
    await _tap(tester, find.text('Mejorar'));
    expect(w.bag.first['rank'], 1);
    await _tap(tester, find.text('Quitar'));
    expect(w.equipped(0), isNull);
    await _tap(tester, find.text('Equipar'));
    expect(w.equipped(0), isNotNull);
    await _tap(tester, find.text('Ampliar mochila +3'));
    expect(w.space, 9);
    final after = Workshop(Simulation.fromJson(sim.toJson()));
    expect(after.space, 9);
    expect(after.equipped(0)?['rank'], 1);
  });
  testWidgets(
    'Forjar al subir de nivel cierra la ficha para elegir habilidad',
    (tester) async {
      final sim = Simulation(seed: 42, difficulty: 'Aprendiz');
      sim.gain('iron', 6);
      sim.xp = sim.xpNext - 1;
      bool closed = false;
      await _open(tester, sim, close: () => closed = true);
      await _tap(tester, find.text('Forja'));
      await _tap(tester, find.text('Fabricar').first);
      expect(closed, isTrue);
      expect(sim.choices, hasLength(3));
    },
  );

  testWidgets('Probar arma y coraza en el retrato no altera el equipo real', (
    t,
  ) async {
    final sim = Simulation(seed: 924, difficulty: 'Héroe');
    final w = Workshop(sim)
      ..equipStarterSword()
      ..create(4, 2)
      ..create(10, 1)
      ..create(10, 4);
    w.equip(w.bag[2]);
    await _open(t, sim);
    await _tap(t, find.text('Equipo'));
    await _tap(t, find.bySemanticsLabel(RegExp('Arco · Rara')));
    Data preview() =>
        t.widget<HeroPortrait>(find.byType(HeroPortrait)).appearance;
    expect(preview()['weapon'], 'Arco');
    expect(sim.extra['weapon'], 'Espada');
    expect(find.text('Vista previa'), findsOneWidget);
    final delta = w.bag[1]['power'] - w.bag[0]['power'];
    expect(find.text('+$delta potencia'), findsOneWidget);
    await _tap(t, find.bySemanticsLabel(RegExp('Coraza · Legendaria')));
    final worn = (preview()['bag'] as List).where(
      (item) => item['equipped'] && item['id'] == 10,
    );
    expect(worn.single['rank'], 4);
    expect(w.equipped(1)?['rank'], 1);
    expect(w.equipped(0)?['id'], 1);
    await _tap(t, find.text('Equipar'));
    expect(w.equipped(1)?['rank'], 4);
    expect(find.text('Vista previa'), findsNothing);
  });
}
