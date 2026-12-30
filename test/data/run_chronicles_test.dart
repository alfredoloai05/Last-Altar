import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/data/archive.dart';
import 'package:last_altar/game/simulation.dart';

void main() {
  late Directory dir;
  late Archive db;
  Future<void> open() async {
    db = Archive(dir);
    await db.open();
  }

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('altar_memory_');
    await open();
  });
  tearDown(() async {
    await db.close();
    await dir.delete(recursive: true);
  });

  Simulation doomed(int seed) => Simulation(seed: seed, difficulty: 'Héroe')
    ..x = 7
    ..y = 4
    ..altarHp = 1
    ..day = 6
    ..kills = 21
    ..extra['name'] = 'Nerea'
    ..units.add(Unit('ram', 1, 0, 200));
  test(
    'Una caída, un recuerdo y un espacio libre tras reabrir el juego',
    () async {
      final run = doomed(211);
      await db.save(1, run);
      await db.save(2, Simulation(seed: 22, difficulty: 'Aprendiz'));
      final old = await db.load(1);
      expect(await db.chronicles(), isEmpty);
      run.step(.2);
      expect(run.over, isTrue);
      final save = db.save(1, run);
      final duplicate = db.save(1, run);
      final stale = db.save(1, old);
      run.kills = 999;
      await Future.wait([save, duplicate, stale]);
      await db.close();
      await open();
      final record = (await db.chronicles()).single;
      expect(record.lastAttackType, 'ram');
      expect(record.kills, 21);
      expect(record.nights, 5);
      expect(record.heroName, 'Nerea');
      expect(db.history['kills'], 21);
      expect(db.slots.keys, [2]);
      final next = record.restart();
      await db.save(1, next);
      await db.save(1, old);
      expect((await db.load(1)).kills, 0);
      expect(next.extra['runId'], isNot(run.extra['runId']));
      expect((await db.load(2)).seed, 22);
      expect(await db.chronicles(), hasLength(1));
    },
  );
  test(
    'Un fallo de escritura revierte el cierre entero y admite reintento',
    () async {
      final run = doomed(144);
      await db.save(1, run);
      await db.db.customStatement(
        "CREATE TRIGGER fail_legacy BEFORE DELETE ON records BEGIN SELECT RAISE(ABORT, 'Prueba'); END",
      );
      run.step(.2);
      await expectLater(db.save(1, run), throwsException);
      expect(await db.chronicles(), isEmpty);
      expect(db.history, isEmpty);
      await db.close();
      await open();
      expect((await db.load(1)).over, isFalse);
      await db.db.customStatement('DROP TRIGGER fail_legacy');
      await db.save(1, run);
      expect(db.slots, isEmpty);
      expect(await db.chronicles(), hasLength(1));
    },
  );
  test(
    'El legado conserva semillas repetidas por separado y en orden',
    () async {
      for (final n in [1, 2, 1, 3]) {
        final run = doomed(n)..step(.2);
        await db.save(3, run);
      }
      expect((await db.chronicles(limit: 2)).map((e) => e.seed), [3, 1]);
      expect((await db.chronicles(limit: 2, offset: 2)).map((e) => e.seed), [
        2,
        1,
      ]);
      expect(await db.chronicles(offset: 4), isEmpty);
      expect(db.totals()['kills'], 84);
    },
  );
}
