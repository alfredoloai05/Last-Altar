import 'package:material_ui/material_ui.dart' hide Simulation;
import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/ui/sanctum.dart';
import 'package:last_altar/game/simulation.dart';
import 'package:last_altar/domain/workshop.dart';

void main() {
  testWidgets('El taller se usa con una mano en paisaje compacto', (t) async {
    t.view.physicalSize = const Size(568, 320);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final s = Simulation(seed: 122, difficulty: 'Héroe');
    final opens = <String>[];
    Workshop(s).equipStarterSword();
    for (final key in ingredientNames.keys) {
      s.gainIngredient(key, 8);
    }
    s.gain('iron', 12);
    s.gain('gold', 20);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Sanctum(
            sim: s,
            start: 'alchemy',
            open: opens.add,
            close: () => opens.add('play'),
          ),
        ),
      ),
    );
    Future<void> tap(String text) async {
      final f = find.text(text).first;
      await t.ensureVisible(f);
      await t.pumpAndSettle();
      await t.tap(f);
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    }

    await tap('Preparar y equipar');
    expect(s.brewCount, 1);
    expect(s.brewSlot, 1);
    await tap('Hechizos');
    await tap('Aprender y equipar');
    expect(s.abilities.first, 'Escarcha');
    await tap('Jardín');
    await tap('Ver leyendas');
    expect(opens.last, 'discovery');
    await tap('Runas');
    await tap('Grabar runa');
    expect(s.sigil, 'Invierno');
    await tap('Conducto');
    await tap('Grabar runa');
    expect(s.sigil, 'Invierno');
    await tap('Confirmar reemplazo');
    expect(s.sigil, 'Conducto');
    await tap('Llama');
    await tap('1  ·  Rescoldo');
    await tap('Elegir intensidad');
    await tap('Confirmar hasta el alba');
    expect(s.flameLevel, 1);
    await tap('Objetivos');
    await tap('Cobrar recompensa');
    expect(s.fulfilled(vows[1]), true);
    await t.tap(find.byTooltip('Cerrar'));
    expect(opens.last, 'play');
  });
  testWidgets(
    'Una receta inaccesible explica qué falta sin gastar materiales',
    (t) async {
      final s = Simulation(seed: 82, difficulty: 'Héroe');
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Sanctum(sim: s, start: 'spells', open: (_) {}, close: () {}),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text(ingredientSources['dew']!), findsOneWidget);
      final before = {...s.resources};
      await t.tap(find.text('Aprender y equipar'));
      await t.pumpAndSettle();
      expect(s.resources, before);
      expect(s.abilities.first, 'Corte');
    },
  );

  testWidgets('La guía abre Néctar sin desequipar la mezcla que llevas', (
    t,
  ) async {
    t.view.physicalSize = const Size(568, 320);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final s = Simulation(seed: 473, difficulty: 'Héroe');
    s.gainIngredient('shard', 1);
    expect(s.brew(2), isTrue);
    s.gainIngredient('dew', 1);
    final herbs = s.stock('herb');
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Sanctum(sim: s, start: 'nectar', open: (_) {}, close: () {}),
        ),
      ),
    );
    expect(s.brewSlot, 2);
    expect(find.text(brews[nectarSlot].description), findsOneWidget);
    await t.tap(find.text('Preparar y equipar'));
    await t.pump();
    expect(s.prepNectar, isTrue);
    expect(s.brewSlot, nectarSlot);
    expect(s.bottles(2), 1);
    expect(s.stock('herb'), herbs - 2);
    expect(s.stock('dew'), 0);
    expect(t.takeException(), isNull);
  });
}
