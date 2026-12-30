import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/domain/story.dart';
import 'package:last_altar/domain/workshop.dart';
import 'package:last_altar/game/simulation.dart';

Simulation _campaign([String mode = 'Héroe']) =>
    Simulation(seed: 240425, difficulty: mode);

void main() {
  test('La espada inicial se entrega una vez, incluso si se vende', () {
    final s = _campaign();
    final w = Workshop(s)
      ..equipStarterSword()
      ..equipStarterSword();
    expect(w.bag, hasLength(1));
    expect(w.equipped(0), w.bag.single);
    expect(w.d['weapon'], 'Espada');
    expect(w.d['bonusDamage'], 2);
    expect(w.bag.single['life'], 100);
    expect(s.xp, 0);
    w.equip(w.bag.single);
    expect(w.sell(w.bag.single), contains('Venta'));
    final resumed = Workshop(Simulation.fromJson(s.toJson()))
      ..equipStarterSword();
    expect(resumed.bag, isEmpty);
    expect(resumed.d['weapon'], 'Puños');
  });

  test('El prólogo permite una defensa, pero no un arsenal gratuito', () {
    for (final mode in ['Aprendiz', 'Héroe', 'Pesadilla', 'Caos']) {
      final s = _campaign(mode);
      final w = Workshop(s)..equipStarterSword();
      expect(Chronicle(s).choose('spark', 0), isTrue);
      expect(s.build('archer', 2, 0), isTrue, reason: mode);
      expect(s.build('archer', -2, 0), isFalse, reason: mode);
      final before = Map.of(s.resources);
      for (int id = 1; id < 12; id++) {
        expect(w.craft(id), contains('materiales'));
      }
      expect(w.buy(3), contains('insuficiente'));
      expect(s.resources, before);
      expect(w.bag, hasLength(1));
    }
  });

  test(
    'El cofre inicial aporta provisiones sin regalar equipo ni esencias',
    () {
      final s = _campaign();
      final w = Workshop(s)..equipStarterSword();
      final before = Map.of(s.resources);
      s.target(4, -1);
      s.step(4);
      w.tick();
      expect(s.resources['gold']! - before['gold']!, inInclusiveRange(4, 7));
      expect(s.resources['crystal'], before['crystal']! + 1);
      expect(s.resources['divine'], 0);
      expect(s.resources['void'], 0);
      final resumed = Simulation.fromJson(s.toJson());
      resumed.target(4, -1);
      resumed.step(1);
      final resumedGear = Workshop(resumed)..tick();
      expect(resumed.resources, s.resources);
      expect(resumedGear.bag, hasLength(1));
    },
  );

  test(
    'El desbloqueo limita la mejora y la fusión sin gastar antes de tiempo',
    () {
      final s = _campaign();
      s.resources.updateAll((_, _) => 1000);
      expect(s.build('archer', 1, 0), isTrue);
      expect(s.build('archer', -1, 0), isTrue);
      final tower = s.structures[1];
      expect(s.fusionPlan(tower)!.consume.single, s.structures.last);
      final before = Map.of(s.resources);
      final xp = s.xp;
      for (final day in [1, 2]) {
        s.day = day;
        s.upgrade(tower);
        s.fuse(tower);
        expect(tower.level, 1);
        expect(s.structures, hasLength(3));
        expect(s.xp, xp);
        expect(s.resources, before);
      }
      s.day = 3;
      s.fuse(tower);
      expect(tower.level, 2);
      expect(s.structures, hasLength(2));
      expect(s.resources, before);
      for (final day in [6, 11, 21]) {
        final level = tower.level;
        expect(s.upgradeDay(tower), day);
        s.day = day - 1;
        s.upgrade(tower);
        expect(tower.level, level);
        s.day = day;
        final cost = s.upgradeCost(tower);
        final stock = Map.of(s.resources);
        s.upgrade(tower);
        expect(tower.level, level + 1);
        for (final item in cost.entries) {
          expect(s.resources[item.key], stock[item.key]! - item.value);
        }
      }
      expect(tower.level, 5);
    },
  );

  test(
    'El plano de fusión informa de combinaciones especiales y sus fechas',
    () {
      final s = _campaign()..day = 3;
      s.resources.updateAll((_, _) => 1000);
      expect(s.build('archer', 1, 0), isTrue);
      expect(s.build('poison', -1, 0), isTrue);
      final tower = s.structures[1];
      expect(s.fusionDay(tower), 6);
      s.fuse(tower);
      expect(tower.blessing, isEmpty);
      s.day = 6;
      s.fuse(tower);
      expect(tower.blessing, 'Colmillo');
      expect(s.build('void', -1, 0), isTrue);
      expect(s.build('divine', 0, 2), isTrue);
      expect(s.fusionDay(tower), 11);
      expect(s.fusionPlan(tower)!.consume, hasLength(2));
      s.fuse(tower);
      expect(s.structures, hasLength(4));
      s.day = 11;
      s.fuse(tower);
      expect(tower.blessing, 'Quimera');
      expect(s.structures, hasLength(2));
    },
  );

  test('Las primeras murallas se mejoran desde el día uno', () {
    final s = _campaign();
    expect(s.build('wall', -1, 0), isTrue);
    final wall = s.structures.last;
    s.upgrade(wall);
    expect(wall.level, 2);
    expect(s.upgradeDay(wall), 3);
  });

  test('Repetir una torre encarece la obra sin inflar el reembolso', () {
    final s = _campaign();
    s.resources.updateAll((_, _) => 500);
    final first = s.cost('archer');
    final poison = s.cost('poison');
    for (final x in [1, 2, 3, 4]) {
      expect(s.build('archer', x, 0), isTrue);
    }
    expect(s.cost('archer')['wood'], greaterThan(first['wood']!));
    expect(s.cost('poison'), poison);
    final wood = s.resources['wood']!;
    s.dismantle(s.structures[1]);
    expect(s.resources['wood']! - wood, lessThan(first['wood']!));
  });

  test('Reubicar una fábrica conserva la espera de su primera entrega', () {
    final s = _campaign();
    expect(s.build('sawmill', -2, 0), isTrue);
    final stock = s.resources['wood'];
    s.step(15);
    expect(s.resources['wood'], stock);
    expect(s.relocate(s.structures.last, 2, 0), isTrue);
    final resumed = Simulation.fromJson(s.toJson());
    resumed.step(8);
    expect(resumed.resources['wood'], stock);
    resumed.step(2);
    expect(resumed.resources['wood'], stock! + 3);
  });

  test('Forja, mercader y cofres progresan sin degradar equipo guardado', () {
    final s = _campaign();
    s.resources.updateAll((_, _) => 1000);
    final w = Workshop(s)..create(4, 0);
    w.equip(w.bag.single);
    final item = w.bag.single;
    for (final day in [3, 6, 11, 21, 31]) {
      s.day = day - 1;
      expect(w.improveDay(item), day);
      final stock = Map.of(s.resources);
      expect(w.improve(item), contains('día $day'));
      expect(s.resources, stock);
      s.day = day;
      final cost = w.improveCost(item);
      expect(w.improve(item), contains('completada'));
      for (final e in cost.entries) {
        expect(s.resources[e.key], stock[e.key]! - e.value);
      }
    }
    expect(w.d['range'], 6.5);
    // Simulate an older save whose upgrades predate the new milestones.
    s.day = 1;
    final legacy = Workshop(Simulation.fromJson(s.toJson()))..refresh();
    expect(legacy.equipped(0)!['rank'], 5);
    expect(legacy.d['range'], 6.5);
    legacy.d['chests'] = 1;
    legacy.tick();
    expect(legacy.bag.last['rank'], 0);
    expect(legacy.s.noticeAction, NoticeAction.equipment);
    expect(legacy.pieceRank, 0);
    final price = legacy.piecePrice;
    final gold = legacy.s.resources['gold']!;
    expect(legacy.buy(3), contains('Adquiriste'));
    expect(legacy.s.resources['gold'], gold - price);
  });

  test('La segunda noche suma refuerzos y los enemigos llegan en grupos', () {
    final first = _campaign()..skipDay();
    final second = _campaign()
      ..day = 2
      ..skipDay();
    final nightmare = _campaign('Pesadilla')
      ..day = 2
      ..skipDay();
    expect(first.message, contains('Atacar'));
    expect(
      second.toJson()['totalWave'],
      greaterThan(first.toJson()['totalWave']),
    );
    expect(
      nightmare.toJson()['totalWave'],
      greaterThan(second.toJson()['totalWave']),
    );
    first.step(.7);
    second.step(.7);
    expect(first.units, hasLength(1));
    expect(second.units, hasLength(2));
  });
}
