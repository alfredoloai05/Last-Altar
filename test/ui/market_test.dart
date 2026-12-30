import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Simulation;
import 'package:last_altar/domain/workshop.dart';
import 'package:last_altar/game/simulation.dart';
import 'package:last_altar/ui/market.dart';

void main() {
  testWidgets('El mercado protege el equipo y registra una vez el encargo', (
    t,
  ) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(568, 320);
    addTearDown(t.view.reset);
    final s = Simulation(seed: 42, difficulty: 'Héroe');
    final w = Workshop(s)
      ..create(1, 1)
      ..create(4, 2);
    w.equip(w.bag.first);
    s.resources.addAll({'herb': 5, 'iron': 3});
    final gold = s.resources['gold']!;
    await t.pumpWidget(
      MaterialApp(home: Scaffold(body: Market(s, false, () {}))),
    );
    Future<void> tap(String label) async {
      await t.tap(find.text(label));
      await t.pump();
    }

    await tap('Vender');
    await tap('En uso');
    expect(w.bag, hasLength(2));
    await tap('Vender · 25 de oro');
    expect(w.bag.single['equipped'], isTrue);
    expect(s.resources['gold'], gold + 25);
    await tap('Encargo');
    await tap('Entregar');
    await tap('Hecho');
    expect(s.resources['gold'], gold + 25 + 28);
    expect(s.resources['herb'], 0);
    expect(s.resources['iron'], 0);
  });
}
