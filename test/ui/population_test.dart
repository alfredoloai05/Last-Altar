import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Simulation;
import 'package:last_altar/game/simulation.dart';
import 'package:last_altar/ui/settlement.dart';

Simulation _town() {
  final s = Simulation(seed: 417, difficulty: 'Héroe')..day = 72;
  s.extra['folk'] = {
    for (final who in Settler.values)
      who.name: {'bed': who.index + 1, 'fed': who == Settler.doria ? 71 : 73},
  };
  for (final x in [-2, 2]) {
    for (final y in [0, 1]) {
      s.structures.add(Structure('house', x, y, 160)..level = 5);
    }
  }
  for (final who in [Settler.thais, Settler.xenia]) {
    final post = Structure('barracks', 1, s.structures.length, 160);
    s.structures.add(post);
    expect(s.setWork(who, post), isTrue);
  }
  s.structures.add(Structure('mine', 0, 2, 140));
  return s;
}

Future<void> _open(WidgetTester t, Simulation s, {Structure? post}) async {
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = const Size(568, 320);
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SettlementPanel(sim: s, initialPost: post, close: () {}),
      ),
    ),
  );
}

Future<void> _tap(WidgetTester t, String label) async {
  final button = find.text(label);
  await t.ensureVisible(button);
  await t.pump();
  await t.tap(button);
  await t.pump();
}

void main() {
  testWidgets(
    'Los filtros distinguen civiles, guardia y necesidades sin alterar el censo',
    (t) async {
      final s = _town();
      await _open(t, s);
      expect(find.text('Todos · 24'), findsOneWidget);
      expect(find.text('Civiles · 22'), findsOneWidget);
      expect(find.text('Libres · 21'), findsOneWidget);
      await _tap(t, 'Guardia · 2');
      expect(find.text('Tais'), findsOneWidget);
      expect(find.text('Xenia'), findsOneWidget);
      expect(find.text('Doros'), findsNothing);
      await _tap(t, 'Xenia');
      expect(find.text('Xenia · Vigía'), findsOneWidget);
      await _tap(t, 'Ayuda · 1');
      expect(find.text('Xenia'), findsNothing);
      expect(find.text('Doria · Escultora'), findsOneWidget);
      await _tap(t, 'Libres · 21');
      expect(find.text('Doria'), findsNothing);
      expect(find.text('Tais'), findsNothing);
      expect(find.text('Doros'), findsOneWidget);
      await _tap(t, 'Civiles · 22');
      expect(find.text('Doria'), findsOneWidget);
      expect(find.text('Xenia'), findsNothing);
      expect(s.residents, hasLength(24));
      expect(s.residents.where(s.mobilized), hasLength(2));
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'El filtro conserva la mina y mantiene visible a su nuevo trabajador',
    (t) async {
      final s = _town();
      final mine = s.structures.last;
      await _open(t, s, post: mine);
      expect(find.text('Doros · Especialista'), findsOneWidget);
      await _tap(t, 'Libres · 21');
      await _tap(t, 'Nico');
      expect(find.text('Nico · Especialista'), findsOneWidget);
      expect(s.workerAt(mine), isNull);
      await _tap(t, 'Asignar a Nico');
      expect(find.text('Libres · 20'), findsOneWidget);
      expect(find.text('Dejar el puesto'), findsOneWidget);
      expect(find.text('Nico').hitTestable(), findsOneWidget);
      expect(s.workerAt(mine), Settler.nico);
      expect(s.residents, hasLength(24));
      await _tap(t, 'Irene');
      expect(find.text('Nico'), findsOneWidget);
      expect(find.text('Tais'), findsOneWidget);
      expect(s.workerAt(mine), Settler.nico);
      await _tap(t, 'Guardia · 2');
      expect(find.text('Tais · Arquera'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );
}
