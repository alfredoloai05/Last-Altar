import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/data/archive.dart';
import 'package:last_altar/game/navigation.dart';
import 'package:last_altar/game/simulation.dart';
import 'package:last_altar/game/world.dart';

Simulation _summer() => Simulation(seed: 417, difficulty: 'Héroe')
  ..day = 6
  ..phaseLeft = 196;
Simulation _resume(Simulation s) =>
    Simulation.fromJson(jsonDecode(jsonEncode(s.toJson())));
void _touch(Simulation s, int x, int y, {double seconds = .08}) {
  s.x = x.toDouble();
  s.y = y.toDouble();
  s.target(s.x, s.y);
  s.step(seconds);
}

void main() {
  test(
    'Niebla compacta conserva bordes y coordenadas negativas incluso tras recargar',
    () {
      final mask = ExplorationMask();
      final expected = <Cell>{};
      for (final i in [
        -65,
        -64,
        -33,
        -32,
        -31,
        -1,
        0,
        1,
        30,
        31,
        32,
        33,
        63,
        64,
      ]) {
        for (final j in [-32, -1, 0, 31, 32]) {
          final p = (i, j);
          mask.add(p);
          mask.add(p);
          expected.add(p);
          expect(mask.contains(p), isTrue);
        }
      }
      expect(mask.length, expected.length);
      expect(mask, unorderedEquals(expected));
      expect(mask.contains(null), isFalse);
      expect(mask.contains((32, 5)), isFalse);
      mask.clear();
      expect(mask, isEmpty);
      for (int i = 0; i < 32; i++)
        for (int j = 0; j < 32; j++) mask.add((i, j));
      expect(mask.regionCount, 1);
      expect(mask.length, 1024);
      final s = _summer();
      final d = s.toJson()
        ..['known'] = [
          for (final p in expected) [p.$1, p.$2],
        ];
      final reloaded = _resume(Simulation.fromJson(d));
      for (final p in expected) expect(reloaded.revealed(p.$1, p.$2), isTrue);
    },
  );

  test('Estaciones en ciclos de veinte días y terreno inicial estable', () {
    final s = _summer();
    final first = Simulation(seed: 417, difficulty: 'Héroe');
    final before = s.toJson()['rng'];
    for (final day in [1, 5, 6, 8, 10, 11, 15, 16, 20, 21, 1201]) {
      s.day = day;
      expect(s.season, Season.values[((day - 1) ~/ 5) % 4]);
      expect(s.seasonDay, inInclusiveRange(1, 5));
      expect(_resume(s).weather, s.weather);
      for (int i = -10; i <= 10; i++)
        for (int j = -10; j <= 10; j++) {
          expect(s.feature(i, j), first.feature(i, j));
        }
    }
    expect(s.toJson()['rng'], before);
  });

  test(
    'Cada incendio permite una sola intervención y rebrota aunque no lo veas',
    () {
      final s = _summer();
      const x = 16, y = 19;
      expect(s.feature(x, y), 'wildfire');
      expect(s.fieldHint(x, y), isNull);
      _touch(s, x, y);
      expect(s.choices, hasLength(3));
      expect(s.fieldHint(x, y), contains('Apaga'));
      final leave = _resume(s)..choose(2);
      final collect = _resume(s)..choose(1);
      final failed = _resume(s)..resources['herb'] = 0;
      failed.choose(0);
      expect(failed.feature(x, y), 'wildfire');
      expect(collect.stock('ember'), 1);
      expect(collect.feature(x, y), isEmpty);
      _touch(collect, x, y);
      expect(collect.stock('ember'), 1);
      final wood = s.stock('wood'), herb = s.stock('herb');
      s.choose(0);
      expect(s.stock('wood'), wood + 5);
      expect(s.stock('herb'), herb - 1);
      expect(s.regionMemories.single.note, 'Incendio apagado');
      leave.day++;
      expect(leave.feature(x, y), 'regrowth');
      for (final run in [leave, collect, s]) {
        final r = _resume(run)..day = 9;
        expect(r.feature(x, y), 'wood');
      }
      final old = Simulation.fromJson(
        _summer().toJson()..['worldRevision'] = 4,
      );
      expect(old.feature(x, y), isNot('wildfire'));
    },
  );

  test(
    'El faro transforma la zona y el don de temporada solo se cobra una vez',
    () {
      final s = _summer();
      _touch(s, 36, 21);
      expect(s.choiceTitle, contains('Faro'));
      final other = _resume(s)..choose(1);
      expect(other.stock('iron'), s.stock('iron') + 4);
      expect(_resume(other).feature(36, 21), isEmpty);
      s.choose(0);
      expect(s.feature(36, 21), 'beacon');
      expect(s.stock('crystal'), 0);
      expect(s.stock('stone'), 10);
      for (final p in [(36, 18), (37, 23)]) {
        _touch(s, p.$1, p.$2, seconds: 1.35);
        expect(s.stock('crystal'), greaterThanOrEqualTo(1));
        expect(s.extra['archiveGift'], 6);
        expect(s.extra['seasonGift'], 6);
      }
      expect(s.regionMemories.map((m) => m.note), [
        'Don de verano',
        'Faro restaurado',
      ]);
      expect(s.stock('ember'), 3);
    },
  );

  test(
    'La ayuda se puede posponer, evacuar o ganar y la retirada no da la victoria',
    () {
      final s = _summer();
      const x = 19, y = 15;
      expect(s.invadedVillage(x, y), isTrue);
      _touch(s, x, y);
      expect(s.choices.first, startsWith('Defender'));
      final bypass = _resume(s)..choose(2);
      expect(bypass.refugees, isEmpty);
      expect(bypass.noticeAction, NoticeAction.trade);
      expect(bypass.invadedVillage(x, y), isTrue);
      final saved = _resume(s)..choose(1);
      expect(saved.freedVillage(x, y), isTrue);
      expect(saved.stock('herb'), s.stock('herb') - 2);
      expect(saved.stock('wood'), s.stock('wood') - 6);
      expect(saved.refugees, hasLength(1));
      expect(_resume(saved).invadedVillage(x, y), isFalse);
      s.choose(0);
      expect(s.units, hasLength(2));
      expect(s.units.every((u) => u.guardian), isTrue);
      final fled = _resume(s)
        ..x = 1
        ..y = 1
        ..step(.3);
      expect(fled.units, isEmpty);
      expect(fled.freedVillage(x, y), isFalse);
      expect(fled.refugees, isEmpty);
      for (final u in s.units) {
        u.x = s.x + .6;
        u.y = s.y;
        u.hp = 1;
      }
      final r = _resume(s);
      for (int i = 0; i < 4 && !r.freedVillage(x, y); i++) {
        expect(r.attack(), isTrue);
        r.step(.72);
      }
      expect(r.freedVillage(x, y), isTrue);
      expect(r.refugees, hasLength(1));
      expect(r.stock('gold'), greaterThanOrEqualTo(12));
      expect(_resume(r).regionMemories.single.note, 'Aldea defendida');
    },
  );

  test(
    'El peregrino ofrece una pista sin abrir niebla o un pago limitado al día',
    () {
      final s = _summer();
      _touch(s, -21, 0);
      expect(s.pilgrimAt(-21, 0), isTrue);
      final known = s.toJson()['known'];
      final hint = _resume(s)..choose(1);
      expect(hint.latestLegend, isNotNull);
      expect(hint.toJson()['known'], known);
      expect(hint.noticeAction, NoticeAction.discovery);
      s.choose(0);
      expect(s.stock('shard'), 1);
      final resumed = _resume(s);
      _touch(resumed, -21, 0);
      expect(resumed.choices, isEmpty);
      expect(resumed.stock('shard'), 1);
      expect(resumed.noticeAction, NoticeAction.trade);
    },
  );

  test(
    'La cripta suspende el exterior. Los faros persisten al rotar el diario y reabrir SQLite',
    () async {
      final dir = await Directory.systemTemp.createTemp('last_altar_region_');
      var archive = Archive(dir);
      await archive.open();
      addTearDown(() async {
        await archive.close();
        await dir.delete(recursive: true);
      });
      final s = _summer();
      _touch(s, 36, 21);
      s.choose(0);
      _touch(s, 19, 15);
      s.choose(1);
      final saved = s.toJson();
      (saved['extra']['regionLog'] as List).addAll([
        for (int i = 0; i < regionMemoryLimit - 2; i++) [6, i, 0, 'Lugar $i'],
      ]);
      final game = Simulation.fromJson(saved);
      _touch(game, 16, 19);
      game.choose(1);
      expect((game.extra['regionLog'] as List).length, regionMemoryLimit);
      expect(
        game.regionMemories.any((m) => m.note == 'Faro restaurado'),
        isFalse,
      );
      _touch(game, 13, -2);
      expect(game.inDungeon, isTrue);
      final left = game.phaseLeft;
      game.step(1);
      expect(game.phaseLeft, left);
      expect(game.regionMemories, isEmpty);
      await archive.save(1, game);
      await archive.close();
      archive = Archive(dir);
      await archive.open();
      final resumed = await archive.load(1);
      expect(resumed.inDungeon, isTrue);
      resumed.returnHome();
      expect(resumed.phaseLeft, left);
      expect(resumed.freedVillage(19, 15), isTrue);
      expect(resumed.feature(36, 21), 'beacon');
      expect(resumed.regionMemories.first.note, 'Brasas del bosque');
      expect(resumed.feature(16, 19), isEmpty);
    },
  );
}
