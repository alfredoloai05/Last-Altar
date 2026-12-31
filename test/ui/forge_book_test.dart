import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/domain/workshop.dart';
import 'package:last_altar/game/simulation.dart';
import 'package:last_altar/ui/hero_sheet.dart';
import 'package:material_ui/material_ui.dart' hide Simulation;

Future<void> _open(WidgetTester t, Simulation s, VoidCallback close) async {
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = const Size(568, 320);
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: HeroSheet(sim: s, initialTab: HeroTab.forge, close: close),
      ),
    ),
  );
}

Future<void> _tap(WidgetTester t, String label) async {
  final target = find.text(label).first;
  await t.ensureVisible(target);
  await t.pump();
  await t.pump(const Duration(milliseconds: 350));
  await t.tap(target);
  await t.pump();
  await t.pump(const Duration(milliseconds: 350));
  expect(t.takeException(), isNull);
}

void main() {
  testWidgets('Forja compacta · viaje confirmado a la veta y vuelta al mundo', (
    t,
  ) async {
    final s = Simulation(seed: 417, difficulty: 'Héroe');
    var closes = 0;
    await _open(t, s, () => closes++);
    expect(s.targetX, isNull);
    await _tap(t, 'Buscar hierro');
    expect(closes, 1);
    expect(s.moving, isTrue);
  });
  testWidgets(
    'Códice compacto · fijar, consultar amenazas y forjar Rompeolas',
    (t) async {
      final s = Simulation(seed: 417, difficulty: 'Héroe')..day = 21;
      s.extra['reaction:frostfire'] = 1;
      s.extra['seal:hephaestus'] = true;
      s.resources.updateAll((k, v) => 100);
      s.gainIngredient('bronze', 2);
      await _open(t, s, () {});
      await _tap(t, 'Códice');
      await _tap(t, 'Fijar receta');
      expect(s.pinnedReaction, Reaction.frostfire);
      await _tap(t, 'Duelo');
      expect(find.textContaining('Esquiva y responde'), findsOneWidget);
      await _tap(t, 'La Marea');
      await _tap(t, 'Rompeolas');
      await _tap(t, 'Forjar Rompeolas');
      expect(itemTitle(Workshop(s).bag.single), 'Rompeolas');
      await _tap(t, 'Ver en Equipo');
      expect(find.text('Rompeolas'), findsOneWidget);
      expect(s.stock('bronze'), 0);
    },
  );
}
