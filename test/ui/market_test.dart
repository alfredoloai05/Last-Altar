import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Simulation;
import 'package:last_altar/domain/workshop.dart';
import 'package:last_altar/game/simulation.dart';
import 'package:last_altar/ui/market.dart';

void main() {
  testWidgets('El mercado vacío ofrece ir a una aldea de día', (t) async {
    final sim = Simulation(seed: 42, difficulty: 'Héroe')..day = 2;
    final w = Workshop(sim);
    while (w.trader && sim.day < 20) {
      sim.day++;
    }
    expect(w.trader, isFalse);
    bool closed = false;
    Widget market() => MaterialApp(
      home: Scaffold(body: Market(sim, false, () => closed = true)),
    );
    sim.night = true;
    await t.pumpWidget(market());
    expect(find.text('Ir a la aldea'), findsNothing);
    await t.pumpWidget(const SizedBox.shrink());
    sim.night = false;
    await t.pumpWidget(market());
    await t.tap(find.text('Ir a la aldea'));
    await t.pump();
    expect(closed, isTrue);
    expect(w.trader, isFalse);
    sim.step(6);
    expect(w.trader, isTrue);
    expect(sim.noticeAction, NoticeAction.trade);
  });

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
