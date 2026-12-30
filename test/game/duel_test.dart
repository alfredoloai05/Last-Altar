import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/game/simulation.dart';

Simulation _duel([String weapon = 'Espada']) =>
    Simulation(seed: 579, difficulty: 'Héroe')
      ..x = 4
      ..y = 4
      ..extra['weapon'] = weapon;

Simulation _resume(Simulation s) =>
    Simulation.fromJson(jsonDecode(jsonEncode(s.toJson())));

Unit _foe(double x, double y) => Unit('skeleton', x, y, 900)..cd = 60;

void main() {
  test(
    'Marcar da prioridad dentro del alcance sin ordenar ataques ni viajes',
    () {
      final s = _duel();
      final near = _foe(4, 4.7), marked = _foe(5, 4);
      final pet = Unit('wolf', 4, 4, 300, friendly: true);
      s.units.addAll([near, marked, pet]);
      expect(s.markEnemy(pet), isFalse);
      expect(s.markEnemy(_foe(4, 4)), isFalse);
      expect(s.markEnemy(marked), isTrue);
      expect(s.attackTarget, same(marked));
      expect(s.targetX, isNull);
      expect(s.shots, isEmpty);
      expect(s.attack(), isTrue);
      expect(marked.hp, lessThan(marked.maxHp));
      expect(near.hp, near.maxHp);
      marked.x = 9;
      expect(s.attackTarget, same(near));
      expect(s.aimTarget(8), same(marked));
      s.cast(1);
      expect(s.shots.last.tx, marked.x);
      expect(near.hp, near.maxHp);
      s.markEnemy(marked);
      expect(s.markedEnemy, isNull);
      marked.hp = 0;
      expect(s.markEnemy(marked), isFalse);
    },
  );

  test(
    'Carga en tiempo de juego, cancelación y un único consumo al acertar',
    () {
      final s = _duel();
      final foe = _foe(5, 4);
      s.units.add(foe);
      expect(s.beginCharge(), isTrue);
      expect(s.beginCharge(), isFalse);
      s.step(Combat.chargeTime / 2);
      expect(s.chargeProgress, closeTo(.5, .001));
      expect(s.releaseCharge(), isFalse);
      expect(s.attackProgress, 1);
      s.beginCharge();
      s.step(1);
      expect(s.chargeReady, isTrue);
      expect(foe.hp, foe.maxHp);
      expect(_resume(s).releaseCharge(), isFalse);
      expect(s.releaseCharge(), isTrue);
      expect(s.releaseCharge(), isFalse);
      expect(s.energy, s.maxEnergy - Combat.chargeCost);
      expect(s.extra['hits'], 1);
      final impact = s.impacts.single;
      expect(impact.damage, (foe.maxHp - foe.hp).round());
      expect(impact.hero, isFalse);
      final restored = _resume(s);
      expect((restored.shots.single as HeroStrike).charged, isTrue);
      expect(restored.impacts, isEmpty);
      expect(restored.units.single.hp, foe.hp);
      s.step(1);
      expect(s.impacts, isEmpty);
      s.energy = 1;
      expect(s.beginCharge(), isFalse);
    },
  );

  test('El contraataque conserva el atajo de la recompensa de un desafío', () {
    final s = _duel()
      ..units.add(Unit('wolf', 5, 4, 1)..order = 'Desafío')
      ..block()
      ..step(.05);
    expect(s.kills, 1);
    expect(s.noticeAction, NoticeAction.companions);
  });

  test('La fase del jefe deja de advertir al morir, incluso tras guardar', () {
    final s = _duel()
      ..units.add(
        Unit('hydra', 5, 4, 100, boss: true)
          ..hp = 1
          ..special = 0,
      )
      ..step(.03);
    expect(s.message, contains('Furia'));
    expect(s.shots.single.type, 'warn');
    for (final duel in [_resume(s), s]) {
      duel.attack();
      expect(duel.bosses, 1);
      expect(duel.shots.any((s) => s.type == 'warn'), isFalse);
      expect(duel.message, isNot(contains('Furia')));
    }
  });

  test('Un contraataque mortal evita la regeneración de la hidra', () {
    final hydra = Unit('hydra', 5, 4, 350, boss: true)
      ..wind = .01
      ..tx = 4
      ..ty = 4
      ..hp = 1;
    final s = _duel()
      ..units.add(hydra)
      ..block()
      ..step(.03);
    expect(s.bosses, 1);
    expect(hydra.hp, 0);
    expect(s.bossAlive, isFalse);
  });

  test('Soltar al aire o cancelar no consume energía ni desgaste', () {
    final s = _duel()..beginCharge();
    s.step(.8);
    expect(s.releaseCharge(), isTrue);
    expect(s.extra['hits'], 0);
    expect(s.energy, s.maxEnergy);
    expect((s.shots.single as HeroStrike).landed, isFalse);
    s.beginCharge();
    s.block();
    expect(s.charging, isFalse);
    expect(s.releaseCharge(), isFalse);
    s.beginCharge();
    s.choices = ['Decidir'];
    expect(s.releaseCharge(), isFalse);
    expect(s.beginCharge(), isFalse);
    expect(s.dodge(), isFalse);
  });

  test('Esquivar cancela el viaje, respeta colisiones y comparte recarga', () {
    final s = _duel()..target(4, 5);
    s.structures.add(Structure('wall', 5, 4, 100));
    s.step(.01);
    expect(s.dodge(1, 0), isTrue);
    expect(s.targetX, isNull);
    expect(s.dodge(0, 1), isFalse);
    s.block();
    expect(s.guard, 0);
    s.step(.22);
    expect(s.x, lessThan(4.5));
    expect(s.invulnerable, greaterThan(0));
    s.step(2.1);
    expect(s.invulnerable, 0);
    expect(s.dodge(double.nan, 1), isFalse);
    expect(s.dodge(1, 1), isTrue);
    s.step(.22);
    expect(s.x, lessThan(4.5));
  });

  test(
    'La esquiva evita daño y drenaje, y se reanuda sin un segundo impulso',
    () {
      final s = _duel()
        ..units.add(Unit('warlock', 3, 4, 400))
        ..dodge(1, 0)
        ..step(.09);
      expect(s.hp, s.maxHp);
      expect(s.energy, s.maxEnergy);
      expect(s.dodging, isTrue);
      final restored = _resume(s)..step(.13);
      s.step(.13);
      expect(s.dodging, isFalse);
      expect(restored.toJson(), s.toJson());
      expect(s.x, closeTo(6.2, .001));
      expect(s.y, 4);
      s.step(1.8);
      expect(s.hp, lessThan(s.maxHp));
      expect(s.impacts.any((i) => i.hero), isTrue);
    },
  );

  test(
    'El tercer corte de espada remata al objetivo y respeta a los aliados',
    () {
      final s = _duel();
      final primary = _foe(5, 4), beside = _foe(4, 5);
      final pet = Unit('wolf', 3, 4, 300, friendly: true)..cd = 60;
      s.units.addAll([primary, beside, pet]);
      for (int i = 0; i < 2; i++) {
        expect(s.attack(), isTrue);
        s.step(s.attackInterval);
      }
      expect(beside.hp, beside.maxHp);
      primary.hp = 130;
      expect(s.canFinish(primary), isTrue);
      s.attack();
      expect(primary.hp, 0);
      expect(s.kills, 1);
      expect(beside.hp, lessThan(beside.maxHp));
      expect(pet.hp, pet.maxHp);
      expect((s.shots.single as HeroStrike).execution, isTrue);
      expect(
        s.impacts.any((i) => i.execution && i.corpse == 'skeleton'),
        isTrue,
      );
    },
  );

  test(
    'El avance de la lanza y el empuje del escudo respetan las murallas',
    () {
      final lance = _duel('Lanza')
        ..extra['range'] = 2.7
        ..structures.add(Structure('wall', 5, 4, 100))
        ..beginCharge()
        ..step(.7)
        ..units.add(_foe(6.2, 4));
      expect(lance.releaseCharge(), isTrue);
      expect(lance.x, inExclusiveRange(4, 4.5));
      final shield = _duel('Espada y escudo')
        ..structures.add(Structure('wall', 6, 4, 100))
        ..units.add(Unit('skeleton', 5, 4, 150))
        ..block()
        ..step(.05);
      expect(shield.hp, shield.maxHp);
      expect(shield.units.single.x, inExclusiveRange(5, 5.5));
      expect(shield.units.single.hp, lessThan(150));
    },
  );

  test(
    'El rayo del arma divina encadena y el retorno cancela las acciones locales',
    () {
      final s = _duel('Poder divino')
        ..extra['range'] = 4.5
        ..beginCharge()
        ..step(1);
      final target = _foe(6, 4), near = _foe(7, 4), far = _foe(9, 5);
      s.units.addAll([target, near, far]);
      s.markEnemy(target);
      expect(s.releaseCharge(), isTrue);
      expect(near.hp, lessThan(near.maxHp));
      expect(far.hp, far.maxHp);
      expect(s.impacts, hasLength(2));
      s.dodge(1, 0);
      s.beginCharge();
      s.resources['crystal'] = 5;
      s.returnHome();
      expect(s.dodging, isFalse);
      expect(s.charging, isFalse);
      expect(s.markedEnemy, isNull);
      expect(s.impacts, isEmpty);
    },
  );

  test('Los jefes son inmunes al remate y al empuje de escudo', () {
    final s = _duel('Espada y escudo')..beginCharge();
    s.step(1);
    final boss = Unit('hydra', 5, 4, 2000, boss: true)..hp = 200;
    s.units.add(boss);
    expect(s.canFinish(boss, charged: true), isFalse);
    expect(s.releaseCharge(), isTrue);
    expect(boss.hp, inExclusiveRange(0, 200));
    expect(boss.x, 5);
    s.units.clear();
    s.beginCharge();
    s.step(1);
    final enemy = _foe(5, 4);
    s.units.add(enemy);
    s.releaseCharge();
    expect(enemy.x, greaterThan(5));
  });

  test('La flecha cargada perfora a distancia sin dañar el flanco', () {
    final s = _duel('Arco')
      ..extra['range'] = 5
      ..beginCharge()
      ..step(.7);
    final row = [_foe(5, 4), _foe(8, 4), _foe(7, 5)];
    s.units.addAll(row);
    s.releaseCharge();
    expect(row[0].hp, lessThan(900));
    expect(row[1].hp, lessThan(900));
    expect(row[2].hp, 900);
    expect(s.extra['hits'], 1);
  });

  test(
    'El bastón alterna fuego, hielo y detonación. Las dagas rematan por detrás',
    () {
      final s = _duel('Bastón');
      final target = _foe(5, 4), flank = _foe(4, 5);
      s.units.addAll([target, flank]);
      s.attack();
      expect(s.shots.single.type, 'fire');
      s.step(s.attackInterval);
      s.attack();
      expect(target.slow, greaterThan(0));
      expect(flank.hp, flank.maxHp);
      s.step(s.attackInterval);
      s.attack();
      expect(target.slow, 0);
      expect(flank.hp, lessThan(flank.maxHp));
      final daggers = _duel('Dagas dobles');
      final prey = _foe(4, 5)..hp = 200;
      daggers.units.add(prey);
      expect(daggers.canFinish(prey), isTrue);
      daggers.attack();
      expect(prey.hp, 0);
    },
  );

  test('Golpes de área no saturan los indicadores ni duplican el desgaste', () {
    final s = _duel('Martillo')
      ..units.addAll(List.generate(120, (_) => _foe(4, 5)))
      ..attack();
    expect(s.impacts.length, lessThanOrEqualTo(20));
    expect(s.units.every((u) => u.hp < u.maxHp), isTrue);
    expect(s.extra['hits'], 1);
  });
}
