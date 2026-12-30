import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/game/simulation.dart';

Simulation _start() => Simulation(seed: 144, difficulty: 'Héroe');

Simulation _resume(Simulation s) =>
    Simulation.fromJson(jsonDecode(jsonEncode(s.toJson())));

void _gather(Simulation s, double x, double y) {
  s.target(x, y);
  s.step(5);
  s.dismissNotice();
}

void main() {
  test('Del primer árbol al Néctar solo cuentan acciones completadas', () {
    final s = _start();
    expect(s.showPreparation, isFalse);
    _gather(s, 1, 4);
    expect(s.showOuting, isFalse);
    expect(s.showPreparation, isTrue);
    s.gain('stone', 15);
    expect(s.prepStep, PrepStep.stone);
    _gather(s, 3, -3);
    expect(s.prepStep, PrepStep.defense);
    expect(s.build('wall', 0, 0), isFalse);
    expect(s.build('sawmill', 2, 0), isTrue);
    expect(s.prepDefense, isFalse);
    expect(s.build(s.prepPlan, -1, 0), isTrue);
    expect(s.prepStep, PrepStep.herbs);
    expect(s.prepNeeds, {'dew': 1});
    expect(s.brew(nectarSlot), isFalse);
    s.gainIngredient('shard', 1);
    expect(s.brew(2), isTrue);
    expect(s.prepNectar, isFalse);
    s.resources['herb'] = 1;
    expect(s.prepNeeds, {'herb': 1, 'dew': 1});
    _gather(s, 3, 2);
    expect(s.prepStep, PrepStep.nectar);
    expect(s.prepNeeds, isEmpty);
    expect(s.brew(nectarSlot), isTrue);
    s.drinkBrew();
    s.dismissNotice();
    expect(s.bottles(nectarSlot), 0);
    final loaded = _resume(s);
    expect(loaded.prepStep, PrepStep.done);
    expect(loaded.showPreparation, isFalse);
    expect(loaded.prepNeeds, isEmpty);
  });

  test('La sugerencia respeta el coste de ingeniería y las existencias', () {
    final s = _start();
    _gather(s, 1, 4);
    _gather(s, 3, -3);
    s.extra['engineering'] = 100;
    s.resources.addAll(s.cost('archer'));
    expect(s.prepPlan, 'archer');
    expect(s.prepNeeds, isEmpty);
    s.resources['wood'] = s.stock('wood') - 1;
    expect(s.prepPlan, 'wall');
    s.resources['stone'] = 0;
    expect(s.prepPlan, 'spikes');
    s.resources['wood'] = 1;
    expect(s.prepPlan, 'wall');
    final wall = s.cost('wall');
    expect(s.prepNeeds, {'wood': wall['wood']! - 1, 'stone': wall['stone']!});
    for (final item in s.prepNeeds.entries) {
      s.gain(item.key, item.value);
    }
    expect(s.prepNeeds, isEmpty);
    expect(s.build(s.prepPlan, 2, 0), isTrue);
  });

  test('Se recuerdan las defensas y el Néctar hechos antes de talar', () {
    for (final type in ['archer', 'wall', 'gate', 'spikes']) {
      final s = _start()..setOutingHidden(true);
      expect(s.build(type, 2, 0), isTrue);
      s.dismantle(s.structures.last);
      s.gainIngredient('dew', 1);
      expect(s.brew(nectarSlot), isTrue);
      s.drinkBrew();
      final loaded = _resume(s);
      expect(loaded.prepDefense, isTrue, reason: type);
      expect(loaded.prepNectar, isTrue);
      _gather(loaded, 1, 4);
      expect(loaded.showPreparation, isFalse);
      loaded.setOutingHidden(false);
      expect(loaded.prepStep, PrepStep.stone);
      expect(loaded.showPreparation, isTrue);
      _gather(loaded, 3, -3);
      expect(loaded.prepStep, PrepStep.done);
    }
  });

  test('Hay espacio para avisos, decisiones y combate', () {
    final s = _start();
    _gather(s, 1, 4);
    s.notifyAction('Santuario', NoticeAction.companions);
    expect(s.showPreparation, isFalse);
    s.dismissNotice();
    s.choices.add('A');
    expect(s.showPreparation, isFalse);
    s.choices.clear();
    s.units.add(Unit('skeleton', 1, 3, 100));
    expect(s.showPreparation, isFalse);
    s.units.clear();
    expect(s.showPreparation, isTrue);
    s.skipDay();
    expect(s.showPreparation, isFalse);
    expect(s.prepStep, PrepStep.stone);
  });

  test('Las partidas antiguas conservan lo demostrable y la guía oculta', () {
    final s = _start();
    _gather(s, 1, 4);
    _gather(s, 3, -3);
    expect(s.build('wall', 2, 0), isTrue);
    s.gainIngredient('dew', 1);
    expect(s.brew(nectarSlot), isTrue);
    final data = s.toJson();
    final extra = data['extra'] as Data;
    extra.remove('outingHidden');
    extra.remove('prepDefense');
    extra.remove('prepNectar');
    final loaded = Simulation.fromJson(data);
    loaded.drinkBrew();
    loaded.dismantle(loaded.structures.last);
    expect(loaded.outingHidden, isTrue);
    expect(_resume(loaded).prepStep, PrepStep.done);

    extra.remove('brew:$nectarSlot');
    extra['vow:outpost'] = true;
    (data['structures'] as List).removeLast();
    final veteran = Simulation.fromJson(data)..dismissNotice();
    expect(veteran.showPreparation, isFalse);
    veteran.setOutingHidden(false);
    expect(veteran.showPreparation, isTrue);
    expect(veteran.prepStep, PrepStep.herbs);
  });
}
