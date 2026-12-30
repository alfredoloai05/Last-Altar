import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/game/simulation.dart';
import 'package:last_altar/ui/companion_care.dart';

Simulation _game() => Simulation(seed: 405, difficulty: 'Héroe');
Simulation _load(Simulation s) =>
    Simulation.fromJson(jsonDecode(jsonEncode(s.toJson())));

Simulation _town() {
  final s = _game();
  s.resources.updateAll((k, v) => 100);
  expect(s.visit('village'), isTrue);
  s.step(6);
  expect(s.build('house', 2, 0), isTrue);
  expect(s.welcome(s.refugees.single), isTrue);
  return s;
}

void _dawn(Simulation s) {
  final day = s.day;
  s.night = true;
  s.step(.04);
  expect(s.day, day + 1);
  s.choose(0);
}

void main() {
  test(
    'Acoger cuesta suministros y requiere casa. Visitar dos veces no duplica',
    () {
      final s = _game();
      final original = Map.of(s.resources);
      expect(s.residents, isEmpty);
      expect(s.refugees, isEmpty);
      expect(s.rations, 0);
      expect(s.visit('village'), isTrue);
      s.step(6);
      final who = s.refugees.single;
      expect(s.welcome(who), isFalse);
      expect(s.resources, original);
      s.target(1, 1);
      s.step(6);
      s.visit('village');
      s.step(6);
      expect(s.refugees, [who]);
      expect(s.build('house', 2, 0), isTrue);
      expect(s.beds, 2);
      s.resources['gold'] = 3;
      expect(s.welcome(who), isFalse);
      expect(s.resources['herb'], original['herb']);
      s.resources['gold'] = 4;
      s.night = true;
      expect(s.welcome(who), isFalse);
      s.night = false;
      expect(s.welcome(who), isTrue);
      expect(s.welcome(who), isFalse);
      expect(s.resources['gold'], 0);
      expect(s.resources['herb'], 2);
      expect(_load(s).residents, [who]);
      expect(_load(s).refugees, isEmpty);
    },
  );

  test(
    'El trabajo es opcional, se conserva al mover y se pierde al destruir',
    () {
      final s = _town();
      final who = s.residents.single;
      expect(s.build('sawmill', -2, 0), isTrue);
      final mill = s.structures.last;
      s.step(1);
      expect(mill.cd, closeTo(23, .00001));
      expect(s.setWork(who, mill), isTrue);
      s.step(1);
      final rate = who.specialties.contains('sawmill') ? 1.25 : 1.1;
      expect(mill.cd, closeTo(23 - rate, .00001));
      expect(s.relocate(mill, 3, 0), isTrue);
      final copy = _load(s);
      final moved = copy.workplace(who)!;
      expect(moved.x, 3);
      expect(moved.cd, closeTo(23 - rate, .00001));
      final house = copy.structures[1];
      house.hp = 0;
      copy.step(.04);
      expect(copy.sheltered(who), isFalse);
      expect(copy.shift(moved), 0);
      expect(copy.build('house', 2, 0), isTrue);
      expect(copy.shift(moved), greaterThan(0));
      moved.hp = 0;
      copy.step(.04);
      expect(copy.workplace(who), isNull);
      expect(copy.residents, [who]);
    },
  );

  test(
    'El hambre suspende el trabajo sin gastar hierbas y se resuelve una vez',
    () {
      final s = _town();
      final who = s.residents.single;
      s.build('sawmill', -2, 0);
      final mill = s.structures.last;
      s.setWork(who, mill);
      s.day = 3;
      expect(s.shift(mill), 0);
      expect(s.resources['herb'], 98);
      expect(s.serveMeal(who), isTrue);
      expect(s.serveMeal(who), isFalse);
      expect(s.resources['herb'], 97);
      expect(s.shift(mill), greaterThan(0));
    },
  );

  test(
    'Se cosechan y consumen raciones al alba. Llegan visitantes al día 3',
    () {
      final s = _town();
      expect(s.build('farm', -2, 0), isFalse);
      _dawn(s);
      expect(s.build('farm', -2, 0), isTrue);
      expect(s.rations, 0);
      s.step(60.1);
      expect(s.rations, 1);
      final copy = _load(s);
      _dawn(copy);
      expect(copy.refugees, hasLength(1));
      expect(copy.nourished(copy.residents.single), isTrue);
      expect(copy.fedThrough(copy.residents.single), 4);
      expect(copy.rations, 0);
    },
  );

  test(
    'La granja requiere reparación solo si hubo cosecha y se para al agotarse',
    () {
      final s = _town()..day = 2;
      expect(s.build('farm', -2, 0), isTrue);
      final farm = s.structures.last;
      expect(farm.factory, isTrue);
      s.extra['rations'] = s.pantrySpace;
      farm.wear = .99;
      farm.cd = .01;
      s.step(.05);
      expect(farm.wear, .99);
      s.extra['rations'] = 0;
      farm.cd = .01;
      s.step(.05);
      expect(farm.wear, greaterThanOrEqualTo(1));
      expect(s.rations, 1);
      farm.cd = .01;
      s.step(.05);
      expect(s.rations, 1);
      s.repair(farm);
      expect(farm.wear, 0);
      s.step(.05);
      expect(s.rations, 2);
    },
  );

  test('Taberna, enfermería, herrería y cuartel funcionan con personal', () {
    final s = _town();
    final who = s.residents.single;
    s.day = 6;
    s.serveMeal(who);
    s.resources.updateAll((k, v) => 300);
    final posts = <String, Structure>{};
    for (final (i, kind) in [
      'tavern',
      'clinic',
      'forge',
      'barracks',
      'sawmill',
    ].indexed) {
      final p = Structure(kind, -1, i - 2, 120);
      posts[kind] = p;
      s.structures.add(p);
    }
    s.extra['rations'] = 4;
    s.setWork(who, posts['tavern']);
    _dawn(s);
    _dawn(s);
    expect(s.fedThrough(who), greaterThanOrEqualTo(s.day + 2));
    expect(s.setWork(who, posts['clinic']), isTrue);
    expect(posts['tavern']!.worker, isNull);
    s.recruit('wolf');
    s.pets.single.hp = 1;
    _dawn(s);
    expect(s.pets.single.hp, greaterThanOrEqualTo(16));
    expect(s.setWork(who, posts['forge']), isTrue);
    posts['sawmill']!.wear = .5;
    _dawn(s);
    expect(posts['sawmill']!.wear, lessThan(.5));
    expect(s.setWork(who, posts['barracks']), isTrue);
    s.night = true;
    final foe = Unit('skeleton', -2, 1, 250);
    s.units.add(foe);
    s.step(.01);
    expect(foe.hp, lessThan(250));
    expect(s.shots.any((shot) => shot.type == 'arrow'), isTrue);
  });

  test(
    'El vínculo es individual, persiste y no permite duplicar equipo o cuidados',
    () {
      final s = _game();
      s.recruit('wolf');
      s.recruit('wolf');
      final first = s.pets.first;
      expect(s.renamePet(first, '  Argos  '), isTrue);
      expect(s.renamePet(first, 'Un nombre muy largo para guardar'), isFalse);
      expect(s.trainPet(first), isTrue);
      expect(s.trainPet(first), isFalse);
      expect(s.feedPet(first), isTrue);
      first.hp -= 10;
      expect(s.tend(first), isTrue);
      expect(s.trust(first), 3);
      expect(s.trust(s.pets.last), 0);
      expect(s.equipPet(first, armor: true), isFalse);
      final max = first.maxHp;
      s.resources.updateAll((k, v) => 100);
      expect(s.equipPet(first, armor: true), isTrue);
      expect(s.equipPet(first, armor: true), isFalse);
      expect(s.equipPet(first, armor: false), isTrue);
      final copy = _load(s);
      final pet = copy.pets.first;
      expect(pet.title, 'Argos');
      expect(pet.maxHp, max + 25);
      expect(pet.bond!.charm, isTrue);
      expect(copy.trainPet(pet), isFalse);
      expect(copy.feedPet(pet), isFalse);
      expect(copy.petPower(pet), greaterThan(1.3));
      copy.day++;
      expect(copy.trainPet(pet), isTrue);
      expect(copy.trust(pet), 5);
      pet.hp = 0;
      copy.step(.05);
      expect(_load(copy).pets.single.title, 'Lobo');
    },
  );

  test(
    'Una partida antigua sin vínculo admisible sigue permitiendo entrenar',
    () {
      final s = _game();
      s.units.add(Unit('eagle', 1, 1, 90, friendly: true));
      final loaded = _load(s);
      final eagle = loaded.pets.single;
      expect(loaded.scoutBonus, 0);
      expect(loaded.trainPet(eagle), isTrue);
      expect(loaded.scoutBonus, 3);
      expect(loaded.assign(eagle, 'Guarnición'), isTrue);
      expect(loaded.scoutBonus, 0);
    },
  );

  test(
    'El aullido prepara el choque térmico sin gastar una llamada en vacío',
    () {
      final s = _game();
      s.recruit('wolf');
      final wolf = s.pets.single;
      wolf.bond!.trust = BondActions.activeTrust;
      expect(s.callPet(wolf), isFalse);
      expect(wolf.bond!.cooldown, 0);
      expect(s.energy, s.maxEnergy);
      s.gainIngredient('ember', 2);
      expect(
        s.prepareSpell(grimoire.firstWhere((spell) => spell.name == 'Pira')),
        isTrue,
      );
      final enemy = Unit('runner', 2, 1, 500);
      s.units.add(enemy);
      expect(s.callPet(wolf), isTrue);
      expect(enemy.slow, 3);
      s.cast(1);
      expect(enemy.slow, 0);
      expect(s.extra['combos'], 1);
    },
  );

  for (final species in companionSpecies) {
    test('Llamada de $species requiere vínculo y respeta recarga guardada', () {
      final s = _game();
      s.recruit(species);
      final pet = s.pets.single;
      s.hp = 60;
      final foe = Unit('skeleton', 2, 1, 200);
      s.units.add(foe);
      expect(s.callPet(pet), isFalse);
      pet.bond!.trust = 5;
      pet.active = false;
      expect(s.callPet(pet), isFalse);
      pet.active = true;
      s.energy = 14;
      expect(s.callPet(pet), isFalse);
      s.energy = 40;
      expect(s.callPet(pet), isTrue);
      expect(s.energy, 25);
      final copy = _load(s);
      expect(copy.callPet(copy.pets.single), isFalse);
      expect(copy.energy, 25);
      copy.step(.2);
      expect(copy.pets.single.bond!.cooldown, closeTo(31.8, .0001));
      switch (species) {
        case 'wolf':
          expect(foe.slow, 3);
        case 'lion':
          expect(s.invulnerable, 2);
        case 'phoenix':
          expect(s.hp, 84);
        default:
          expect(foe.hp, lessThan(200));
      }
    });
  }
}
