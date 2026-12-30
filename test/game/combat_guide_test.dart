import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/game/simulation.dart';

Simulation _duel() => Simulation(seed: 579, difficulty: 'Héroe')
  ..x = 4
  ..y = 4
  ..units.add(Unit('skeleton', 5, 4, 900)..cd = 60);

Simulation _resume(Simulation s) =>
    Simulation.fromJson(jsonDecode(jsonEncode(s.toJson())));

void main() {
  test('La primera amenaza guía los cinco gestos y conserva la práctica', () {
    final s = _duel();
    final foe = s.units.single;
    final before = s.toJson();
    expect(s.combatLesson, CombatLesson.mark);
    expect(s.toJson(), before);
    expect(s.markEnemy(foe), isTrue);
    expect(s.combatLesson, CombatLesson.strike);
    expect(s.attack(), isTrue);
    expect(s.combatLesson, CombatLesson.charge);
    expect(s.beginCharge(), isTrue);
    s.step(.65);
    expect(s.chargeReady, isTrue);
    expect(s.combatLesson, CombatLesson.charge);
    expect(s.releaseCharge(), isTrue);
    expect(s.combatLesson, CombatLesson.block);
    s.block();
    expect(s.combatLesson, isNull);
    expect(s.dodge(), isFalse);
    expect(s.practiced(CombatLesson.dodge), isFalse);

    final loaded = _resume(s)..step(2.3);
    expect(loaded.combatLesson, CombatLesson.dodge);
    expect(loaded.dodge(1, 0), isTrue);
    final again = _resume(loaded)..step(2.3);
    expect(CombatLesson.values.every(again.practiced), isTrue);
    expect(again.combatLesson, isNull);
  });

  test('La carga en curso tiene prioridad y no sustituye al golpe normal', () {
    final s = _duel()..beginCharge();
    expect(s.combatLesson, CombatLesson.charge);
    s.step(.7);
    expect(s.releaseCharge(), isTrue);
    expect(s.combatLesson, CombatLesson.mark);
    s.markEnemy(s.units.single);
    expect(s.practiced(CombatLesson.strike), isFalse);
    expect(s.combatLesson, isNull);
    s.step(.6);
    expect(s.combatLesson, CombatLesson.strike);
    s.attack();
    expect(s.combatLesson, CombatLesson.block);
  });

  test(
    'Fallar, cancelar o soltar demasiado pronto deja la tarea pendiente',
    () {
      final s = _duel()..units.clear();
      expect(s.markEnemy(Unit('skeleton', 4, 4, 40)), isFalse);
      expect(s.attack(), isTrue);
      s.beginCharge();
      s.step(.7);
      expect(s.releaseCharge(), isTrue);
      s.beginCharge();
      s.cancelCharge();
      s.beginCharge();
      expect(s.releaseCharge(), isFalse);
      expect(s.dodge(double.nan, 0), isFalse);
      expect(CombatLesson.values.any(s.practiced), isFalse);
    },
  );

  test('Sin energía sugiere protección y respeta la recarga compartida', () {
    final s = _duel();
    s.markEnemy(s.units.single);
    s.attack();
    s.energy = 0;
    expect(s.combatLesson, CombatLesson.block);
    s.setOutingHidden(true);
    expect(s.combatLesson, isNull);
    expect(s.dodge(0, 1), isTrue);
    s.block();
    final loaded = _resume(s)..setOutingHidden(false);
    expect(loaded.practiced(CombatLesson.dodge), isTrue);
    expect(loaded.practiced(CombatLesson.block), isFalse);
    expect(loaded.combatLesson, isNull);
    loaded.step(2.3);
    expect(loaded.combatLesson, CombatLesson.block);
    loaded.energy = Combat.chargeCost.toDouble();
    expect(loaded.combatLesson, CombatLesson.charge);
  });

  test('Se necesita un rival vivo cercano en terreno visible', () {
    final s = _duel()..night = true;
    final foe = s.units.removeLast();
    s.units.add(Unit('wolf', 4, 4, 100, friendly: true));
    s.units.add(Unit('skeleton', 4, 4, 0));
    expect(s.combatLesson, isNull);
    s.units.add(foe..x = 11);
    expect(s.combatLesson, isNull);
    foe.x = 5;
    expect(s.combatLesson, CombatLesson.mark);
    s.x = 90;
    foe.x = 91;
    expect(s.combatLesson, isNull);
  });

  test(
    'Las decisiones, avisos, interiores, jefes y caídas ceden la pantalla',
    () {
      final s = _duel();
      s.choices.add('Elegir');
      expect(s.combatLesson, isNull);
      s.choices.clear();
      s.notifyAction('Santuario', NoticeAction.companions);
      expect(s.combatLesson, isNull);
      s.dismissNotice();
      s.inDungeon = true;
      expect(s.combatLesson, isNull);
      s.inDungeon = false;
      s.units.add(Unit('hydra', 10, 10, 200, boss: true));
      expect(s.combatLesson, isNull);
      s.units.removeLast();
      s.respawn = 2;
      expect(s.combatLesson, isNull);
      s.respawn = 0;
      expect(s.combatLesson, CombatLesson.mark);
      s.altarHp = 0;
      expect(s.combatLesson, isNull);
    },
  );
}
