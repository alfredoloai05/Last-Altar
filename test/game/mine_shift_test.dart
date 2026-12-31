import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/game/simulation.dart';

const _doros = Settler.doros;

Simulation _miningTown() {
  final s = Simulation(seed: 417, difficulty: 'Héroe');
  s.resources.updateAll((k, v) => 100);
  s.visit('village');
  s.step(6);
  expect(s.refugees.single, _doros);
  expect(s.build('house', 2, 0), isTrue);
  expect(s.build('mine', -2, 0), isTrue);
  expect(s.welcome(_doros), isTrue);
  return s;
}

void main() {
  test('Mismo día y recorrido. La mina con Doros entrega más que la vacía', () {
    int mined({required bool staffed}) {
      final s = _miningTown();
      final mine = s.structures.last;
      if (staffed) expect(s.setWork(_doros, mine), isTrue);
      final iron = s.resources['iron']!;
      s.target(12, 0);
      s.step(s.phaseLeft + .1);
      expect(s.night, isTrue);
      expect(s.x.abs() + s.y.abs(), greaterThan(6));
      return s.resources['iron']! - iron;
    }

    final base = mined(staffed: false);
    expect(base, greaterThan(0));
    expect(mined(staffed: true), greaterThan(base));
  });

  test(
    'El pronóstico no gasta recursos y predice la entrega lejos del altar',
    () {
      final s = _miningTown();
      final mine = s.structures.last;
      final initial = Map.of(s.resources);
      final empty = s.production(mine);
      expect(empty.bonus, 0);
      expect(empty.amount, 1);
      expect(empty.cycle, 30);
      final help = s.production(mine, preview: Settler.irene);
      expect(help.bonus, 10);
      expect(help.remaining, closeTo(30 / 1.1, .0001));
      final expert = s.production(mine, preview: _doros);
      expect(expert.bonus, 25);
      expect(expert.remaining, 24);
      expect(s.workerAt(mine), isNull);
      expect(s.resources, initial);
      expect(s.setWork(_doros, mine), isTrue);
      expect(s.production(mine), expert);
      s.x = 20;
      s.y = 20;
      s.step(expert.remaining - .1);
      expect(mine.lastBatch, isNull);
      expect(s.resources['iron'], initial['iron']);
      s.step(.2);
      expect(mine.lastBatch, (amount: 1, day: 1));
      expect(s.resources['iron'], initial['iron']! + 1);
    },
  );

  test('Conserva lote, turno y progreso al reubicar y cargar una mina', () {
    final s = _miningTown();
    final mine = s.structures.last;
    s.setWork(_doros, mine);
    s.step(26);
    expect(s.relocate(mine, 3, 0), isTrue);
    final copy = Simulation.fromJson(jsonDecode(jsonEncode(s.toJson())));
    final moved = copy.workplace(_doros)!;
    expect(moved.x, 3);
    expect(moved.lastBatch, (amount: 1, day: 1));
    expect(moved.cd, mine.cd);
    expect(copy.resources, s.resources);
    final old = moved.toJson()..remove('batch');
    expect(Structure.fromJson(old).lastBatch, isNull);
  });

  test('La falta de comida o casa suspende al especialista, no a la mina', () {
    final s = _miningTown();
    final mine = s.structures.last;
    s.setWork(_doros, mine);
    s.day = 3;
    expect(s.missingShiftNeed(_doros), 'Sin comida');
    expect(s.production(mine).bonus, 0);
    expect(s.production(mine).pause, isNull);
    expect(s.serveMeal(_doros), isTrue);
    expect(s.production(mine).bonus, 25);
    s.dismantle(s.structures.singleWhere((b) => b.type == 'house'));
    expect(s.missingShiftNeed(_doros), 'Sin cama');
    expect(s.production(mine).bonus, 0);
    s.step(31);
    expect(mine.lastBatch, (amount: 1, day: 3));
    expect(s.build('house', 2, 0), isTrue);
    expect(s.missingShiftNeed(_doros), isNull);
    expect(s.production(mine).bonus, 25);
  });

  test(
    'El ritmo contempla días largos, averías y pausas del mundo exterior',
    () {
      final s = _miningTown();
      final mine = s.structures.last;
      s.day = 21;
      s.serveMeal(_doros);
      s.setWork(_doros, mine);
      s.night = true;
      expect(s.production(mine).pause, 'Se reanuda al amanecer');
      s.night = false;
      mine.wear = 1;
      expect(s.production(mine).pause, 'Requiere reparación');
      final before = mine.cd;
      s.step(2);
      expect(mine.cd, before);
      s.repair(mine);
      expect(s.production(mine).pause, isNull);
      s.target(13, -2);
      for (int i = 0; i < 80 && !s.inDungeon; i++) {
        s.step(.25);
      }
      expect(s.production(mine).pause, 'Exterior en pausa');
      final frozen = mine.cd;
      s.step(1);
      expect(mine.cd, frozen);
      s.returnHome();
      final eta = s.production(mine).remaining;
      expect(eta, greaterThan(frozen / 1.25));
      s.step(eta - .2);
      expect(mine.lastBatch, isNull);
      s.step(.4);
      expect(mine.lastBatch, (amount: 1, day: 21));
    },
  );
}
