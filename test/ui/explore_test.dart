import 'package:material_ui/material_ui.dart' hide Simulation;
import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/game/simulation.dart';
import 'package:last_altar/ui/companion_care.dart';
import 'package:last_altar/ui/explore.dart';

void main() {
  testWidgets('El mapa permite viajar a un santuario, rescatar y domesticar', (
    tester,
  ) async {
    final sim = Simulation(seed: 405, difficulty: 'Héroe');
    tester.view.physicalSize = const Size(640, 320);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    bool closed = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ExplorePanel(sim: sim, pets: false, close: () => closed = true),
        ),
      ),
    );
    final map = find.byKey(const ValueKey('world-map'));
    final center = tester.getCenter(map);
    await tester.tapAt(center + const Offset(60, 30));
    await tester.pump();
    expect(find.textContaining('Santuario  ·  5, 3'), findsOneWidget);
    await tester.tap(find.text('Ir hasta aquí'));
    await tester.pump();
    expect(closed, isTrue);
    sim.step(4);
    expect(sim.shrines, 1);
    expect(sim.canRide, isTrue);
    await tester.tap(find.text('Compañeros'));
    await tester.pump();
    await tester.tap(find.text('Rescatar · 2 hierbas'));
    await tester.pump();
    expect(sim.trusted, isTrue);
    await tester.tap(find.text('Domesticar'));
    await tester.pump();
    expect(sim.pets.single.type, 'wolf');
    expect(sim.shrines, 0);
    await tester.tap(find.text('Atacar'));
    await tester.pump();
    expect(sim.pets.single.order, 'Atacar');
  });

  test('La confianza, los tributos y las órdenes se guardan en la campaña', () {
    final sim = Simulation(seed: 42, difficulty: 'Aprendiz');
    sim.extra['taming'] = 2;
    expect(sim.tame(), isFalse);
    expect(sim.rescue(), isTrue);
    expect(sim.rescue(), isFalse);
    final saved = Simulation.fromJson(sim.toJson());
    expect(saved.trusted, isTrue);
    expect(saved.wildKind, sim.wildKind);
    final (key, price, _) = saved.offering;
    saved.resources[key] = 0;
    expect(saved.tame(), isFalse);
    expect(saved.shrines, 2);
    saved.resources[key] = price;
    expect(saved.tame(), isTrue);
    expect(saved.resources[key], 0);
    final pet = saved.pets.single;
    pet.hp -= 25;
    expect(saved.tend(pet), isTrue);
    expect(pet.hp, pet.maxHp);
    expect(saved.tend(pet), isFalse);
    saved.recruit('eagle');
    saved.recruit('cerberus');
    saved.recruit('wolf');
    final reserve = saved.pets.last;
    expect(reserve.active, isFalse);
    expect(saved.assign(reserve, 'Atacar'), isFalse);
    expect(saved.assign(pet, 'Guarnición'), isTrue);
    expect(saved.assign(reserve, 'Atacar'), isTrue);
    expect(saved.pets.where((p) => p.active), hasLength(3));
    final restored = Simulation.fromJson(saved.toJson());
    expect(restored.pets.last.order, 'Atacar');
    expect(restored.pets.first.active, isFalse);
  });

  test('El desafío debe terminar para permitir la domesticación', () {
    final sim = Simulation(seed: 742, difficulty: 'Aprendiz');
    sim.extra['taming'] = 1;
    expect(sim.challenge(), isTrue);
    expect(sim.challenge(), isFalse);
    expect(sim.challengeActive, isTrue);
    expect(sim.tame(), isFalse);
    final continued = Simulation.fromJson(sim.toJson());
    expect(continued.challengeActive, isTrue);
    continued.step(12);
    expect(continued.challengeActive, isFalse);
    expect(continued.tame(), isTrue);
    expect(continued.shrines, 0);
  });
}
