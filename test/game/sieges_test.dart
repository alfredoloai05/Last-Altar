import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/domain/story.dart';
import 'package:last_altar/game/simulation.dart';

Simulation _save(Simulation s) =>
    Simulation.fromJson(jsonDecode(jsonEncode(s.toJson())));

Simulation _arena(String boss) {
  final s = Simulation(seed: 417, difficulty: 'Héroe')
    ..maxHp = 1000
    ..hp = 1000;
  s.extra.addAll({'range': 7.0, 'weapon': 'Arco'});
  s.units.add(Unit(boss, 5, 1, 10000, boss: true)..special = 0);
  return s;
}

void main() {
  test(
    'Los hitos coincidentes anuncian un solo jefe y la entrada sigue siendo omitible',
    () {
      for (final day in const {
        5: 'minotaur',
        10: 'hydra',
        25: 'medusa',
        50: 'hades',
        75: 'poseidon',
        100: 'titan',
        150: 'zeus',
        200: 'titan',
        300: 'abyss',
      }.entries) {
        final s = Simulation(seed: 21, difficulty: 'Héroe')
          ..day = day.key
          ..summonBoss()
          ..summonBoss();
        expect(s.units.single.type, day.value);
        if (day.key % 25 == 0) {
          expect(s.omenHint, contains(Unit.names[day.value]));
        }
        expect(s.showingBoss, isTrue);
        s.skipAnnouncement();
        expect(s.showingBoss, isFalse);
      }
    },
  );

  test(
    'La marea permanece en la zona anunciada y no altera el terreno base',
    () {
      final s = _arena('poseidon')..step(.3);
      final loaded = _save(s);
      expect(loaded.units.first.wind, greaterThan(0));
      expect(loaded.buildIssue('wall', 0, 1), isNull);
      loaded.step(1.3);
      final field = loaded.siegeField!;
      expect((field.tx, field.ty), (1, 1));
      expect(loaded.buildIssue('wall', 0, 1), contains('marea'));
      final free = _save(loaded);
      free.units.first.siege!.field = 0;
      final start = loaded.x;
      for (final sim in [free, loaded]) {
        sim.move(1, 0);
        sim.step(.20);
      }
      expect(loaded.x - start, closeTo((free.x - start) * .45, 1e-6));
      final recovered = _save(loaded)..step(2.4);
      expect(recovered.siegeField, isNull);
      expect(recovered.buildIssue('wall', 0, 1), isNull);
    },
  );

  test(
    'Un golpe a Hades durante la carga sella la tumba y evita otra baja',
    () {
      final s = _arena('hades')..step(.2);
      expect(s.attack(), isTrue);
      expect(s.units.first.siege!.interrupted, isTrue);
      final loaded = _save(s)..step(1.41);
      expect(loaded.units, hasLength(1));
      expect(loaded.units.single.coreOpen, isTrue);
    },
  );

  test('Solo resucita un caído real, sin duplicar experiencia ni bajas', () {
    final s = _arena('hades');
    s.units.add(
      Unit('archer', 2, 1, 1)
        ..poison = 1
        ..hp = .01,
    );
    s.step(.2);
    final xp = s.xp;
    expect(s.kills, 1);
    expect(s.units.single.siege!.shade, 'archer');
    final loaded = _save(s)..step(1.41);
    final raised = loaded.units.last;
    expect(raised.raised, isTrue);
    expect(raised.type, 'archer');
    expect(raised.hp, closeTo(raised.maxHp * .45, .001));
    final late = _save(loaded);
    late.units.last
      ..hp = .01
      ..poison = 1;
    late.step(.1);
    expect(late.kills, 1);
    expect(late.xp, xp);
    expect(late.units.single.siege!.shade, isNull);
  });

  test(
    'El compañero petrificado conserva su identidad y se libera al golpear a Medusa',
    () {
      final s = _arena('medusa');
      s.units.single.rank = 25;
      expect(s.recruit('eagle'), isTrue);
      expect(s.assign(s.pets.single, 'Permanecer'), isTrue);
      final before = s.pets.single.hp;
      s.step(1.6);
      expect(s.pets.single.hp, before);
      expect(s.petrified(s.pets.single), isTrue);
      final loaded = _save(s);
      final pet = loaded.pets.single;
      expect(loaded.callUnavailable(pet), contains('Medusa'));
      expect(loaded.attack(), isTrue);
      expect(loaded.petrified(pet), isFalse);
      expect(loaded.pets.single, same(pet));
      expect(pet.order, 'Permanecer');
    },
  );

  test(
    'Cronos ralentiza la recarga local sin detener el reloj de la campaña',
    () {
      final s = _arena('titan')..step(1.6);
      s.cooldowns[0] = 2;
      final outside = _save(s)..x = 7;
      for (final sim in [s, outside]) sim.step(.4);
      expect(s.cooldowns[0], closeTo(1.84, .001));
      expect(outside.cooldowns[0], closeTo(1.6, .001));
      expect(s.phaseLeft, closeTo(outside.phaseLeft, .001));
    },
  );

  test(
    'Bloquear el rayo dentro de su aviso protege la torre con y sin guardia',
    () {
      for (final army in [false, true]) {
        final s = _arena('zeus');
        s.structures.add(Structure('archer', 1, 0, 500));
        if (army) {
          s.resources.updateAll((_, _) => 200);
          s.extra['folk'] = <String, dynamic>{'doros': <String, dynamic>{}};
          s.structures.addAll([
            Structure('house', -3, -2, 140),
            Structure('barracks', 2, 2, 140),
          ]);
          expect(s.welcome(Settler.doros), isTrue);
          expect(s.setWork(Settler.doros, s.structures.last), isTrue);
          expect(
            s.organizeGuard(Settler.doros, role: GuardRole.archer, squad: 1),
            isTrue,
          );
        }
        s.night = true;
        s.step(1.35);
        expect((s.units.first.tx, s.units.first.ty), (1, 0));
        final noGuard = _save(s)..step(.25);
        expect(noGuard.structures[1].hp, lessThan(500));
        final block = _save(s)
          ..block()
          ..step(.25);
        expect(block.structures[1].hp, 500);
        expect(block.units.single.coreOpen, isTrue);
        if (army) expect(block.guardReady(Settler.doros), isTrue);
      }
    },
  );

  test('La grieta silencia las defensas y se cierra al golpear al Vacío', () {
    final s = _arena('abyss');
    final tower = Structure('archer', 1, 0, 500)..cd = 4;
    s.structures.add(tower);
    s.step(1.6);
    final remaining = tower.cd;
    s.step(.35);
    expect(tower.cd, remaining);
    expect(s.buildIssue('wall', 0, 1), contains('grieta'));
    final r = _save(s);
    expect(r.attack(), isTrue);
    r.step(.2);
    expect(r.siegeField, isNull);
    expect(r.structures.last.cd, lessThan(remaining));
  });

  test(
    'Cada familia da su premio una vez y el campo termina al derrotarla',
    () {
      for (final kind in Siege.values) {
        final s = _arena(kind.name)..step(1.6);
        final before = s.resources[kind.resource]!;
        s.units.first.hp = .01;
        expect(s.attack(), isTrue);
        final r = _save(s)
          ..skipAnnouncement()
          ..step(.2);
        expect(r.victoriesAgainst(kind.name), 1);
        expect(
          r.resources[kind.resource],
          greaterThanOrEqualTo(before + kind.amount),
        );
        expect(r.siegeField, isNull);
        expect(r.bosses, 1);
      }
    },
  );

  test(
    'El oráculo y Atenea conceden margen, los Custodios acortan la grieta y la historia sigue',
    () {
      final s = Simulation(seed: 41, difficulty: 'Héroe')..day = 101;
      final story = Chronicle(s);
      while (story.current!.id != 'dawn') {
        final id = story.current!.id;
        expect(
          story.choose(
            id,
            const {'oracle', 'devastator', 'abyss'}.contains(id) ? 1 : 0,
          ),
          isTrue,
        );
      }
      expect(story.choose('dawn', 0), isTrue);
      final r = _save(s);
      r.units.add(Unit('medusa', 4, 1, 500, boss: true)..special = 0);
      r.step(1 / 30);
      expect(r.units.single.wind, closeTo(1.9, .001));
      r.units
        ..clear()
        ..add(Unit('abyss', 4, 1, 500, boss: true)..special = 0);
      r.step(1.75);
      expect(r.siegeField!.siege!.field, lessThanOrEqualTo(1.35));
      expect(r.over, isFalse);
      expect(Chronicle(r).ending, isNotNull);
    },
  );
}
