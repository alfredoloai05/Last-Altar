import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/game/simulation.dart';
import 'package:last_altar/domain/story.dart';

Simulation _reload(Simulation s) =>
    Simulation.fromJson(jsonDecode(jsonEncode(s.toJson())));

Simulation _camp({int day = 7}) {
  final s = Simulation(seed: 417, difficulty: 'Héroe')..day = day;
  s.resources.updateAll((k, v) => 500);
  s.extra['folk'] = <String, dynamic>{
    for (final who in Settler.values.take(16)) who.name: <String, dynamic>{},
  };
  expect(s.build('house', -2, 2), isTrue);
  expect(s.welcome(Settler.doros), isTrue);
  expect(s.welcome(Settler.irene), isTrue);
  expect(s.build('mine', -3, 0), isTrue);
  expect(s.setWork(Settler.doros, s.structures.last), isTrue);
  expect(s.build('wall', 0, -4), isTrue);
  return s;
}

Structure _get(Simulation s, String kind) =>
    s.structures.firstWhere((b) => b.type == kind);

Simulation _fortress() {
  final s = _camp(day: 250);
  for (var i = 0; i < 7; i++) {
    s.structures.add(Structure('house', i, 6, 140));
  }
  for (final who in Settler.values.take(16).where((w) => !s.rescued(w))) {
    expect(s.welcome(who), isTrue);
  }
  final available = s.residents.where((w) => s.workplace(w) == null).toList();
  for (final (i, type) in [
    'farm',
    'sawmill',
    'quarry',
    'garden',
    'barracks',
    'barracks',
    'barracks',
    'barracks',
  ].indexed) {
    s.structures.add(Structure(type, i, 7, 140));
    expect(s.setWork(available[i], s.structures.last), isTrue);
  }
  for (var i = 0; i < 15; i++) {
    s.structures.add(Structure(i == 0 ? 'gate' : 'wall', i, -6, 180));
  }
  s.bosses = 12;
  for (final id in legends.keys.take(5)) {
    s.extra['seal:$id'] = true;
  }
  for (final v in vows.take(10)) {
    s.extra['vow:${v.id}'] = true;
  }
  final journal = Chronicle(s);
  for (var i = 0; i < 10; i++) {
    expect(journal.choose(journal.current!.id, 0), isTrue);
  }
  return s;
}

void main() {
  test('Mil noches a solas no fundan una aldea ni regalan materiales', () {
    final s = Simulation(seed: 417, difficulty: 'Héroe')..day = 1001;
    final before = jsonEncode(s.toJson());
    expect(s.cityRank, CityRank.camp);
    expect(s.cityReady, isFalse);
    expect(s.cityNeeds.where((n) => !n.met), hasLength(3));
    expect(s.advanceCity(CityRank.village, CityPolicy.workshops), isFalse);
    expect(s.cityRepairs, isEmpty);
    expect(jsonEncode(s.toJson()), before);
  });

  test(
    'Una promoción es voluntaria, diurna y se aplica exactamente una vez',
    () {
      final s = _camp();
      final inventory = {...s.resources},
          events = (s.extra['runMilestones'] as List).length;
      expect(s.cityReady, isTrue);
      expect(s.cityRank, CityRank.camp);
      expect(s.advanceCity(CityRank.fort, CityPolicy.workshops), isFalse);
      s.night = true;
      expect(s.advanceCity(CityRank.village, CityPolicy.workshops), isFalse);
      s.night = false;
      s.inDungeon = true;
      expect(s.advanceCity(CityRank.village, CityPolicy.workshops), isFalse);
      s.inDungeon = false;
      s.choices.add('Recompensa');
      expect(s.advanceCity(CityRank.village, CityPolicy.workshops), isFalse);
      s.choices.clear();
      expect(s.advanceCity(CityRank.village, CityPolicy.workshops), isTrue);
      expect(s.advanceCity(CityRank.village, CityPolicy.bastions), isFalse);
      expect(s.cityRank, CityRank.village);
      expect(s.nextCityRank, CityRank.fort);
      expect(s.citySince, 7);
      expect(s.resources, inventory);
      expect(s.extra['runMilestones'], hasLength(events + 1));
      expect(s.bastions, 0);
      expect(s.workshops, 1);
      expect(s.cityChoices, [CityPolicy.workshops]);
      expect(s.cityRepairs, isEmpty);
    },
  );

  test(
    'Revalida puestos, camas, comida y desgaste justo antes de ascender',
    () {
      final s = _camp();
      final mine = _get(s, 'mine');
      final wall = _get(s, 'wall');
      for (final item in [mine, wall, _get(s, 'house')]) {
        final hp = item.hp;
        item.hp = 0;
        expect(s.advanceCity(CityRank.village, CityPolicy.workshops), isFalse);
        item.hp = hp;
      }
      mine.wear = 1;
      expect(s.cityReady, isFalse);
      expect(s.cityNeeds.singleWhere((n) => !n.met).hint, contains('Repara'));
      s.repair(mine);
      expect(s.cityReady, isTrue);
      s.day += 2;
      expect(s.cityReady, isFalse);
      expect(s.serveMeal(Settler.doros), isTrue);
      expect(s.cityReady, isFalse);
      expect(s.serveMeal(Settler.irene), isTrue);
      expect(s.cityReady, isTrue);
      expect(s.setWork(Settler.doros, null), isTrue);
      expect(s.cityReady, isFalse);
      expect(s.cityRank, CityRank.camp);
    },
  );

  test(
    'Dos minas no cuentan como dos oficios y se exige una guardia en servicio',
    () {
      final s = _camp();
      expect(s.advanceCity(CityRank.village, CityPolicy.bastions), isTrue);
      s.structures.add(Structure('mine', 2, 0, 140));
      expect(s.setWork(Settler.irene, s.structures.last), isTrue);
      expect(s.cityNeeds.singleWhere((n) => n.icon == 'mill').current, 1);
      s.structures.add(Structure('farm', 2, 1, 140));
      expect(s.setWork(Settler.irene, s.structures.last), isTrue);
      expect(s.cityNeeds.singleWhere((n) => n.icon == 'mill').current, 2);
      s.structures.add(Structure('barracks', 2, 2, 140));
      expect(s.cityNeeds.singleWhere((n) => n.icon == 'shield').met, isFalse);
      expect(s.setWork(Settler.irene, s.structures.last), isTrue);
      expect(s.cityNeeds.singleWhere((n) => n.icon == 'shield').met, isTrue);
      expect(s.cityNeeds.singleWhere((n) => n.icon == 'mill').current, 1);
    },
  );

  test(
    'Talleres aumenta capacidad y reduce desgaste sin regalar lotes ni raciones',
    () {
      final a = _camp(), b = _reload(a);
      expect(a.advanceCity(CityRank.village, CityPolicy.workshops), isTrue);
      expect(b.advanceCity(CityRank.village, CityPolicy.bastions), isTrue);
      expect(a.pantrySpace, b.pantrySpace + 2);
      expect(a.rations, b.rations);
      for (final s in [a, b]) {
        _get(s, 'mine').cd = .01;
        s.step(.05);
      }
      expect(_get(a, 'mine').wear, closeTo(_get(b, 'mine').wear * .95, 1e-9));
      expect(a.resources, b.resources);
      expect(_get(a, 'mine').lastBatch!.amount, 1);
      expect(
        a.production(_get(a, 'mine')).cycle,
        b.production(_get(b, 'mine')).cycle,
      );
    },
  );

  test(
    'Baluartes reduce ataques contra muros y puertas, sin reforzar el altar ni la vivienda',
    () {
      double attack(CityPolicy policy, String type) {
        final s = _camp();
        expect(s.advanceCity(CityRank.village, policy), isTrue);
        s.x = 8;
        s.y = 8;
        final target = type == 'altar'
            ? s.structures.first
            : Structure(type, 2, 0, 500);
        if (type != 'altar') s.structures.add(target);
        final hp = target.hp;
        // A melee enemy can choose to walk around the wall. Place the same
        // explosion between the structure and the altar for both policies.
        s.units.add(Unit('bomber', .9, 0, 500));
        s.step(.02);
        expect(target.hp, lessThan(hp));
        return hp - target.hp;
      }

      for (final kind in ['wall', 'gate', 'house', 'altar']) {
        final ratio =
            attack(CityPolicy.bastions, kind) /
            attack(CityPolicy.workshops, kind);
        expect(
          ratio,
          closeTo(kind == 'wall' || kind == 'gate' ? .97 : 1, 1e-8),
        );
      }
    },
  );

  test(
    'Destrucción y reconstrucción reactivan los oficios sin duplicar beneficios',
    () {
      final s = _camp();
      expect(s.advanceCity(CityRank.village, CityPolicy.workshops), isTrue);
      _get(s, 'house').hp = 0;
      s.step(.05);
      final r = _reload(s);
      expect(r.cityRank, CityRank.village);
      expect(r.cityRepairs, hasLength(2));
      expect(r.cityRepairs.last.hint, contains('Doros'));
      expect(r.cityPantryBonus, 2);
      expect(r.build('house', -2, 2), isTrue);
      expect(r.cityRepairs, isEmpty);
      expect(r.workerAt(_get(r, 'mine')), Settler.doros);
      expect(r.advanceCity(CityRank.village, CityPolicy.bastions), isFalse);
      expect(r.cityWearReduction, 5);
    },
  );

  test('Las decisiones deben ser distintas y la villa necesita puerta', () {
    final s = _fortress();
    expect(s.advanceCity(CityRank.village, CityPolicy.workshops), isTrue);
    expect(s.advanceCity(CityRank.fort, CityPolicy.workshops), isTrue);
    final story = s.extra['chronicle'] as List;
    s.extra['chronicle'] = [story.first, story.first];
    expect(s.advanceCity(CityRank.town, CityPolicy.bastions), isFalse);
    s.extra['chronicle'] = story;
    _get(s, 'gate').hp = 0;
    expect(s.advanceCity(CityRank.town, CityPolicy.bastions), isFalse);
    _get(s, 'gate').hp = 100;
    expect(s.advanceCity(CityRank.town, CityPolicy.bastions), isTrue);
    for (final id in legends.keys) {
      s.extra.remove('seal:$id');
    }
    expect(s.advanceCity(CityRank.city, CityPolicy.bastions), isFalse);
    expect(s.cityNeeds.singleWhere((n) => n.icon == 'wreath').current, 0);
  });

  test(
    'Seis ascensos consecutivos, guardado entre ellos y supervivencia abierta',
    () {
      var s = _fortress();
      for (final target in CityRank.values.skip(1)) {
        expect(s.nextCityRank, target);
        expect(s.cityNeeds.where((n) => !n.met), isEmpty);
        final policy = target.index.isEven
            ? CityPolicy.workshops
            : CityPolicy.bastions;
        expect(s.advanceCity(target, policy), isTrue);
        expect(s.advanceCity(target, policy), isFalse);
        s = _reload(s);
        expect(s.cityRank, target);
      }
      expect(s.cityNeeds, isEmpty);
      expect(s.nextCityRank, isNull);
      expect(s.cityReady, isFalse);
      expect(s.cityPantryBonus, 6);
      expect(s.cityWallReduction, 9);
      expect(s.cityWearReduction, 15);
      expect(s.cityRepairs, isEmpty);
      expect(s.over, isFalse);
      expect(s.chronicle.restart().cityChoices, isEmpty);
    },
  );
}
