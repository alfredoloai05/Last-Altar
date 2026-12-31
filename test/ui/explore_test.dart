import 'package:material_ui/material_ui.dart' hide Simulation;
import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/game/simulation.dart';
import 'package:last_altar/ui/companion_care.dart';
import 'package:last_altar/ui/explore.dart';

void main() {
  testWidgets(
    'El mapa permite despejar una ruina sin cobrar al seleccionarla',
    (t) async {
      t.view.physicalSize = const Size(568, 320);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final sim = Simulation(seed: 417, difficulty: 'Héroe');
      final stone = sim.stock('stone');
      var closed = false;
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ExplorePanel(
              sim: sim,
              pets: false,
              close: () => closed = true,
            ),
          ),
        ),
      );
      final center = t.getCenter(find.byKey(const ValueKey('world-map')));
      await t.tapAt(center + const Offset(-90, -15));
      await t.pump();
      expect(find.text('Escombros  ·  -5, 0'), findsOneWidget);
      expect(sim.moving, isFalse);
      await t.tap(find.text('Despejar · +2 piedra'));
      await t.pump();
      expect(closed, isTrue);
      expect(sim.stock('stone'), stone);
      sim.step(5);
      expect(sim.stock('stone'), stone + 2);
      expect(sim.feature(-5, 0), isEmpty);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets('Ubicar una puerta conserva la opción de caminar hasta ella', (
    t,
  ) async {
    final sim = Simulation(seed: 417, difficulty: 'Héroe');
    final gate = Structure('gate', -3, 0, 150);
    sim.structures.add(gate);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ExplorePanel(
            sim: sim,
            pets: false,
            initialBuilding: gate,
            close: () {},
          ),
        ),
      ),
    );
    expect(find.text('Puerta  ·  -3, 0'), findsOneWidget);
    expect(sim.moving, isFalse);
    await t.tap(find.text('Ir hasta aquí'));
    sim.step(4);
    expect((sim.x.round(), sim.y.round()), (-3, 0));
    expect(t.takeException(), isNull);
  });

  testWidgets('El panel vacío dirige al santuario ya explorado', (t) async {
    final sim = Simulation(seed: 405, difficulty: 'Héroe');
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(568, 320);
    addTearDown(t.view.reset);
    var closed = false;
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ExplorePanel(sim: sim, pets: true, close: () => closed = true),
        ),
      ),
    );
    expect(sim.moving, isFalse);
    expect(sim.shrines, 0);
    await t.tap(find.text('Ir al santuario'));
    await t.pump();
    expect(closed, isTrue);
    expect(sim.moving, isTrue);
    expect(sim.shrines, 0);
    sim.step(.55);
    final saved = Simulation.fromJson(sim.toJson())..step(4);
    expect(saved.shrines, 1);
    expect(saved.noticeAction, NoticeAction.companions);
    expect(saved.moving, isFalse);
    expect(saved.feature(5, 3), isEmpty);
    saved.step(18);
    expect(saved.noticeAction, isNull);
    expect(saved.message, isEmpty);
  });

  test('Los accesos respetan la niebla, los obstáculos y el joystick', () {
    final s = Simulation(seed: 405, difficulty: 'Héroe');
    final data = s.toJson();
    data['known'] = [
      [1, 1],
      [5, 3],
    ];
    final hidden = Simulation.fromJson(data);
    expect(hidden.visit('shrine'), isFalse);
    expect(hidden.canVisit('village'), isFalse);
    expect(hidden.targetX, isNull);
    expect(s.canVisit('village'), isTrue);
    expect(s.visit('chest'), isFalse);
    expect(s.visit('shrine'), isTrue);
    s.move(-1, 0);
    expect(s.targetX, isNull);
    s.move(0, 0);
    expect(s.build('wall', 4, 3), isTrue);
    expect(s.build('wall', 5, 2), isTrue);
    expect(s.build('wall', 6, 3), isTrue);
    expect(s.build('wall', 5, 4), isTrue);
    expect(s.visit('shrine'), isFalse);
    s.inDungeon = true;
    expect(s.visit('village'), isFalse);
  });

  test('Al pasar por un santuario con joystick aparece un solo aviso', () {
    final s = Simulation(seed: 405, difficulty: 'Héroe');
    s.target(4, 3);
    s.step(3);
    s.move(1, 0);
    s.step(.3);
    s.move(0, 0);
    expect(s.shrines, 1);
    expect(s.noticeAction, NoticeAction.companions);
    s.dismissNotice();
    s.move(-1, 0);
    s.step(.3);
    s.move(1, 0);
    s.step(.3);
    expect(s.shrines, 1);
    expect(s.message, isEmpty);
  });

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
    await tester.tap(find.byTooltip('Montar'));
    await tester.pump();
    expect(sim.mounted, isTrue);
    await tester.tap(find.byTooltip('Desmontar'));
    await tester.pump();
    expect(sim.mounted, isFalse);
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
    expect(saved.assign(reserve, 'Atacar'), isTrue);
    expect(pet.active, isFalse);
    expect(pet.order, 'Defender');
    expect(saved.pets.where((p) => p.active), hasLength(2));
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
    continued.step(.5);
    expect(continued.challengeActive, isTrue);
    for (var i = 0; i < 8 && continued.challengeActive; i++) {
      continued.attack();
      continued.step(.55);
    }
    expect(continued.challengeActive, isFalse);
    expect(continued.noticeAction, NoticeAction.companions);
    final (resource, cost, _) = continued.offering;
    continued.gain(resource, cost);
    expect(continued.tame(), isTrue);
    expect(continued.shrines, 0);
  });
}
