import 'dart:collection';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/game/navigation.dart';
import 'package:last_altar/game/simulation.dart';
import 'package:last_altar/game/world.dart';

Simulation campaign([int seed = 144]) =>
    Simulation(seed: seed, difficulty: 'Héroe');
Simulation restored(Simulation s) =>
    Simulation.fromJson(jsonDecode(jsonEncode(s.toJson())));

void main() {
  test(
    'las revisiones 1 a 4 conservan el área inicial y los guardados anteriores',
    () {
      final previous = World(34, revision: 1);
      final updated = World(34, revision: 4);
      for (int i = -14; i <= 14; i++) {
        for (int j = -14; j <= 14; j++) {
          expect(updated.tile(i, j), previous.tile(i, j));
        }
      }
      final data = campaign(34).toJson()
        ..remove('worldRevision')
        ..remove('harvest');
      final legacy = Simulation.fromJson(data);
      for (int i = -90; i < 90; i++) {
        expect(legacy.terrain(i, 48), previous.tile(i, 48).land);
        expect(legacy.feature(i, 48), previous.tile(i, 48).feature);
      }
      expect(legacy.toJson()['worldRevision'], 1);
      data['worldRevision'] = 500;
      expect(() => Simulation.fromJson(data), throwsFormatException);
    },
  );

  test(
    'La primera expedición sale de la vista inicial sin perder el acceso',
    () {
      for (final seed in [0, 1, 34, 37, 144, 405, 417, 240425, 0x7fffffff]) {
        final w = World(seed);
        final s = campaign(seed);
        expect(w.firstEntrances, unorderedEquals([(13, -2), (-14, 3)]));
        expect(w.tile(13, -2).feature, 'dungeon');
        expect(w.tile(-14, 3).feature, 'rift');
        for (final point in w.firstEntrances) {
          expect(s.revealed(point.$1, point.$2), isFalse);
          final path = findPath(
            (1, 1),
            point,
            (p) =>
                p == (0, 0) ||
                const {'rock', 'water'}.contains(w.tile(p.$1, p.$2).land),
          );
          expect(path.last, point);
          expect(path.length, lessThanOrEqualTo(18));
        }
        final spots = <String>[];
        final trees = <Cell>[];
        for (var x = -10; x <= 12; x++) {
          for (var y = -10; y <= 12; y++) {
            if (!s.revealed(x, y)) continue;
            final f = w.tile(x, y).feature;
            if (const {
              'shrine',
              'village',
              'chest',
              'dungeon',
              'rift',
            }.contains(f)) {
              spots.add(f);
            }
            if (x.abs() < 8 && y.abs() < 8 && f == 'wood') trees.add((x, y));
          }
        }
        expect(spots, unorderedEquals(['shrine', 'village', 'chest']));
        expect(trees, unorderedEquals([(-4, -1), (-3, -3), (1, 4), (-6, 4)]));
        expect(s.canVisit('shrine'), isTrue);
        expect(s.canVisit('village'), isTrue);
        for (final (x, y) in [(-5, 0), (4, 4), (-2, 2), (2, -2)]) {
          expect(w.tile(x, y).feature, isEmpty);
        }
      }
    },
  );

  test('Cargar o repetir un mundo conserva las entradas de su revisión', () {
    for (int revision = 1; revision <= World.latest; revision++) {
      final loaded = Simulation.fromJson(
        campaign().toJson()..['worldRevision'] = revision,
      );
      for (final s in [loaded, restored(loaded), loaded.chronicle.restart()]) {
        expect(s.toJson()['worldRevision'], revision);
        if (revision < 5) {
          expect(s.feature(6, -5), 'dungeon');
          expect(s.feature(-8, 5), 'rift');
          expect(World(s.seed, revision: revision).firstEntrances, isEmpty);
        } else {
          expect(s.feature(6, -5), isEmpty);
          expect(s.feature(-8, 5), isEmpty);
          expect(s.feature(13, -2), 'dungeon');
          expect(s.feature(-14, 3), 'rift');
        }
      }
    }
  });

  test('Los accesos y hallazgos mantienen su distancia entre regiones', () {
    const landmarks = {'village', 'shrine', 'dungeon', 'rift', 'chest'};
    const doors = {'dungeon', 'rift'};
    for (final seed in [0, 37, 417, 240425]) {
      Map<Cell, String> places({required bool reverse}) {
        final w = World(seed);
        final found = <Cell, String>{};
        for (var i = -64; i < 64; i++) {
          for (var j = -64; j < 64; j++) {
            final (x, y) = reverse ? (-1 - j, -1 - i) : (i, j);
            final kind = w.tile(x, y).feature;
            if (landmarks.contains(kind)) found[(x, y)] = kind;
          }
        }
        return found;
      }

      final found = places(reverse: false);
      expect(places(reverse: true), found);
      final entries = found.keys
          .where((p) => doors.contains(found[p]))
          .toList();
      expect(entries.length, greaterThan(2));
      for (final p in found.keys) {
        for (final q in found.keys) {
          if (p == q) continue;
          final distance = dist2(p.$1, p.$2, q.$1, q.$2);
          if (doors.contains(found[p]) && doors.contains(found[q])) {
            expect(
              distance,
              greaterThanOrEqualTo(14 * 14),
              reason: '$seed · $p y $q',
            );
          }
          if (p.$1.abs() > 14 || p.$2.abs() > 14) {
            expect(
              distance,
              greaterThanOrEqualTo(5 * 5),
              reason: '$seed · $p y $q',
            );
          }
        }
      }
    }
  });

  test('precarga frontal y diagonal con una caché acotada', () {
    final w = World(114);
    w.tile(20, 18);
    expect(w.resident(37, 18), isFalse);
    w.prefetch(20, 18, 1, 0);
    expect(w.resident(37, 18), isTrue);
    expect(w.resident(37, 38), isFalse);
    w.prefetch(29, 30, .2, .2);
    expect(w.resident(37, 38), isTrue);
    w.prefetch(1, 1, 0, 0);
    for (int i = 0; i < 40; i++) w.prefetch(i * 32, 1, -1, 0);
    expect(w.regionCount, 25);
    final s = campaign();
    s.move(1, 0);
    s.step(.8);
    expect(s.revealed(20, 1), isFalse);
  });

  test(
    'los caminos conectan aldeas, santuarios y mazmorras a través de los límites de región',
    () {
      final w = World(37);
      const min = -64, max = 96;
      final queue = Queue<Cell>()..add((0, 0));
      final visited = <Cell>{(0, 0)};
      while (queue.isNotEmpty) {
        final (x, y) = queue.removeFirst();
        for (final p in [(x - 1, y), (x + 1, y), (x, y + 1), (x, y - 1)]) {
          if (p.$1 < min ||
              p.$1 >= max ||
              p.$2 < min ||
              p.$2 >= max ||
              visited.contains(p))
            continue;
          final tile = w.tile(p.$1, p.$2);
          if (tile.land == 'water' || tile.land == 'rock') continue;
          visited.add(p);
          queue.add(p);
        }
      }
      var sites = 0;
      for (int x = min; x < max; x++) {
        for (int y = min; y < max; y++) {
          final tile = w.tile(x, y);
          if (!const {
            'village',
            'dungeon',
            'rift',
            'shrine',
          }.contains(tile.feature))
            continue;
          sites++;
          expect(visited, contains((x, y)), reason: 'Desconectado en ($x,$y)');
        }
      }
      expect(sites, greaterThan(70));
    },
  );

  test(
    'hay santuarios insulares con puentes, un canal y acantilados de roca',
    () {
      const seed = 45;
      final w = World(seed);
      var islands = 0;
      for (int i = 2; i < 20; i++) {
        final region = hashCell(i, 2, seed + 811);
        if (region % 5 != 0) continue;
        islands++;
        final cx = i * 32 + 13 + region % 7,
            cy = 2 * 32 + 13 + (region ~/ 13) % 7;
        expect(w.tile(cx, cy).feature, 'shrine');
        final count = <String, int>{};
        for (int x = -12; x <= 12; x++) {
          for (int y = -12; y <= 12; y++) {
            final tile = w.tile(cx + x, cy + y);
            count[tile.land] = (count[tile.land] ?? 0) + 1;
          }
        }
        expect(count['water'], greaterThan(80));
        expect(count['rock'], greaterThan(6));
        expect(count['road'], greaterThan(10));
      }
      expect(islands, greaterThan(0));
    },
  );

  test(
    'las herramientas reducen el tiempo de recolección, suben el rendimiento y se puede interrumpir',
    () {
      final basic = campaign()
        ..x = -4
        ..y = -1;
      final initialWood = basic.resources['wood'];
      final advanced = restored(basic);
      advanced.extra['tools'] = 4;
      for (final s in [basic, advanced]) {
        s.target(-4, -1);
        s.step(.5);
      }
      expect(basic.gathering, isTrue);
      expect(advanced.gathering, isFalse);
      final resumed = restored(basic);
      expect(resumed.gathering, isTrue);
      resumed.step(1);
      expect(resumed.feature(-4, -1), '');
      expect(
        advanced.resources['wood'],
        greaterThan(resumed.resources['wood']!),
      );
      basic.move(1, 0);
      basic.step(1);
      expect(basic.gathering, isFalse);
      expect(basic.feature(-4, -1), 'wood');
      expect(basic.resources['wood'], initialWood);
    },
  );

  test(
    'la especialidad del bioma añade materiales y determina qué enemigo custodia el yacimiento',
    () {
      final w = World(144);
      final sample = <String, Cell>{};
      for (int x = 72; x < 156; x++) {
        for (int y = 0; y < 108; y++) {
          final tile = w.tile(x, y);
          final profile = specialties[tile.land];
          if (profile == null ||
              profile.node != tile.feature ||
              hashCell(x, y, 144 + 903) % 4 != 0)
            continue;
          sample.putIfAbsent(tile.land, () => (x, y));
        }
      }
      expect(sample.keys, unorderedEquals(specialties.keys));
      for (final entry in sample.entries) {
        final (tx, ty) = entry.value;
        final s = campaign()
          ..x = tx.toDouble()
          ..y = ty.toDouble();
        final profile = specialties[entry.key]!;
        final initial = s.resources[profile.extra]!;
        s.target(s.x, s.y);
        s.step(1.25);
        expect(s.resources[profile.extra], greaterThan(initial));
        expect(s.units, hasLength(3));
        expect(
          s.units.every((u) => u.type == profile.guardian && u.guardian),
          isTrue,
        );
        s.gain('crystal', 5);
        s.returnHome();
        s.step(.1);
        expect(s.units, isEmpty);
      }
    },
  );
}
