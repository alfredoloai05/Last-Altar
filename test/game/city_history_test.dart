import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/game/simulation.dart';

Simulation _reload(Simulation game) =>
    Simulation.fromJson(jsonDecode(jsonEncode(game.toJson())));

Simulation _camp() {
  final s = Simulation(seed: 417, difficulty: 'Héroe')..day = 7;
  s.resources.updateAll((k, v) => 500);
  s.extra['folk'] = <String, dynamic>{
    for (final who in Settler.values.take(4)) who.name: <String, dynamic>{},
  };
  expect(s.build('house', -2, 2), isTrue);
  for (final who in Settler.values.take(2)) {
    expect(s.welcome(who), isTrue);
  }
  expect(s.build('mine', -3, 0), isTrue);
  expect(s.setWork(s.residents.first, s.structures.last), isTrue);
  expect(s.build('wall', 0, -4), isTrue);
  return s;
}

void _fort(Simulation s) {
  s.day++;
  expect(s.build('house', 1, 3), isTrue);
  for (final who in Settler.values.skip(2).take(2)) {
    expect(s.welcome(who), isTrue);
  }
  expect(s.build('farm', -3, 2), isTrue);
  expect(s.setWork(s.residents[1], s.structures.last), isTrue);
  expect(s.build('barracks', -3, -2), isTrue);
  expect(s.setWork(s.residents[2], s.structures.last), isTrue);
  expect(s.build('wall', 1, -4), isTrue);
  expect(s.build('gate', 2, -4), isTrue);
  s.bosses = 1;
  expect(s.advanceCity(CityRank.fort, CityPolicy.bastions), isTrue);
}

void main() {
  test('El trazado conserva los edificios y el aspecto de cada ascenso', () {
    final s = _camp()
      ..affinity = 40
      ..extra['style'] = 2;
    expect(s.cityMilestones, isEmpty);
    expect(s.advanceCity(CityRank.fort, CityPolicy.bastions), isFalse);
    expect(s.cityMilestones, isEmpty);
    expect(s.advanceCity(CityRank.village, CityPolicy.workshops), isTrue);
    final village = s.cityMilestones.single;
    expect(village.rank, CityRank.village);
    expect(village.day, 7);
    expect(village.policy, CityPolicy.workshops);
    expect(village.population, 2);
    expect(village.buildings, 4);
    expect(village.sites.map((e) => e.type), [
      'wall',
      'mine',
      'house',
      'altar',
    ]);
    expect(() => village.sites.clear(), throwsUnsupportedError);
    expect(() => s.cityMilestones.clear(), throwsUnsupportedError);
    s.affinity = -60;
    s.extra['style'] = 1;
    s.upgrade(s.structures.first);
    _fort(s);
    s.dismantle(s.structures.last);
    final r = _reload(s);
    final views = r.cityMilestones;
    expect(views.map((e) => e.rank), [CityRank.village, CityRank.fort]);
    expect((views.first.affinity, views.first.style), (40, 2));
    expect(views.first.sites, village.sites);
    expect(views.first.sites.last.level, 1);
    expect((views.last.affinity, views.last.style), (-60, 1));
    expect(views.last.sites.singleWhere((e) => e.type == 'altar').level, 2);
    expect(views.last.sites.any((e) => e.type == 'gate'), isTrue);
    expect(r.structures.any((b) => b.type == 'gate'), isFalse);
    expect(
      (views.last.day, views.last.population, views.last.buildings),
      (8, 4, 9),
    );
    expect(r.advanceCity(CityRank.fort, CityPolicy.workshops), isFalse);
    expect(r.cityMilestones, hasLength(2));
    expect((r.workshops, r.bastions), (1, 1));
    expect(r.chronicle.restart().cityMilestones, isEmpty);
    r.extra['cityViews']['village'].remove('affinity');
    expect(_reload(r).cityMilestones.single.rank, CityRank.fort);
  });

  test(
    'Una partida anterior conserva su carta sin inventar vistas pasadas',
    () {
      final old = _camp()..extra['cityCharter'] = ['workshops'];
      final s = _reload(old);
      expect(s.cityRank, CityRank.village);
      expect(s.cityMilestones, isEmpty);
      _fort(s);
      final r = _reload(s);
      expect(r.cityMilestones.single.rank, CityRank.fort);
      expect(r.cityMilestones.single.policy, CityPolicy.bastions);
      expect((r.workshops, r.bastions), (1, 1));
      r.extra['cityViews']['fort']['sites'] = [
        ['unknown', 0, 0, 1],
      ];
      expect(r.cityMilestones, isEmpty);
      expect(r.cityRank, CityRank.fort);
    },
  );

  test('El recorte conserva el orden y el tamaño aunque crezca el mundo', () {
    final s = _camp();
    const radius = CityMilestone.radius;
    final occupied = {for (final b in s.structures) (b.x, b.y)};
    for (int x = -radius; x <= radius; x++) {
      for (int y = -radius; y <= radius; y++) {
        if (!occupied.contains((x, y)))
          s.structures.add(Structure('wall', x, y, 260));
      }
    }
    final reverse = _reload(s);
    reverse.structures = [
      reverse.structures.first,
      ...reverse.structures.skip(1).toList().reversed,
    ];
    for (int i = 1; i <= 1000; i++) {
      s.structures.add(Structure('wall', radius + i, 0, 260));
    }
    s.structures.add(Structure('wall', -radius - 1, 0, 260)..hp = 0);
    for (final game in [s, reverse]) {
      expect(game.advanceCity(CityRank.village, CityPolicy.workshops), isTrue);
    }
    final view = s.cityMilestones.single;
    const cells = (2 * radius + 1) * (2 * radius + 1);
    expect(view.sites, hasLength(cells));
    expect(view.buildings, cells + 1000);
    expect(view.sites, reverse.cityMilestones.single.sites);
    expect(jsonEncode(s.extra['cityViews']).length, lessThan(8192));
  });
}
