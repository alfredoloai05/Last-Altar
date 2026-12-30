import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/game/simulation.dart';

const _guard = [Settler.doros, Settler.thais, Settler.alexis];

Simulation _reload(Simulation s) =>
    Simulation.fromJson(jsonDecode(jsonEncode(s.toJson())));

Simulation _village() {
  final s = Simulation(seed: 417, difficulty: 'Héroe')..day = 6;
  // Start with homes and applicants. Use the normal welcome and job rules.
  s.resources.updateAll((key, value) => 100);
  final residents = Settler.values.take(12);
  s.extra['folk'] = <String, dynamic>{
    for (final who in residents) who.name: <String, dynamic>{},
  };
  for (var i = 0; i < 6; i++) {
    s.structures.add(Structure('house', 4, i - 3, 140));
  }
  for (final (i, who) in residents.indexed) {
    expect(s.welcome(who), isTrue);
    final type = who == Settler.doros ? 'mine' : 'sawmill';
    final post = Structure(type, 2 + i ~/ 6, i % 6 - 3, 140)..cd = 20;
    s.structures.add(post);
    expect(s.setWork(who, post), isTrue);
  }
  for (var y = -1; y <= 1; y++) {
    s.structures.add(Structure('barracks', -2, y, 140));
  }
  return s;
}

void _checkRoster(Simulation s, List<Settler> guard) {
  expect(s.residents, hasLength(12));
  expect(s.residents.where(s.mobilized), unorderedEquals(guard));
  final occupied = s.structures.where((b) => b.worker != null);
  expect(occupied.map(s.workerAt), unorderedEquals(s.residents));
  expect(
    occupied.where((b) => b.type != 'barracks'),
    hasLength(12 - guard.length),
  );
}

void main() {
  test('Tres de doce vecinos pasan a la guardia y vuelven sin duplicarse', () {
    final s = _village();
    _checkRoster(s, []);
    final posts = s.structures.where((b) => b.type == 'barracks').toList();
    final previous = [for (final who in _guard) s.workplace(who)!];
    final mine = previous.first;
    final staffed = s.production(mine);
    expect(staffed.bonus, 25);
    for (final (i, who) in _guard.indexed) {
      expect(s.setWork(who, posts[i]), isTrue);
      expect(s.workerAt(previous[i]), isNull);
      expect(s.production(previous[i]).bonus, 0);
    }
    expect(s.production(mine).cycle, greaterThan(staffed.cycle));
    expect(s.production(mine).pause, isNull);
    expect(s.setWork(Settler.irene, posts.first), isFalse);
    expect(s.setWork(Settler.doros, posts.last), isFalse);
    _checkRoster(s, _guard);

    final r = _reload(s);
    _checkRoster(r, _guard);
    for (final (i, who) in _guard.indexed) {
      final old = previous[i];
      final job = r.structures.singleWhere((b) => b.x == old.x && b.y == old.y);
      final watch = r.workplace(who)!;
      expect(r.setWork(who, job), isTrue);
      expect(r.workerAt(watch), isNull);
      expect(r.workerAt(job), who);
    }
    _checkRoster(r, []);
    expect(r.production(r.workplace(Settler.doros)!), staffed);
  });

  test('Cada cuartel dispara una vez y de noche se bloquean los relevos', () {
    final s = _village();
    final posts = s.structures.where((b) => b.type == 'barracks').toList();
    final mine = s.workplace(Settler.doros)!;
    for (final (i, who) in _guard.indexed) {
      expect(s.setWork(who, posts[i]), isTrue);
    }
    final empty = Structure('barracks', -2, 2, 140);
    s.structures.add(empty);
    final enemy = Unit('skeleton', -3, 0, 250);
    s.units.add(enemy);
    s.step(.01);
    expect(s.shots, isEmpty);
    s.night = true;
    expect(s.setWork(Settler.irene, empty), isFalse);
    expect(s.setWork(Settler.thais, null), isFalse);
    expect(s.setWork(Settler.doros, mine), isFalse);
    expect(s.setWork(Settler.doros, empty), isFalse);
    _checkRoster(s, _guard);
    s.step(.01);
    expect(enemy.hp, lessThan(250));
    expect(
      s.shots.where((a) => a.type == 'arrow').map((a) => (a.x, a.y)),
      unorderedEquals(posts.map((b) => (b.x, b.y))),
    );
    final r = _reload(s);
    _checkRoster(r, _guard);
    expect(r.night, isTrue);
    expect(r.setWork(Settler.doros, null), isFalse);
    r.step(.5);
    expect(r.shots, isEmpty);
    expect(r.units.single.hp, enemy.hp);
  });

  test(
    'El hambre suspende la guardia y perder el cuartel libera al vecino',
    () {
      final s = _village();
      const who = Settler.doros;
      final post = s.structures.firstWhere((b) => b.type == 'barracks');
      expect(s.setWork(who, post), isTrue);
      s.day = s.fedThrough(who) + 1;
      expect(s.mobilized(who), isTrue);
      expect(s.shift(post), 0);
      final hungry = _reload(s)..night = true;
      hungry.units.add(Unit('skeleton', -3, 0, 250));
      hungry.step(.05);
      expect(hungry.shots, isEmpty);
      expect(hungry.units.single.hp, 250);
      expect(hungry.mobilized(who), isTrue);

      expect(s.serveMeal(who), isTrue);
      expect(s.shift(post), greaterThan(0));
      post.hp = 0;
      s.step(.04);
      final r = _reload(s);
      expect(r.residents, hasLength(12));
      expect(r.mobilized(who), isFalse);
      expect(r.workplace(who), isNull);
      expect(
        r.setWork(who, r.structures.singleWhere((b) => b.type == 'mine')),
        isTrue,
      );
      _checkRoster(r, []);
    },
  );
}
