import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/data/archive.dart';
import 'package:last_altar/game/simulation.dart';

void main() {
  test(
    'La patrulla y la herida sobreviven al cierre, la baja queda en el legado',
    () async {
      final dir = await Directory.systemTemp.createTemp('altar_guard_');
      var db = Archive(dir);
      await db.open();
      addTearDown(() async {
        await db.close();
        await dir.delete(recursive: true);
      });

      // A fresh Archive must read both SQLite and the regional building files.
      Future<void> saveAndReopen(Simulation run) async {
        await db.save(1, run);
        await db.close();
        db = Archive(dir);
        await db.open();
      }

      const who = Settler.doros;
      const gate = (-4, 0);
      final post = Structure('barracks', -2, 0, 140);
      final run = Simulation(seed: 417, difficulty: 'Héroe')
        ..day = 6
        ..extra['folk'] = <String, dynamic>{who.name: <String, dynamic>{}}
        ..structures.addAll([
          Structure('house', 2, 0, 140),
          post,
          Structure('gate', gate.$1, gate.$2, 220),
        ]);
      run.resources.updateAll((_, v) => 100);
      expect(run.welcome(who), isTrue);
      expect(run.setWork(who, post), isTrue);
      expect(
        run.organizeGuard(who, role: GuardRole.infantry, squad: 2),
        isTrue,
      );
      expect(run.commandSquad(2, GuardOrder.patrol, gate: gate), isTrue);
      run.skipDay();
      run.step(.4);

      void ambush(Simulation campaign) {
        final pos = campaign.guardPosition(who)!;
        campaign.units
          ..clear()
          ..add(Unit('archer', pos.x, pos.y, 1000, rank: 280));
        campaign.step(.05);
        campaign.units.clear();
      }

      ambush(run);
      await saveAndReopen(run);
      final resting = await db.load(1);
      expect(resting.guardWounded(who), isTrue);
      expect(resting.guardRisk(who), isFalse);
      expect(resting.guardReady(who), isFalse);
      expect(resting.guardPosition(who), isNull);
      expect(resting.squadMembers(2), [who]);
      expect(resting.guardRole(who), GuardRole.infantry);
      expect(resting.squadOrder(2), GuardOrder.patrol);
      expect(resting.squadGate(2), gate);
      expect(resting.fallenGuards, isEmpty);

      expect(resting.returnWounded(who), isTrue);
      resting.step(.15);
      await saveAndReopen(resting);
      final exposed = await db.load(1);
      expect(exposed.guardRisk(who), isTrue);
      expect(exposed.guardHealth(who), exposed.guardMaxHealth(who) / 2);
      expect(exposed.guardPosition(who), resting.guardPosition(who));
      ambush(exposed);
      expect(exposed.over, isFalse);
      final loss = exposed.fallenGuards.single;
      expect(loss, contains(who.title));
      expect(loss, contains(GuardRole.infantry.label));

      await saveAndReopen(exposed);
      final survivors = await db.load(1);
      expect(survivors.residents, isNot(contains(who)));
      expect(survivors.refugees, isNot(contains(who)));
      expect(
        survivors.structures.singleWhere((s) => s.type == 'barracks').worker,
        isNull,
      );
      expect(survivors.fallenGuards, [loss]);
      expect(await db.chronicles(), isEmpty);

      survivors
        ..altarHp = 1
        ..units.add(Unit('runner', 1, 0, 200))
        ..step(.05);
      expect(survivors.over, isTrue);
      await saveAndReopen(survivors);
      expect(db.slots, isEmpty);
      final record = (await db.chronicles()).single;
      expect(record.lastAttackType, 'runner');
      expect(record.fallenGuards, [loss]);
      expect(record.fallenCompanions, isEmpty);
      expect(record.restart().fallenGuards, isEmpty);
    },
  );
}
