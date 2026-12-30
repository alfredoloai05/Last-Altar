import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/domain/workshop.dart';
import 'package:last_altar/game/simulation.dart';

Simulation campaign() => Simulation(seed: 414, difficulty: 'Héroe');
Workshop stocked() {
  final s = campaign();
  s.resources.updateAll((_, v) => 1000);
  return Workshop(s);
}

Workshop reload(Workshop w) =>
    Workshop(Simulation.fromJson(jsonDecode(jsonEncode(w.s.toJson()))));

void main() {
  test(
    'la hoja corrupta no resucita al guardián si recibe un golpe mortal en el mismo paso',
    () {
      final w = stocked();
      w.craft(9);
      final s = w.s..hp = 2;
      s.units.add(Unit('golem', 1, 2, 700));
      expect(s.attack(), isTrue);
      s.step(1 / 30);
      expect(w.value('hits'), 1);
      expect(s.respawn, 6);
      expect(s.hp, 0);
      w.tick();
      expect(s.hp, 0);
      expect(s.respawn, 6);
      expect(w.bag.single['life'], 99);
    },
  );

  test(
    'la hoja cobra una vida por golpe acumulado, hasta agotar la durabilidad',
    () {
      final w = stocked();
      w.craft(9);
      final s = w.s
        ..x = 5
        ..y = 5;
      s.units.add(Unit('golem', 5, 6, 700)..cd = 30);
      for (int i = 0; i < 4; i++) {
        expect(s.attack(), isTrue);
        s.step(.5);
      }
      final hits = w.value('hits');
      expect(hits, greaterThan(1));
      w.tick();
      expect(s.hp, s.maxHp - hits);
      expect(w.bag.single['life'], 100 - hits);
      w.tick();
      expect(s.hp, s.maxHp - hits);
      w.bag.single['life'] = 1;
      expect(s.attack(), isTrue);
      s.step(2);
      w.tick();
      expect(s.hp, s.maxHp - hits - 1);
      expect(w.bag.single['life'], 0);
      expect(w.d['weapon'], 'Puños');
    },
  );

  test('se reparten tres puntos por nivel, sin modificar la afinidad', () {
    final s = campaign();
    s
      ..gainXp(s.xpNext)
      ..choose(0);
    final w = Workshop(s);
    expect(w.points, 3);
    w.allocate('afinidad');
    expect(w.points, 3);
    w.allocate('Vitalidad');
    w.allocate('Inteligencia');
    w.allocate('Destreza');
    expect(w.points, 0);
    expect(s.hp, 128);
    expect(s.maxHp, 128);
    expect(s.energy, 106);
    expect(s.maxEnergy, 106);
    expect(w.d['crit'], 2);
    expect(s.affinity, 0);
    w.allocate('Fuerza');
    expect(w.value('Fuerza'), 0);
    final resumed = reload(w);
    expect(resumed.points, 0);
    expect(resumed.s.hp, 128);
  });

  test(
    'los ocho atributos se traducen en modificadores del combate y la mochila',
    () {
      final w = stocked();
      w.s.level = 6;
      for (final k in attributes) w.allocate(k);
      w.allocate('Fuerza');
      w.allocate('Fuerza');
      expect(w.space, 7);
      expect(w.d['haste'], 4);
      expect(w.d['bonusDamage'], 6);
      expect(w.d['regen'], .12);
      expect(w.d['magic'], 3);
      expect(w.d['armor'], 1);
      expect(w.d['engineering'], 5);
      expect(w.d['luck'], 3);
    },
  );

  test(
    'cada plano consume su receta, otorga experiencia y equipa el primer objeto',
    () {
      for (int id = 1; id < 12; id++) {
        final w = stocked();
        final cost = w.recipe(id);
        expect(w.craft(id), contains(classes[id]));
        for (final entry in cost.entries)
          expect(w.s.resources[entry.key], 1000 - entry.value);
        expect(w.bag.single['equipped'], isTrue);
        expect(w.s.xp, 6);
        expect(w.equipped(types.indexOf(w.slot(id)))?['id'], id);
      }
      final w = Workshop(campaign());
      expect(w.craft(0), contains('desconocido'));
      expect(w.craft(12), contains('desconocido'));
      w.s.resources['iron'] = 0;
      final stock = {...w.s.resources};
      expect(w.craft(4), contains('materiales'));
      expect(w.s.resources, stock);
      expect(w.bag, isEmpty);
    },
  );

  test('cambiar de arma deja intactos la coraza y el talismán', () {
    final w = stocked();
    for (final id in [4, 1, 10, 11]) w.craft(id);
    expect(w.d['weapon'], 'Arco');
    expect(w.d['range'], 4.5);
    expect(w.d['armor'], greaterThan(0));
    expect(w.d['magic'], greaterThan(0));
    w.equip(w.bag[1]);
    expect(w.d['weapon'], 'Espada');
    expect(w.bag.first['equipped'], isFalse);
    expect(w.equipped(1)?['id'], 10);
    expect(w.equipped(2)?['id'], 11);
    w.equip(w.bag[1]);
    expect(w.d['weapon'], 'Puños');
    expect(w.equipped(0), isNull);
    w.equip(<String, dynamic>{});
    expect(w.equipped(0), isNull);
  });

  test('el desgaste refleja golpes reales, persiste y se puede reparar', () {
    final w = stocked();
    w.craft(9);
    final item = w.bag.single;
    item['life'] = 1;
    w.s.units.add(Unit('skeleton', 1, 2, 250)..cd = 10);
    expect(w.s.attack(), isTrue);
    w.s.step(.05);
    expect(w.d['hits'], 1);
    w.tick();
    expect(w.s.hp, 119);
    expect(item['life'], 0);
    expect(w.d['weapon'], 'Puños');
    final r = reload(w)..tick();
    expect(r.bag.single['life'], 0);
    r.s.resources['iron'] = 0;
    expect(r.repair(r.bag.single), contains('hierro'));
    r.s.resources['iron'] = 2;
    expect(r.repair(r.bag.single), contains('reparada'));
    expect(r.d['weapon'], 'Hoja corrupta');
    expect(r.bag.single['life'], 100);
    expect(r.repair(r.bag.single), contains('intacta'));
  });

  test(
    'mejorar no permite saltar rangos, duplicar objetos ni superar mítica',
    () {
      final w = stocked();
      w.s.day = 31;
      w.craft(2);
      final item = w.bag.single;
      final power = item['power'];
      w.s.resources['crystal'] = 0;
      expect(w.improve(item), contains('materiales'));
      expect(item['rank'], 0);
      w.s.resources['crystal'] = 100;
      for (int i = 1; i <= 5; i++) {
        expect(w.improve(item), contains('completada'));
        expect(item['rank'], i);
      }
      expect(item['power'], power + 20);
      expect(w.improve(item), contains('máximo'));
      expect(w.bag, hasLength(1));
    },
  );

  test('botín pendiente con mochila llena y reliquias únicas de mazmorra', () {
    final w = stocked();
    for (int i = 0; i < 6; i++) w.create(1, 0);
    expect(w.craft(2), contains('mochila'));
    w.d['chests'] = 1;
    w.d['relics'] = 1;
    w.tick();
    expect(w.bag, hasLength(6));
    expect(w.buy(3), contains('espacio'));
    w.expand(false);
    expect(w.space, 9);
    final r = reload(w)..tick();
    expect(r.bag, hasLength(8));
    expect(r.bag[6]['id'], 12);
    expect(r.bag[6]['rank'], 1);
    r.tick();
    expect(r.bag, hasLength(8));
    expect(r.value('claimedrelics'), 1);
    expect(r.value('claimedchests'), 1);
    r.expand(true);
    expect(r.value('tools'), 1);
    r.s.resources['wood'] = 0;
    expect(r.expand(true), contains('recursos'));
  });

  test(
    'las ofertas diarias son estables y el precio se descuenta una sola vez',
    () {
      final w = stocked();
      expect(w.trader, isTrue);
      expect(w.offers, reload(w).offers);
      final (key, quantity, price) = w.offers.first;
      expect(w.buy(0), contains('completada'));
      expect(w.s.resources['gold'], 1000 - price);
      expect(w.s.resources[key], 1000 + quantity);
      expect(w.buy(8), contains('no disponible'));
      expect(w.buy(3), contains('Adquiriste'));
      expect(w.bag.first['rank'], 0);
      expect(w.buy(3), contains('Agotado'));
      w.s.day = 25;
      w.d['village'] = 1;
      expect(w.rareTrader, isTrue);
      w.buy(3);
      expect(w.bag.last['rank'], 4);
      w.equip(w.bag.last);
      expect(w.sell(w.bag.last), contains('Desequipa'));
      w.equip(w.bag.last);
      expect(w.sell(w.bag.last), contains('Venta'));
      expect(w.bag, hasLength(1));
      w.s.resources['gold'] = 0;
      expect(w.buy(1), contains('insuficiente'));
      w.s.night = true;
      expect(w.trader, isFalse);
      expect(w.buy(0), contains('se fue'));
      w.s.night = false;
      w.s.inDungeon = true;
      expect(w.trader, isFalse);
    },
  );

  test('las misiones del mercader solo se pagan al completarlas', () {
    final w = stocked();
    w.s.resources['herb'] = 0;
    expect(w.errand(), contains('Necesitas'));
    expect(w.s.resources['iron'], 1000);
    w.s.resources['herb'] = 5;
    expect(w.errand(), contains('provisiones'));
    expect(w.errand(), contains('Ya completaste'));
    expect(w.s.resources['gold'], 1028);
    expect(w.s.resources['divine'], 1001);
    expect(w.s.xp, 20);
  });

  test(
    'cada pacto consume un precio diferente y cada tercero invoca un jefe',
    () {
      final w = stocked();
      expect(w.offer(-1), isFalse);
      expect(w.offer(0), isTrue);
      expect(w.s.hp, 108);
      expect(w.offer(1), isTrue);
      expect(w.s.resources['wood'], 920);
      expect(w.offer(2), isFalse);
      w.d['learned'].add('Furia');
      expect(w.offer(2), isTrue);
      expect(w.d['learned'], isEmpty);
      expect(w.s.bossAlive, isTrue);
      expect(w.offer(3), isFalse);
      w.s.affinity = 100;
      expect(w.offer(3), isFalse);
      w.s.affinity = 35;
      expect(w.offer(3), isTrue);
      expect(w.s.affinity, 15);
      expect(w.offer(4), isTrue);
      expect(w.s.altarHp, 800);
      expect(w.offer(5), isTrue);
      expect(w.d['armor'], -3);
      expect(w.offer(6), isFalse);
      w.create(5, 3);
      w.equip(w.bag.last);
      expect(w.offer(6), isFalse);
      w.equip(w.bag.last);
      expect(w.offer(6), isTrue);
      expect(w.bag, isEmpty);
      expect(w.value('pacts'), 7);
      expect(w.s.resources['void'], 1014);
      final r = reload(w);
      expect(r.value('pacts'), 7);
      expect(r.s.bossAlive, isTrue);
    },
  );

  test(
    'se rechaza un sacrificio si puede destruir el altar o durante una incursión',
    () {
      final w = stocked();
      w.s.altarHp = 200;
      expect(w.offer(4), isFalse);
      w.s.inDungeon = true;
      expect(w.offer(0), isFalse);
      expect(w.value('pacts'), 0);
      w.s.inDungeon = false;
      w.s.maxHp = 30;
      expect(w.offer(0), isFalse);
      w.s.resources['wood'] = 0;
      expect(w.offer(1), isFalse);
      for (int i = 0; i < 3; i++) expect(w.offer(5), isTrue);
      expect(w.offer(5), isFalse);
    },
  );
}
