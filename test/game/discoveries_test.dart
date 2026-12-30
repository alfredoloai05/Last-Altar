import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/game/navigation.dart';
import 'package:last_altar/game/simulation.dart';
import 'package:last_altar/game/world.dart';

Simulation _restore(Simulation s) =>
    Simulation.fromJson(jsonDecode(jsonEncode(s.toJson())));

Simulation _trip(String id) {
  final s = Simulation(seed: 139, difficulty: 'Héroe');
  final (x, y) = s.legendSite(id)!;
  s.target(x.toDouble(), y.toDouble());
  for (var i = 0; i < 100 && s.moving; i++) {
    s.step(.5);
  }
  expect(s.atLegend(id), isTrue);
  expect(s.noticeAction, NoticeAction.discovery);
  return s;
}

void main() {
  test(
    'Los siete lugares están en suelo libre y tienen una ruta reproducible',
    () {
      for (final seed in [7, 11, 94, 314, 501]) {
        for (final revision in [1, 2]) {
          final w = World(seed, revision: revision);
          expect(w.myths.values, unorderedEquals(legends.keys));
          expect(w.myths, World(seed, revision: revision).myths);
          for (final entry in w.myths.entries) {
            final p = entry.key;
            expect(w.tile(p.$1, p.$2).feature, isEmpty);
            expect(
              findPath(
                (1, 1),
                p,
                (c) =>
                    c == (0, 0) ||
                    const {'water', 'rock'}.contains(w.tile(c.$1, c.$2).land),
              ),
              isNotEmpty,
            );
            expect(legends[entry.value]!.formula.seal, entry.value);
          }
        }
      }
    },
  );

  test(
    'Seguir pistas no descubre el destino ni permite resolver desde lejos',
    () {
      final s = Simulation(seed: 87, difficulty: 'Héroe');
      expect(s.legendKnown('persephone'), isTrue);
      expect(s.legendKnown('olympus'), isFalse);
      expect(s.followLegend('olympus'), isTrue);
      expect(s.legendKnown('olympus'), isFalse);
      expect(s.revealed(s.targetX!.round(), s.targetY!.round()), isTrue);
      expect(s.invokeLegend('persephone', rune: 2), isFalse);
      s.move(1, 0);
      expect(s.targetX, isNull);
      s.inDungeon = true;
      expect(s.followLegend('persephone'), isFalse);
      expect(s.legendAt(1, 1), isNull);
    },
  );

  test(
    'El acertijo persiste, reinicia los fallos y entrega cada plano una vez',
    () {
      const garden = 'persephone';
      final s = _trip(garden);
      expect(s.invokeLegend(garden, rune: 2), isTrue);
      final r = _restore(s);
      expect(r.runeCount(garden), 1);
      expect(r.invokeLegend(garden, rune: 1), isFalse);
      expect(r.runeCount(garden), 0);
      r.gainIngredient('dew', 1);
      r.gain('gold', 20);
      final spell = legends[garden]!.formula;
      expect(r.canMake(spell), isFalse);
      for (final i in [2, 0, 1]) {
        expect(r.invokeLegend(garden, rune: i), isTrue);
      }
      expect(r.canMake(spell), isTrue);
      expect(r.sealsFound, 1);
      expect(r.stock('dew'), 2);
      final end = _restore(r);
      expect(end.legendSolved(garden), isTrue);
      expect(end.invokeLegend(garden, rune: 2), isFalse);
      expect(end.stock('dew'), 2);
      expect(end.prepareSpell(spell), isTrue);
    },
  );

  test(
    'La ofrenda se cobra completa una sola vez y el Olimpo pide cuatro sellos',
    () {
      final s = _trip('hephaestus');
      final before = {...s.resources};
      expect(s.invokeLegend('hephaestus'), isFalse);
      expect(s.resources, before);
      s.gain('iron', 2);
      expect(s.invokeLegend('hephaestus'), isFalse);
      expect(s.stock('iron'), 4);
      s.extra['ashIron'] = 4;
      expect(s.invokeLegend('hephaestus'), isTrue);
      expect(s.stock('crystal'), 0);
      expect(s.stock('iron'), 0);
      expect(s.stock('ember'), 1);
      expect(s.invokeLegend('hephaestus'), isFalse);
      final place = _trip('olympus');
      expect(place.invokeLegend('olympus', rune: 2), isFalse);
      for (final key in legends.keys.take(4)) {
        place.extra['seal:$key'] = true;
      }
      for (final i in [2, 0, 3, 1]) {
        expect(place.invokeLegend('olympus', rune: i), isTrue);
      }
      expect(place.sealsFound, 5);
      expect(place.stock('divine'), 1);
    },
  );

  test('Huir no concede un sello, derrotar al guardián tras cargar sí', () {
    final s = _trip('titans');
    expect(s.invokeLegend('titans'), isTrue);
    expect(s.invokeLegend('titans'), isFalse);
    expect(s.units.single.guardian, isTrue);
    final continued = _restore(s);
    s.gain('crystal', 5);
    s.returnHome();
    s.step(.5);
    expect(s.legendSolved('titans'), isFalse);
    expect(s.fightingLegend('titans'), isFalse);
    continued.units.single.hp = 1;
    continued.cast(1);
    expect(continued.legendSolved('titans'), isTrue);
    expect(continued.stock('ember'), 1);
    expect(continued.invokeLegend('titans'), isFalse);
    final crete = _trip('crete');
    expect(crete.invokeLegend('crete'), isTrue);
    expect(crete.units.single.type, 'minotaur');
    expect(crete.bossAlive, isTrue);
  });

  test(
    'Lluvia y tormenta favorecen las hierbas sin alterar el azar del combate',
    () {
      var seed = 0;
      while (hashCell(1, 1, seed + 129) % 10 > 2) {
        seed++;
      }
      final s = Simulation(seed: seed, difficulty: 'Héroe')..phaseLeft = 87;
      expect(s.weather.wet, isTrue);
      final r = _restore(s)..phaseLeft = 147;
      expect(r.weather, Weather.breeze);
      for (final game in [s, r]) {
        game.target(3, 2);
        game.step(2);
        expect(game.stock('dew'), 1);
      }
      expect(s.stock('herb'), r.stock('herb') + 1);
      expect(s.toJson()['rng'], r.toJson()['rng']);
      s.night = true;
      s.nightEvent = 'Eclipse';
      expect(s.weather, Weather.eclipse);
      s.inDungeon = true;
      expect(s.weather, Weather.clear);
    },
  );
  test('Una estructura antigua desplaza la leyenda una sola vez al migrar', () {
    final original = Simulation(seed: 14, difficulty: 'Héroe');
    for (final revision in [1, 2]) {
      final data = original.toJson()..['worldRevision'] = revision;
      final garden = World(
        14,
        revision: revision,
      ).myths.entries.firstWhere((e) => e.value == 'persephone').key;
      (data['structures'] as List).add({
        ...Structure('wall', garden.$1, garden.$2, 260).toJson(),
        'position': 1,
      });
      final migrated = Simulation.fromJson(data);
      final next = migrated.legendSite('persephone')!;
      expect(next, isNot(garden));
      expect(migrated.feature(next.$1, next.$2), 'legend');
      expect(migrated.structures.last.x, garden.$1);
      expect(migrated.structures.last.hp, 260);
      migrated.structures.removeLast();
      final again = _restore(migrated);
      expect(again.legendSite('persephone'), next);
      expect(again.feature(garden.$1, garden.$2), isEmpty);
      expect(again.toJson()['worldRevision'], revision);
    }
  });

  Simulation roadside(String kind) {
    final s = Simulation(seed: 91, difficulty: 'Héroe');
    for (int x = 16; x < 130; x++) {
      for (int y = -40; y < 40; y++) {
        if (s.feature(x, y) != kind) continue;
        s.x = x.toDouble();
        s.y = y.toDouble();
        s.target(s.x, s.y);
        s.step(.2);
        expect(s.choices, isNotEmpty);
        return s;
      }
    }
    throw StateError('No aparece $kind');
  }

  test('Reparar un vado persiste, permite cruzar y se cobra una sola vez', () {
    final start = roadside('ford');
    final s = _restore(start);
    expect(s.choices, start.choices);
    final wood = s.stock('wood'), stone = s.stock('stone');
    final tx = s.x.round(), ty = s.y.round();
    s.choose(1);
    expect(s.feature(tx, ty), 'ford');
    expect(s.stock('wood'), wood);
    s.target(s.x, s.y);
    s.step(.1);
    s.choose(0);
    expect(s.stock('wood'), wood - 6);
    expect(s.stock('stone'), stone - 2);
    final r = _restore(s);
    final water = [
      tx - 1,
      tx + 1,
    ].firstWhere((x) => r.feature(x, ty) == 'bridge');
    expect(start.terrain(water, ty), 'water');
    expect(r.terrain(water, ty), 'road');
    r.target(water.toDouble(), r.y);
    r.step(.7);
    expect(r.x, water);
    expect(r.choices, isEmpty);
    expect(r.stock('wood'), wood - 6);
  });

  test(
    'El hoplita admite ofrenda o reciclaje, con coste y sin botín duplicado',
    () {
      final s = roadside('memorial');
      final saved = _restore(s);
      s.resources['herb'] = 0;
      s.choose(0);
      expect(s.stock('divine'), 0);
      expect(s.feature(s.x.round(), s.y.round()), 'memorial');
      s.target(s.x, s.y);
      s.step(.1);
      s.choose(1);
      expect(s.stock('ember'), 1);
      expect(s.stock('iron'), 4);
      final r = _restore(s)..day = 50;
      expect(r.feature(r.x.round(), r.y.round()), isEmpty);
      saved.choose(0);
      expect(saved.stock('divine'), 1);
      expect(saved.stock('ember'), 0);
      expect(saved.stock('herb'), 2);
    },
  );

  test('Una pista junto al agua encuentra un rodeo sin destapar la niebla', () {
    for (final (seed, id) in [(9, 'crete'), (14, 'olympus'), (44, 'titans')]) {
      var s = Simulation(seed: seed, difficulty: 'Héroe');
      for (int i = 0; i < 10 && !s.atLegend(id); i++) {
        expect(s.followLegend(id), isTrue);
        final data = s.toJson();
        for (final step in data['path']) {
          expect(s.revealed(step[0], step[1]), isTrue);
        }
        if (i == 0) s = _restore(s);
        for (int j = 0; j < 50 && s.moving; j++) {
          s.step(.5);
        }
        expect(s.latestLegend?.id, id);
        expect(s.inDungeon, isFalse);
        expect(s.choices, isEmpty);
      }
      expect(s.atLegend(id), isTrue);
    }
  });
  test(
    'Una campaña anterior recupera los siete sellos, con guardado entre lugares',
    () {
      final old = Simulation(seed: 91, difficulty: 'Aprendiz').toJson()
        ..remove('worldRevision');
      var s = Simulation.fromJson(old);
      s.gain('iron', 5);
      s.gain('gold', 15);
      for (final site in legends.values) {
        final p = s.legendSite(site.id)!;
        s.target(p.$1.toDouble(), p.$2.toDouble());
        for (int i = 0; i < 90 && s.moving; i++) {
          s.step(.5);
        }
        expect(s.atLegend(site.id), isTrue, reason: site.title);
        if (site.code.isNotEmpty) {
          for (final rune in site.code) {
            expect(s.invokeLegend(site.id, rune: rune), isTrue);
          }
        } else {
          expect(s.invokeLegend(site.id), isTrue, reason: s.message);
          if (site.guardian != null) {
            s.skipAnnouncement();
            s.units.singleWhere((u) => u.hp > 0).hp = 1;
            s.cast(1);
            s.skipAnnouncement();
          }
        }
        expect(s.legendSolved(site.id), isTrue, reason: site.title);
        while (s.choices.isNotEmpty) {
          s.choose(0);
        }
        s = _restore(s);
      }
      expect(s.sealsFound, legends.length);
      expect(s.earned(vows.firstWhere((v) => v.id == 'olympus')), isTrue);
      expect(s.earned(vows.firstWhere((v) => v.id == 'ruins')), isFalse);
    },
  );
}
