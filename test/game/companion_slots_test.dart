import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/game/simulation.dart';

Simulation _fresh() => Simulation(seed: 240425, difficulty: 'Héroe');
Simulation _restore(Simulation s) =>
    Simulation.fromJson(jsonDecode(jsonEncode(s.toJson())));

Simulation _party() {
  final s = _fresh();
  for (final (kind, name) in [
    ('wolf', 'Argos'),
    ('eagle', 'Ícaro'),
    ('lion', 'Helios'),
    ('phoenix', 'Aurora'),
    ('cerberus', 'Érebo'),
  ]) {
    expect(s.recruit(kind), isTrue);
    expect(s.renamePet(s.pets.last, name), isTrue);
  }
  return s;
}

void main() {
  test(
    'Un relevo afecta solo a la plaza elegida y permite viajar sin compañía',
    () {
      final s = _party();
      final pets = s.pets;
      expect(s.escort(CompanionSlot.land), pets[0]);
      expect(s.escort(CompanionSlot.air), pets[1]);
      expect(s.garrison, [pets[2], pets[3], pets[4]]);
      expect(s.assign(pets[2], 'Inválida'), isFalse);
      expect(s.escort(CompanionSlot.land), pets[0]);
      expect(s.assign(pets[2], 'Atacar'), isTrue);
      expect(s.escort(CompanionSlot.land), pets[2]);
      expect(s.escort(CompanionSlot.air), pets[1]);
      expect(pets[0].order, 'Defender');
      expect(s.assign(pets[2], 'Permanecer'), isTrue);
      expect(s.assign(pets[3], 'Seguir'), isTrue);
      expect(s.escort(CompanionSlot.land), pets[2]);
      expect(s.escort(CompanionSlot.air), pets[3]);
      expect(s.assign(pets[4], 'Seguir'), isTrue);
      expect(s.escort(CompanionSlot.land), pets[4]);
      expect(s.garrison, [pets[0], pets[1], pets[2]]);
      s.canRide = true;
      s.ride();
      expect(s.mounted, isTrue);
      expect(s.assign(pets[3], 'Guarnición'), isTrue);
      expect(s.assign(pets[4], 'Guarnición'), isTrue);
      final stored = _restore(s);
      expect(stored.mounted, isTrue);
      expect(stored.garrison, hasLength(5));
      expect(stored.pets.every((pet) => pet.order == 'Defender'), isTrue);
      expect(stored.escort(CompanionSlot.land), isNull);
      expect(stored.escort(CompanionSlot.air), isNull);
      expect(stored.assign(pets[0], 'Seguir'), isFalse);
      expect(stored.assign(stored.pets[0]..hp = 0, 'Seguir'), isFalse);
    },
  );

  test('La defensa protege un altar lejano sin ocupar una plaza', () {
    final s = _fresh()..recruit('wolf');
    final wolf = s.pets.single;
    s.assign(wolf, 'Guarnición');
    s.x = 20;
    s.y = 20;
    final attacker = Unit('skeleton', 1, 1, 300)..cd = 60;
    s.units.add(attacker);
    s.step(.25);
    expect(attacker.hp, lessThan(300));
    expect(wolf.active, isFalse);
    expect(wolf.order, 'Defender');
    expect(wolf.x.abs(), lessThan(3));
  });

  test(
    'Las criaturas del mismo nombre conservan su identidad tras cambiar de plaza',
    () {
      final s = _fresh()
        ..recruit('wolf')
        ..recruit('wolf');
      final first = s.pets.first;
      final second = s.pets.last;
      s.renamePet(first, 'Luna');
      s.renamePet(second, 'Luna');
      s.gain('iron', 10);
      s.gain('wood', 10);
      expect(s.equipPet(second, armor: true), isTrue);
      final secondId = second.bond!.id;
      expect(first.bond!.id, isNot(secondId));
      expect(s.assign(second, 'Seguir'), isTrue);
      final saved = _restore(s);
      expect(saved.escort(CompanionSlot.land)!.bond!.id, secondId);
      expect(saved.escort(CompanionSlot.land)!.bond!.armor, isTrue);
      expect(saved.garrison.single.bond!.armor, isFalse);
      expect(saved.recruit('wolf'), isTrue);
      expect(saved.pets.last.bond!.id, greaterThan(secondId));
    },
  );

  for (final underground in [false, true]) {
    test('Migra tres plazas sin perder datos · mazmorra $underground', () {
      final s = _party();
      final lion = s.pets[2];
      lion.bond!
        ..trust = 6
        ..armor = true
        ..charm = true;
      lion.maxHp += 25;
      // Simulate an old campaign before it enters the dungeon.
      lion.active = true;
      lion.order = 'Atacar';
      if (underground) {
        s.target(13, -2);
        for (int i = 0; i < 80 && !s.inDungeon; i++) {
          s.step(.25);
        }
        expect(s.inDungeon, isTrue);
        expect(s.pets, hasLength(3));
      }
      lion.bond!.cooldown = 15;
      lion.hp = 27;
      final data = s.toJson();
      data['extra'].remove('companionSerial');
      for (final item in [...data['units'], ...data['outside']]) {
        item['bond']?.remove('id');
      }
      final migrated = Simulation.fromJson(data);
      expect(migrated.escort(CompanionSlot.land)!.title, 'Argos');
      expect(migrated.escort(CompanionSlot.air)!.title, 'Ícaro');
      expect(migrated.garrison, hasLength(3));
      expect(migrated.extra['companionChange'], contains('Helios'));
      final promoted = migrated.garrison.singleWhere(
        (p) => p.title == 'Helios',
      );
      expect(promoted.bond!.trust, 6);
      expect(promoted.bond!.armor, isTrue);
      expect(promoted.bond!.charm, isTrue);
      expect(promoted.bond!.cooldown, 15);
      expect(promoted.hp, 27);
      expect(promoted.maxHp, lion.maxHp);
      expect(promoted.active, isFalse);
      final id = promoted.bond!.id;
      migrated.extra.remove('companionChange');
      final restored = _restore(migrated);
      expect(restored.extra.containsKey('companionChange'), isFalse);
      if (underground) {
        expect(restored.pets, hasLength(2));
        expect(restored.assign(restored.garrison.first, 'Seguir'), isFalse);
        expect(restored.assign(restored.pets.first, 'Guarnición'), isFalse);
        restored.returnHome();
        expect(restored.inDungeon, isFalse);
      }
      final saved = _restore(restored);
      expect(saved.pets, hasLength(5));
      expect(saved.pets.map((p) => p.bond!.id).toSet(), hasLength(5));
      expect(
        saved.garrison.singleWhere((p) => p.bond!.id == id).title,
        'Helios',
      );
      expect(saved.garrison.singleWhere((p) => p.bond!.id == id).hp, 27);
      expect(saved.pets.where((p) => p.active), hasLength(2));
    });
  }
}
