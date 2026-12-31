import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/game/simulation.dart';

Simulation _camp() {
  final s = Simulation(seed: 417, difficulty: 'Héroe')..day = 7;
  s.resources.updateAll((key, value) => 100);
  s.extra['folk'] = <String, dynamic>{
    for (final who in [Settler.doros, Settler.irene, Settler.alexis])
      who.name: <String, dynamic>{},
  };
  s.structures.addAll([
    Structure('house', -2, 1, 140),
    Structure('house', -2, 2, 140)..hp = 90,
    Structure('mine', 2, 0, 140),
    Structure('barracks', -2, 0, 140),
  ]);
  for (final who in [Settler.doros, Settler.irene, Settler.alexis]) {
    expect(s.welcome(who), isTrue);
  }
  expect(s.setWork(Settler.doros, s.structures[3]), isTrue);
  expect(s.setWork(Settler.alexis, s.structures[4]), isTrue);
  return s;
}

void main() {
  test('El resumen agrupa cada edificio vivo sin tocar la campaña', () {
    final s = Simulation(seed: 417, difficulty: 'Héroe');
    for (final name in buildingNames.keys.where((k) => k != 'altar')) {
      s.structures.add(Structure(name, s.structures.length, 1, 100));
    }
    s.structures.add(Structure('wall', -5, 1, 200)..hp = 0);
    final before = jsonEncode(s.toJson());
    final r = s.districts;
    final sites = r.values
        .expand((e) => e.sites)
        .map((row) => row.building.type);
    expect(
      sites,
      unorderedEquals(buildingNames.keys.where((k) => k != 'altar')),
    );
    expect(r[District.crops]!.jobs, 2);
    expect(r[District.workshops]!.jobs, 5);
    expect(r[District.defense]!.jobs, 1);
    expect(r[District.trade]!.sites.single.building.type, 'tavern');
    expect(r.values.every((e) => e.warnings == 0), isTrue);
    expect(jsonEncode(s.toJson()), before);
  });

  test('Las casas se ordenan por daños sin intercambiar camas ni turnos', () {
    final s = _camp();
    final report = s.districts[District.homes]!;
    expect(report.sites.first.occupants, [Settler.alexis]);
    expect(report.sites.last.occupants, [Settler.doros, Settler.irene]);
    expect(report.warnings, 1);
    s.structures[2].hp = 0;
    expect(
      s.districts[District.homes]!.needs[Settler.alexis],
      contains('Sin cama'),
    );
    expect(s.districts[District.defense]!.staffed, 0);
    expect(s.workplace(Settler.alexis), s.structures[4]);
    s.structures.add(Structure('house', -1, 2, 140));
    expect(s.districts[District.defense]!.staffed, 1);
    s.day += 2;
    expect(s.districts[District.homes]!.needs, hasLength(3));
    expect(
      s.districts[District.workshops]!.sites.single.alerts,
      contains('Sin comida'),
    );
    expect(s.serveMeal(Settler.doros), isTrue);
    expect(s.districts[District.workshops]!.staffed, 1);
  });

  test('Una avería pausa el turno y la vacante mantiene producción base', () {
    final s = _camp();
    final mine = s.structures[3]..wear = 1;
    expect(s.districts[District.workshops]!.staffed, 0);
    expect(s.districts[District.workshops]!.warnings, 1);
    s.repair(mine);
    expect(s.districts[District.workshops]!.staffed, 1);
    expect(s.setWork(Settler.doros, null), isTrue);
    final row = s.districts[District.workshops]!.sites.single;
    expect(row.vacant, isTrue);
    expect(row.alerts, isEmpty);
    expect(s.production(mine).pause, isNull);
  });

  test(
    'El barrio conserva a los heridos sin cuartel y se recupera al curar',
    () {
      final s = _camp();
      s.x = 7;
      s.y = 7;
      s.night = true;
      s.units.add(Unit('archer', -2, 0, 500, rank: 280));
      s.step(.05);
      expect(s.guardWounded(Settler.alexis), isTrue);
      expect(s.districts[District.defense]!.warnings, 1);
      expect(s.districts[District.defense]!.staffed, 0);
      s.structures[4].hp = 0;
      final old = Simulation.fromJson(jsonDecode(jsonEncode(s.toJson())));
      expect(
        old.districts[District.defense]!.needs[Settler.alexis],
        contains('Herida'),
      );
      expect(old.treatGuard(Settler.alexis), isTrue);
      expect(old.districts[District.defense]!.warnings, 0);
    },
  );

  test(
    'El muro más débil aparece antes de un tramo con más salud relativa',
    () {
      final s = _camp();
      final weak = Structure('wall', 0, -2, 500)..hp = 150;
      s.structures.addAll([Structure('gate', 1, -2, 100)..hp = 60, weak]);
      expect(s.districts[District.defense]!.sites.first.building, weak);
      s.repair(weak);
      expect(s.districts[District.defense]!.sites.first.building.type, 'gate');
    },
  );
}
