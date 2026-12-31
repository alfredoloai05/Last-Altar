import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/data/archive.dart';
import 'package:last_altar/domain/workshop.dart';
import 'package:last_altar/game/simulation.dart';
import 'package:last_altar/game/world.dart';

Simulation campaign(int n) => Simulation(seed: n, difficulty: 'Héroe');

void main() {
  late Directory dir;
  late Archive archive;
  setUp(() async {
    dir = await Directory.systemTemp.createTemp('last_altar_save_');
    archive = Archive(dir);
    await archive.open();
  });
  tearDown(() async {
    await archive.close();
    if (await dir.exists()) await dir.delete(recursive: true);
  });
  Future<void> reopen() async {
    await archive.close();
    archive = Archive(dir);
    await archive.open();
  }

  test('Las ruinas despejadas solo desaparecen en su propia campaña', () async {
    final s = campaign(417);
    final stock = s.stock('stone');
    s.target(-5, 0);
    s.step(5);
    expect(s.feature(-5, 0), isEmpty);
    await archive.save(1, s);
    await archive.save(2, campaign(417));
    await reopen();
    final a = await archive.load(1), b = await archive.load(2);
    expect(a.stock('stone'), stock + 2);
    expect(a.feature(-5, 0), isEmpty);
    expect(b.stock('stone'), stock);
    expect(b.feature(-5, 0), 'ruin');
  });

  test(
    'Dos aldeas de la misma semilla conservan mejoras independientes',
    () async {
      final s = campaign(417)..day = 7;
      s.extra['folk'] = <String, dynamic>{
        'doros': <String, dynamic>{},
        'irene': <String, dynamic>{},
      };
      s.resources.updateAll((key, value) => 200);
      expect(s.build('house', -2, 2), isTrue);
      expect(s.welcome(Settler.doros), isTrue);
      expect(s.welcome(Settler.irene), isTrue);
      expect(s.build('mine', -3, 0), isTrue);
      expect(s.setWork(Settler.doros, s.structures.last), isTrue);
      expect(s.build('wall', 0, -4), isTrue);
      final b = Simulation.fromJson(jsonDecode(jsonEncode(s.toJson())));
      expect(s.advanceCity(CityRank.village, CityPolicy.workshops), isTrue);
      expect(b.advanceCity(CityRank.village, CityPolicy.bastions), isTrue);
      await archive.save(1, s);
      await archive.save(2, b);
      await reopen();
      final first = await archive.load(1);
      final second = await archive.load(2);
      expect(first.cityChoices, [CityPolicy.workshops]);
      expect(second.cityChoices, [CityPolicy.bastions]);
      expect(first.cityRepairs, isEmpty);
      expect(first.pantrySpace, second.pantrySpace + 2);
      expect(second.cityWallReduction, 3);
      expect(second.citySince, 7);
      expect(
        second.advanceCity(CityRank.village, CityPolicy.bastions),
        isFalse,
      );
      expect(second.workplace(Settler.doros)!.type, 'mine');
      await archive.save(2, second);
      await reopen();
      expect((await archive.load(2)).cityWallReduction, 3);
      expect((await archive.load(1)).cityWallReduction, 0);
    },
  );

  test(
    'Hefesto conserva el 2/4, la veta agotada y el siguiente destino en disco',
    () async {
      final s = campaign(240425)..pinVow(hephaestusVow);
      final (x, y) = World(s.seed).ashVeins.first;
      s.target(x.toDouble(), y.toDouble());
      for (int i = 0; i < 100 && s.moving; i++) {
        s.step(.25);
      }
      expect(s.ashIron, 2);
      final next = s.planVowTrail()!.end;
      expect(next, isNot((x, y)));
      await archive.save(1, s);
      await archive.save(2, campaign(s.seed));
      await reopen();
      final saved = await archive.load(1);
      expect(saved.pinnedVow, same(hephaestusVow));
      expect(saved.ashIron, 2);
      expect(saved.feature(x, y), isEmpty);
      expect(saved.planVowTrail()!.end, next);
      expect((await archive.load(2)).ashIron, 0);
    },
  );

  test(
    'El taller, las mejoras, la llama y los vínculos se conservan en disco solo durante la campaña',
    () async {
      final s = campaign(766)..day = 7;
      s.resources.updateAll((_, v) => 35);
      for (final key in ingredientNames.keys) {
        s.gainIngredient(key, 9);
      }
      final w = Workshop(s)..equipStarterSword();
      w.dedicate(w.bag.first, Regalia.hunt);
      s.inscribe(inscriptions.first);
      s.prepareSpell(grimoire.first);
      s.brew(4);
      s.potion();
      s.brew(2);
      s.claimVow(vows[1]);
      s.setFlame(4);
      s.units.add(
        Unit('wolf', 2, 2, 80, friendly: true)
          ..bond = (Bond()
            ..name = 'Nube'
            ..trust = 4),
      );
      s.build('house', 2, 0);
      await archive.save(1, s);
      await reopen();
      final loaded = await archive.load(1);
      final gear = Workshop(loaded)..refresh();
      expect(loaded.structures.last.type, 'house');
      expect(gear.dedication(gear.bag.single), Regalia.hunt);
      expect(loaded.sigil, 'Invierno');
      expect(loaded.abilities.first, 'Escarcha');
      expect(loaded.brewName, 'Éter');
      expect(loaded.brewCount, 1);
      expect(loaded.barrier, s.barrier);
      expect(loaded.claimVow(vows[1]), false);
      expect(loaded.pets.first.title, 'Nube');
      expect(loaded.trust(loaded.pets.first), 4);
      expect(loaded.setFlame(1), false);
      expect(loaded.flameLevel, 4);
      loaded.altarHp = 0;
      loaded.step(.05);
      await archive.save(1, loaded);
      await archive.save(1, campaign(766));
      await reopen();
      final fresh = await archive.load(1);
      expect(fresh.pets, isEmpty);
      expect(fresh.brewSlot, 0);
      expect(fresh.stock('dew'), 0);
      expect(fresh.abilities.first, 'Corte');
      expect(fresh.flameLevel, 2);
      expect(fresh.fulfilled(vows[1]), false);
    },
  );

  test(
    'la misma campaña no puede ocupar dos espacios aunque se guarde en paralelo',
    () async {
      final s = campaign(55)..kills = 10;
      final first = archive.save(1, s);
      final duplicate = expectLater(archive.save(2, s), throwsStateError);
      await Future.wait([first, duplicate]);
      expect(archive.slots.keys, [1]);
      expect(archive.totals()['kills'], 10);
      await reopen();
      final resumed = await archive.load(1);
      await expectLater(archive.save(2, resumed), throwsStateError);
      resumed.altarHp = 0;
      resumed.step(1 / 30);
      await archive.save(1, resumed);
      expect(archive.slots, isEmpty);
      expect(archive.totals()['kills'], 10);
      await archive.save(2, campaign(55));
      expect(archive.slots.keys, [2]);
    },
  );

  File region(String name) => File('${dir.path}/$name');
  List<String> names(int slot) =>
      (archive.slots[slot]!['regions'] as Map).values.cast<String>().toList();

  test(
    'SQLite y regiones gzip sobreviven al reinicio con cifras negativas, equipo y ajustes',
    () async {
      final s = campaign(-71);
      s.resources.updateAll((_, _) => 100);
      final options = <String, dynamic>{'particles': false, 'limit': 30};
      final pending = archive.preferences(options);
      options['limit'] = 60;
      await pending;
      s.build('archer', -2, 0);
      s.build('archer', 2, 0);
      s.build('wall', -1, -1);
      s.target(-4, -1);
      s.step(4);
      final workshop = Workshop(s);
      workshop.craft(1);
      await archive.save(1, s);
      expect(await File('${dir.path}/altar.db').exists(), isTrue);
      expect(names(1), hasLength(4));
      final records = <String>[];
      for (final name in names(1)) {
        final data = jsonDecode(
          utf8.decode(gzip.decode(await region(name).readAsBytes())),
        );
        records.addAll((data as Map).keys.cast<String>());
      }
      expect(records, containsAll(['used', 'structures', 'known']));
      final orphan = region('orphan.region');
      await orphan.writeAsBytes([0, 1, 2]);
      await reopen();
      expect(await orphan.exists(), isFalse);
      expect(archive.settings, {'particles': false, 'limit': 30});
      final loaded = await archive.load(1);
      expect(loaded.resources, s.resources);
      expect(loaded.feature(-4, -1), '');
      expect(loaded.structures.map((b) => b.x), [0, -2, 2, -1]);
      expect(Workshop(loaded).equipped(0), workshop.equipped(0));
      expect(loaded.extra['runId'], s.extra['runId']);
    },
  );

  test(
    'solo se reemplaza la región modificada y se limpia la versión anterior',
    () async {
      final s = campaign(72);
      await archive.save(1, s);
      final initial = names(1);
      s.hp = 37;
      await archive.save(1, s);
      expect(names(1), initial);
      s.build('wall', -2, 0);
      await archive.save(1, s);
      final updated = names(1);
      expect(updated.where(initial.contains), hasLength(initial.length - 1));
      for (final old in initial) {
        expect(await region(old).exists(), updated.contains(old));
      }
      expect((await archive.load(1)).hp, 37);
    },
  );

  test(
    'guardar captura valores inmutables y mantiene la cola aun si una petición falla',
    () async {
      final s = campaign(19);
      expect(() => archive.save(0, s), throwsRangeError);
      expect(() => archive.save(4, s), throwsRangeError);
      final initialWood = s.resources['wood'];
      final saved = archive.save(1, s);
      s.hp = 42;
      s.gain('wood', 80);
      s.extra['learned'].add('Halo');
      await saved;
      final first = await archive.load(1);
      expect(first.hp, 120);
      expect(first.resources['wood'], initialWood);
      expect(first.extra['learned'], isEmpty);
      await expectLater(archive.save(1, campaign(88)), throwsStateError);
      final again = archive.save(1, s);
      s.hp = 20;
      final last = archive.save(1, s);
      await Future.wait([again, last]);
      expect((await archive.load(1)).hp, 20);
    },
  );

  test(
    'derrota y autoguardado simultáneos no reviven la campaña ni duplican su historial',
    () async {
      final first = campaign(77)
        ..day = 7
        ..kills = 23
        ..bosses = 3
        ..deaths = 4
        ..elapsed = 50.5;
      first.gain('iron', 8);
      first.extra['bestiary'].addAll(['skeleton', 'harpy']);
      final second = campaign(78)
        ..kills = 2
        ..day = 3;
      second.extra['bestiary'].addAll(['harpy', 'ram']);
      final third = Simulation(seed: 79, difficulty: 'Caos')..day = 4;
      await Future.wait([
        archive.save(1, first),
        archive.save(2, second),
        archive.save(3, third),
      ]);
      expect(archive.slots.keys, containsAll([1, 2, 3]));
      final previous = Simulation.fromJson(first.toJson());
      final regionsBefore = names(1);
      final a = archive.save(1, first);
      first.altarHp = 0;
      first.step(.1);
      final b = archive.save(1, first);
      final c = archive.save(1, previous);
      await Future.wait([a, b, c]);
      expect(archive.slots.keys, unorderedEquals([2, 3]));
      for (final name in regionsBefore) {
        expect(await region(name).exists(), isFalse);
      }
      await reopen();
      await archive.save(1, first);
      await archive.save(1, previous);
      expect(archive.slots.containsKey(1), isFalse);
      final stats = archive.totals();
      expect(stats['bestiary'], ['harpy', 'ram', 'skeleton']);
      expect(stats['Héroe'], 6);
      expect(stats['Caos'], 3);
      expect(stats['kills'], 25);
      expect(stats['bosses'], 3);
      expect(stats['loot'], 8);
      expect(stats['elapsed'], 50.5);
      expect(archive.history['deaths'], 4);
      expect((await archive.load(2)).seed, 78);
      expect((await archive.load(3)).seed, 79);
      await archive.save(1, campaign(80));
      expect((await archive.load(1)).kills, 0);
    },
  );

  test(
    'se reanuda dentro de una sala con el exterior y su proyectil suspendidos',
    () async {
      final s = campaign(91)
        ..day = 12
        ..x = 13
        ..y = -2;
      s.skipDay();
      s.phaseLeft = 40;
      s.altarHp = 350;
      s.shots.add(Shot('arrow', -1, 2, -2, 4, .37));
      s.units.add(Unit('ram', -6, -5, 80));
      s.target(13, -2);
      s.step(.1);
      expect(s.inDungeon, isTrue);
      await archive.save(3, s);
      await reopen();
      final loaded = await archive.load(3);
      expect(loaded.room, 1);
      expect(
        loaded.units.map((u) => u.toJson()),
        s.units.map((u) => u.toJson()),
      );
      loaded.step(1);
      loaded.returnHome();
      expect(loaded.phaseLeft, 40);
      expect(loaded.altarHp, 350);
      expect(loaded.shots.single.life, .37);
      expect(loaded.units.single.type, 'ram');
    },
  );

  test('un nombre inválido o una versión incompatible no se cargan', () async {
    final s = campaign(16);
    await archive.save(2, s);
    final snapshot = archive.slots[2]!;
    snapshot['generator'] = 999;
    await expectLater(archive.load(2), throwsFormatException);
    snapshot['generator'] = 1;
    final refs = snapshot['regions'] as Map;
    refs[refs.keys.first] = '../outside.region';
    await expectLater(archive.load(2), throwsFormatException);
  });

  test(
    'una región corrupta no afecta otros espacios y se puede volver a guardar',
    () async {
      final s = campaign(87);
      await archive.save(1, s);
      await archive.save(2, campaign(88));
      final broken = region(names(1).first);
      await broken.writeAsBytes([99, 88, 77]);
      await expectLater(archive.load(1), throwsA(anything));
      expect((await archive.load(2)).seed, 88);
      await archive.save(1, s);
      expect((await archive.load(1)).seed, 87);
      expect(await broken.exists(), isFalse);
    },
  );
}
