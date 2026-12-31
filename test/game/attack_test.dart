import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/game/simulation.dart';

Simulation _game() =>
    Simulation(seed: 579, difficulty: 'Héroe')..extra['weapon'] = 'Espada';
Simulation _resume(Simulation s) =>
    Simulation.fromJson(jsonDecode(jsonEncode(s.toJson())));
Unit _target(double x, double y) => Unit('skeleton', x, y, 900)..cd = 60;

void main() {
  test('el indicador de alcance coincide con la víctima del golpe', () {
    final s = _game();
    final a = _target(1 + s.attackRange, 1);
    final b = _target(1, 1 + s.attackRange);
    final friend = _target(1, 1)..friendly = true;
    s.units.addAll([friend, a, b]);
    expect(s.attackTarget, same(a));
    b.y -= .01;
    expect(s.attackTarget, same(b));
    expect(s.attack(), isTrue);
    expect(b.hp, lessThan(b.maxHp));
    expect(a.hp, a.maxHp);
    expect(friend.hp, friend.maxHp);
    b.hp = 0;
    expect(s.attackTarget, same(a));
    a.x += .01;
    expect(s.attackTarget, isNull);
    s.respawn = 2;
    a.x = s.x;
    expect(s.attackTarget, isNull);
  });

  test('ni acercarse ni esperar producen un ataque básico', () {
    final s = _game();
    final u = _target(2, 1);
    s.units.add(u);
    s.target(2, 1);
    s.step(3);
    expect(s.moving, isFalse);
    expect(u.hp, u.maxHp);
    expect(s.extra['hits'], 0);
    expect(s.ultimate, 0);
    expect(s.attackProgress, 1);

    expect(s.attack(), isTrue);
    expect(s.extra['hits'], 1);
    expect(u.hp, lessThan(u.maxHp));
    final after = u.hp;
    expect(s.attackProgress, 0);
    expect(s.attackCooldown, s.attackInterval);
    s.step(s.attackInterval / 2);
    expect(s.attackProgress, closeTo(.5, 1e-8));
    expect(s.attack(), isFalse);
    s.step(6);
    expect(s.attackCooldown, 0);
    expect(s.attackProgress, 1);
    expect(u.hp, after);
    expect(s.extra['hits'], 1);
  });

  test(
    'el golpe al aire conserva dirección y no paga desgaste ni da carga',
    () {
      final s = _game()
        ..move(0, -1)
        ..step(.10)
        ..move(0, 0);
      final far = _target(s.x, s.y - s.attackRange - .01);
      s.units.add(far);
      final rng = s.toJson()['rng'];
      expect(s.attack(), isTrue);
      final miss = s.shots.single as HeroStrike;
      expect(miss.landed, isFalse);
      expect(miss.tx, s.x);
      expect(miss.ty, closeTo(s.y - s.attackRange, 1e-8));
      expect(s.toJson()['rng'], rng);
      expect(s.attack(), isFalse);
      expect(s.extra['hits'], 0);
      expect(s.ultimate, 0);
      far.y = s.y - 1;
      s.step(1);
      expect(far.hp, far.maxHp);
      expect(s.attack(), isTrue);
      expect(far.hp, lessThan(far.maxHp));
      expect(s.ultimate, greaterThan(0));
    },
  );

  test(
    'al caminar, se orienta al hostil vivo más cercano sin cancelar la ruta',
    () {
      final s = _game()..target(3, 1);
      final dead = _target(1, 1)..hp = 0;
      final pet = Unit('wolf', 1, 1, 50, friendly: true);
      final close = _target(1, 1.9);
      final far = _target(2.4, 1);
      s.units.addAll([far, pet, dead, close]);
      expect(s.attack(), isTrue);
      expect((s.facingX, s.facingY), (0, 1));
      expect(close.hp, lessThan(close.maxHp));
      expect(far.hp, far.maxHp);
      expect(pet.hp, pet.maxHp);
      expect(s.moving, isTrue);
      s.step(.1);
      expect(s.x, greaterThan(1));
      expect(s.extra['hits'], 1);
    },
  );

  test(
    'tercer impacto potenciado y reinicio al fallar o dejar pasar tiempo',
    () {
      final s = _game();
      final u = _target(2, 1);
      s.units.add(u);
      void hit(int combo) {
        final before = u.hp;
        expect(s.attack(), isTrue);
        final effect = s.shots.single as HeroStrike;
        expect(effect.combo, combo);
        final base = 20 + (s.extra['bonusDamage'] as num? ?? 0);
        final expected =
            base * (combo == 3 ? 1.45 : 1) * (effect.critical ? 1.85 : 1);
        expect(before - u.hp, closeTo(expected, 1e-8));
        s.step(s.attackInterval);
      }

      hit(1);
      hit(2);
      hit(3);
      hit(1);
      s.units.clear();
      s.attack();
      s.step(s.attackInterval);
      s.units.add(u);
      hit(1);
      s.step(1);
      hit(1);
    },
  );

  test('la recarga y la animación se restauran sin volver a infligir daño', () {
    final s = _game();
    s.units.add(_target(1, 2));
    s.attack();
    s.step(.1);
    final r = _resume(s);
    expect(r.toJson(), s.toJson());
    expect(r.shots.single, isA<HeroStrike>());
    expect(r.attack(), isFalse);
    final after = r.units.single.hp;
    r.step(3);
    expect(r.units.single.hp, after);
    expect(r.extra['hits'], 1);
    expect((r.facingX, r.facingY), (0, 1));

    final legacy = r.toJson()
      ..remove('facingX')
      ..remove('facingY');
    final restored = Simulation.fromJson(legacy);
    expect((restored.facingX, restored.facingY), (1, 0));
    expect(restored.attack(), isTrue);
  });

  test('alcance, proyectil y cadencia cambian con el equipo', () {
    final s = _game();
    final u = _target(6, 1);
    s.units.add(u);
    s.attack();
    expect(u.hp, u.maxHp);
    s.step(s.attackInterval);
    final base = s.attackInterval;
    s.extra.addAll({'weapon': 'Arco', 'range': 6.5, 'haste': 40});
    expect(s.attackInterval, lessThan(base));
    expect(s.attack(), isTrue);
    final shot = s.shots.single as HeroStrike;
    expect(shot.type, 'arrow');
    expect(shot.melee, isFalse);
    expect(shot.landed, isTrue);
    expect(u.hp, lessThan(u.maxHp));
    s.extra['weapon'] = 'Puños';
    expect(shot.weapon, 'Arco');
  });

  test(
    'los bloqueos de la simulación impiden tanto daño como gestos al aire',
    () {
      for (final s in [
        _game()..respawn = 2,
        _game()..hp = 0,
        _game()..altarHp = 0,
        _game()..over = true,
        _game()..choices = ['Elige'],
        _game()..summonBoss(),
      ]) {
        final before = s.toJson();
        expect(s.attack(), isFalse);
        expect(s.toJson(), before);
      }
    },
  );

  test('el ataque manual en una mazmorra no avanza el reloj exterior', () {
    final s = _game()
      ..x = 13
      ..y = -2
      ..target(13, -2)
      ..step(.1);
    expect(s.inDungeon, isTrue);
    final remaining = s.phaseLeft;
    final u = _target(s.x + 1, s.y);
    s.units
      ..clear()
      ..add(u);
    s.step(1);
    expect(u.hp, u.maxHp);
    expect(s.attack(), isTrue);
    expect(u.hp, lessThan(u.maxHp));
    expect(s.phaseLeft, remaining);
    s.returnHome();
    expect(s.inDungeon, isFalse);
    expect(s.shots.whereType<HeroStrike>(), isEmpty);
  });

  test(
    'el aviso de compañeros sobrevive a una subida de nivel en el desafío',
    () {
      final s = _game();
      s.xp = s.xpNext - 1;
      s.units.add(Unit('wolf', 2, 1, 1)..order = 'Desafío');
      s.attack();
      expect(s.kills, 1);
      expect(s.choices, hasLength(3));
      s.choose(0);
      expect(s.noticeAction, NoticeAction.companions);
    },
  );
}
