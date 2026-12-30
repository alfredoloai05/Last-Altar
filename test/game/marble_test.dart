import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/game/navigation.dart';
import 'package:last_altar/game/simulation.dart';
import 'package:last_altar/game/world.dart';

Simulation _game([int seed = 240425]) =>
    Simulation(seed: seed, difficulty: 'Héroe');
Simulation _reload(Simulation s) =>
    Simulation.fromJson(jsonDecode(jsonEncode(s.toJson())));

void _arrive(Simulation s, Cell p) {
  for (var i = 0; i < 300 && s.moving; i++) {
    s.step(.25);
  }
  expect(s.moving, isFalse);
  expect((s.x, s.y), p, reason: 'Semilla ${s.seed}');
  expect(s.inDungeon, isFalse);
  expect(s.choices, isEmpty);
}

void _travel(Simulation s, Cell p) {
  s.target(p.$1.toDouble(), p.$2.toDouble());
  _arrive(s, p);
}

void main() {
  test(
    'La cantera se alcanza en terreno conocido y se puede regresar a pie',
    () {
      for (final seed in [
        0,
        1,
        405,
        240425,
        0x7fffffff,
        for (var i = 1; i <= 24; i++) i * 397,
      ]) {
        final s = _game(seed);
        final w = World(seed);
        final q = w.quarry!;
        expect(w.tile(q.$1, q.$2), (land: 'marble', feature: 'stone'));
        expect(w.myths.containsKey(q), isFalse);
        expect(s.pinVow(marbleVow), isTrue);
        expect(s.vowTarget(marbleVow), 'quarry');
        expect(s.isQuarry(q.$1, q.$2), isFalse);
        expect(s.quarryKnown, isFalse);
        var edges = 0;
        for (var i = 0; i < 15 && !s.canOfferMarble; i++) {
          final before = s.toJson()['known'];
          final plan = s.planVowTrail()!;
          expect(plan.steps.every((c) => s.revealed(c.$1, c.$2)), isTrue);
          if (plan.frontier) {
            edges++;
            expect(s.feature(plan.end.$1, plan.end.$2), isEmpty);
          } else if (!s.marbleCarried) {
            expect(plan.end, q);
            expect(s.isQuarry(q.$1, q.$2), isTrue);
          } else {
            expect(s.vowTarget(marbleVow), 'altar');
          }
          expect(s.followVowTrail(plan), isTrue);
          expect(s.toJson()['known'], before);
          _arrive(s, plan.end);
        }
        expect(edges, greaterThan(0));
        expect(s.marbleCarried, isTrue);
        expect(s.vowCounter(marbleVow), '1/2');
        expect(s.earned(marbleVow), isFalse);
        expect(s.canOfferMarble, isTrue);
        expect(s.offerMarble(), isTrue);
        expect(s.vowCounter(marbleVow), '2/2');
        expect(s.marbleVeins, isNotEmpty);
        expect(s.pinnedVow, isNull);
      }
    },
  );

  test(
    'Solo la piedra especial entrega el Ojo, incluso sin fijar el objetivo',
    () {
      final s = _game();
      final q = World(s.seed).quarry!;
      s.gain('stone', 200);
      _travel(s, (3, -3));
      expect(s.marbleCarried, isFalse);
      s.target(q.$1.toDouble(), q.$2.toDouble());
      for (var i = 0; i < 300 && !s.gathering; i++) {
        s.step(.25);
      }
      expect(s.gathering, isTrue);
      expect(s.marbleCarried, isFalse);
      s.move(1, 0);
      s.move(0, 0);
      expect(s.feature(q.$1, q.$2), 'stone');
      _travel(s, q);
      expect(s.offerMarble(), isFalse);
      expect(s.claimVow(marbleVow), isFalse);
      final r = _reload(s);
      expect(r.marbleCarried, isTrue);
      expect(r.pinVow(hephaestusVow), isTrue);
      _travel(r, (1, 1));
      final stock = {...r.resources};
      final before = (r.toJson()['known'] as List).length;
      expect(r.offerMarble(), isTrue);
      expect(r.pinnedVow, same(hephaestusVow));
      expect(r.marbleCarried, isFalse);
      expect(r.resources, stock);
      expect(r.marbleVeins.toSet(), hasLength(4));
      expect(r.toJson()['known'], hasLength(before + 4));
      for (final (x, y) in r.marbleVeins) {
        expect(r.revealed(x, y), isTrue);
        expect(r.feature(x, y), anyOf('iron', 'crystal'));
        expect(x * x + y * y, lessThanOrEqualTo(24 * 24));
      }
      final end = _reload(r)..day += 7;
      expect(end.marbleVeins, r.marbleVeins);
      expect(end.offerMarble(), isFalse);
      expect(end.feature(q.$1, q.$2), 'stone');
      expect(end.isQuarry(q.$1, q.$2), isFalse);
      _travel(end, q);
      expect(end.marbleCarried, isFalse);
      expect(end.fulfilled(marbleVow), isTrue);
      expect(end.pinVow(marbleVow), isFalse);
    },
  );

  test(
    'Sin vetas activas no se consume el Ojo y la entrega se puede repetir',
    () {
      final s = _game()
        ..extra['marbleEye'] = true
        ..pinVow(marbleVow);
      final save = s.toJson()
        ..['used'] = [
          for (int x = -24; x <= 24; x++)
            for (int y = -24; y <= 24; y++)
              if (const {'iron', 'crystal'}.contains(s.feature(x, y)))
                [x, y, 3],
        ];
      final r = Simulation.fromJson(save);
      expect(r.offerMarble(), isFalse);
      expect(r.marbleCarried, isTrue);
      expect(r.marbleVeins, isEmpty);
      expect(r.pinnedVow, same(marbleVow));
      expect(r.message, contains('Conservas el Ojo'));
      final resumed = _reload(r)..day = 3;
      expect(resumed.offerMarble(), isTrue);
      expect(resumed.marbleVeins, isNotEmpty);
    },
  );

  test('Recuperar campañas anteriores no añade una cantera retroactiva', () {
    for (final revision in [1, 2, 3]) {
      final old = Simulation.fromJson(
        _game().toJson()..['worldRevision'] = revision,
      );
      expect(World(old.seed, revision: revision).quarry, isNull);
      expect(old.hasMarbleQuest, isFalse);
      expect(old.pinVow(marbleVow), isFalse);
      expect(old.objectives, hasLength(revision == 3 ? 13 : 12));
      expect(old.offerMarble(), isFalse);
      expect(_reload(old).toJson()['worldRevision'], revision);
    }
  });

  test('Una ruta de regreso larga avanza por tramos sin atravesar niebla', () {
    final s = _game();
    final p = nearestPath(
      (1, 1),
      (c) =>
          !const {'rock', 'water'}.contains(s.terrain(c.$1, c.$2)) &&
          c != (0, 0),
      (c) =>
          c.$1 * c.$1 + c.$2 * c.$2 > 90 * 90 && s.feature(c.$1, c.$2).isEmpty,
      budget: 30000,
    );
    final save = s.toJson()
      ..['x'] = p.last.$1.toDouble()
      ..['y'] = p.last.$2.toDouble()
      ..['known'] = [
        [1, 1],
        for (final c in p) [c.$1, c.$2],
      ];
    final r = Simulation.fromJson(save)
      ..extra['marbleEye'] = true
      ..pinVow(marbleVow);
    final plan = r.planVowTrail()!;
    expect(plan.waypoint, isTrue);
    expect(plan.steps.every((c) => r.revealed(c.$1, c.$2)), isTrue);
    expect(r.feature(plan.end.$1, plan.end.$2), isEmpty);
    expect(
      plan.end.$1 * plan.end.$1 + plan.end.$2 * plan.end.$2,
      lessThan(90 * 90),
    );
    r.pinVow(null);
    expect(r.followVowTrail(plan), isFalse);
    r.pinVow(marbleVow);
    expect(r.followVowTrail(plan), isTrue);
    _arrive(r, plan.end);
  });
}
