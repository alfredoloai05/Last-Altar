import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/game/navigation.dart';
import 'package:last_altar/game/simulation.dart';

Simulation game([int seed = 555, String difficulty = 'Héroe']) =>
    Simulation(seed: seed, difficulty: difficulty);
Simulation reload(Simulation game) =>
    Simulation.fromJson(jsonDecode(jsonEncode(game.toJson())));
void arrive(Simulation sim, double tx, double ty) {
  sim.target(tx, ty);
  for (int i = 0; i < 600 && sim.moving; i++) sim.step(1 / 30);
  expect(sim.moving, isFalse);
}

void main() {
  group('Mundo', () {
    test(
      'la generación es estable al cruzar regiones y visitar coordenadas negativas',
      () {
        final a = game(), b = game(), c = game(17);
        final points = [
          for (int i = -40; i < 40; i++) (i * 32 - 1, i * 32 + 5),
        ];
        final tiles = [for (final p in points) a.terrain(p.$1, p.$2)];
        expect(tiles, [for (final p in points) b.terrain(p.$1, p.$2)]);
        expect(tiles.reversed, [
          for (final p in points.reversed) a.terrain(p.$1, p.$2),
        ]);
        expect(tiles, isNot([for (final p in points) c.terrain(p.$1, p.$2)]));
        expect(a.feature(-4, -1), 'wood');
        expect(a.feature(3, -3), 'stone');
        expect(a.revealed(15, 0), isFalse);
      },
    );
    test('la ruta rodea muros y tiene límite de búsqueda', () {
      final path = findPath((0, 0), (2, 0), (p) => p == (1, 0));
      expect(path, hasLength(4));
      expect(path.last, (2, 0));
      expect(findPath((0, 0), (2, 0), (p) => p == (2, 0)), isEmpty);
      expect(findPath((0, 0), (1000, 1000), (_) => false, budget: 10), isEmpty);
      final field = FlowField(4)..rebuild((p) => p == (1, 0) ? 100 : 1);
      expect(field.next((2, 0)), isNot((1, 0)));
    });
    test('recolectar, guardar y regenerar después de tres días', () {
      final s = game();
      final wood = s.resources['wood']!;
      arrive(s, -4, -1);
      expect(s.resources['wood'], greaterThan(wood));
      expect(s.feature(-4, -1), '');
      final r = reload(s);
      expect(r.feature(-4, -1), '');
      r.day += 3;
      expect(r.feature(-4, -1), 'wood');
      r.gain('crystal', 5);
      final crystals = r.resources['crystal']!;
      r.returnHome();
      expect(r.x, 1);
      expect(r.resources['crystal'], crystals - 5);
    });
    test('santuarios, montura, compañía, cofre y aldea', () {
      final s = game();
      s.ride();
      expect(s.mounted, isFalse);
      arrive(s, 5, 3);
      s.ride();
      expect(s.mounted, isTrue);
      expect(s.extra['taming'], 1);
      for (final kind in ['wolf', 'eagle', 'cerberus', 'phoenix'])
        s.recruit(kind);
      expect(s.pets.where((p) => p.active), hasLength(2));
      expect(s.garrison.map((p) => p.type), ['cerberus', 'phoenix']);
      expect(s.pets.last.order, 'Defender');
      final coins = s.resources['gold']!;
      arrive(s, 4, -1);
      expect(s.resources['gold'], greaterThan(coins));
      expect(s.feature(4, -1), isEmpty);
      arrive(s, -4, -5);
      expect(s.extra['village'], 1);
      expect(reload(s).pets, hasLength(4));
    });
    test(
      'la palanca cancela el recorrido automático y no queda pulsada al cargar',
      () {
        final s = game();
        s.target(5, 3);
        s.step(.1);
        final old = s.x;
        s.move(-1, 0);
        s.step(.5);
        expect(s.x, lessThan(old));
        expect(s.targetX, isNull);
        expect(reload(s).moving, isFalse);
        s.move(0, 0);
        expect(s.moving, isFalse);
      },
    );
    test('continúa el camino al cargar un destino pendiente', () {
      final s = game()
        ..target(4, -1)
        ..step(.5);
      final r = reload(s);
      s.step(3);
      r.step(3);
      expect(r.toJson(), s.toJson());
      expect(r.feature(4, -1), isEmpty);
    });
  });
  group('Interior', () {
    test(
      'noche 12 conserva un proyectil en vuelo, portales, producción y 35 % del altar',
      () {
        final s = game()..day = 12;
        s.build('sawmill', 2, 0);
        s.skipDay();
        s.x = 13;
        s.y = -2;
        s.altarHp = s.altarMax * .35;
        s.phaseLeft = 40;
        s.shots.add(Shot('arrow', 1, 0, 2, 3, .33));
        s.units.add(Unit('skeleton', 8, 8, 100));
        final portals = [...s.portals];
        arrive(s, 13, -2);
        expect(s.inDungeon, isTrue);
        final r = reload(s);
        r.step(1);
        expect(r.inDungeon, isTrue);
        expect(r.phaseLeft, 40);
        expect(r.structures.last.wear, 0);
        r.returnHome();
        expect(r.phaseLeft, 40);
        expect(r.portals, portals);
        expect(r.shots.single.life, closeTo(.33, 1e-8));
        expect(r.units.single.x, 8);
        expect(r.altarHp, 350);
        r.step(.5);
        expect(r.phaseLeft, closeTo(39.5, 1e-7));
      },
    );
    test(
      'cada ruta ofrece tres salas, un cofre por sala y una reliquia exclusiva',
      () {
        final s = game();
        arrive(s, -14, 3);
        expect(s.inDungeon, isTrue);
        expect(s.build('archer', 1, 0), isFalse);
        for (int room = 1; room <= 3; room++) {
          expect(s.room, room);
          expect(s.feature(0, -3), '');
          s.units.clear();
          s.step(.1);
          expect(s.feature(0, -3), 'chest');
          arrive(s, 0, -3);
          expect(s.feature(0, -3), '');
          if (room < 3) arrive(s, room.isEven ? -3 : 3, -4);
        }
        expect(s.extra['relics'], 1);
        arrive(s, 0, 4);
        expect(s.inDungeon, isFalse);
        expect(s.feature(-14, 3), '');
      },
    );
  });
  group('Defensas', () {
    test('construcción y materiales se liquidan juntos', () {
      final s = game();
      final initial = {...s.resources};
      expect(s.build('archer', 0, 0), isFalse);
      expect(s.build('archer', 3, -3), isFalse);
      expect(s.build('archer', 200, 200), isFalse);
      expect(s.build('unknown', 3, 1), isFalse);
      expect(s.resources, initial);
      final amount = s.cost('archer')['wood']!;
      expect(s.build('archer', 2, 0), isTrue);
      expect(s.resources['wood'], initial['wood']! - amount);
      expect(s.build('wall', 2, 0), isFalse);
      s.dismantle(s.structures.last);
      expect(s.resources['wood'], lessThan(initial['wood']!));
      s.dismantle(s.structures.first);
      expect(s.structures.single.type, 'altar');
      s.resources['wood'] = 0;
      expect(s.build('wall', 2, 0), isFalse);
    });
    test(
      'fusión por nivel, secreta y legendaria sin reutilizar componentes',
      () {
        final s = game()..day = 11;
        s.resources.updateAll((_, v) => 1000);
        s.build('archer', 1, 0);
        s.build('archer', -1, 0);
        final tower = s.structures[1];
        s.fuse(tower);
        expect(tower.level, 2);
        expect(s.structures, hasLength(2));
        s.build('poison', 2, 0);
        s.fuse(tower);
        expect(tower.blessing, 'Colmillo');
        final hp = tower.hp;
        s.fuse(tower);
        expect(tower.hp, hp);
        s.build('divine', -2, 0);
        s.build('void', 0, 2);
        s.fuse(tower);
        expect(tower.blessing, 'Quimera');
        expect(s.structures, hasLength(2));
      },
    );
    test('reparar y mejorar respeta el nivel máximo', () {
      final s = game()..day = 11;
      s.resources.updateAll((_, v) => 1000);
      s.build('wall', 1, 0);
      final w = s.structures.last;
      w.hp -= 20;
      expect(s.repairCost(w), isNotEmpty);
      s.repair(w);
      expect(w.hp, w.maxHp);
      expect(s.repairCost(w), isEmpty);
      for (int i = 0; i < 6; i++) s.upgrade(w);
      expect(w.level, 5);
      s.upgrade(s.structures.first);
      expect(s.altarMax, greaterThan(1000));
    });
    test('producción exclusivamente diurna con mantenimiento', () {
      final s = game();
      s.build('sawmill', 3, 0);
      final mill = s.structures.last;
      final before = s.resources['wood']!;
      s.step(13);
      expect(s.resources['wood'], before);
      s.step(12);
      expect(s.resources['wood'], greaterThan(before));
      mill.wear = 1;
      final idle = s.resources['wood'];
      s.step(15);
      expect(s.resources['wood'], idle);
      s.gain('stone', 6);
      s.repair(mill);
      expect(mill.wear, 0);
      s.skipDay();
      s.step(5);
      expect(mill.wear, 0);
    });
    test('las trampas encadenan, ignoran voladores y se recargan', () {
      final s = game();
      s.gain('iron', 1);
      s.build('spikes', -2, 0);
      s.build('bomb', -3, 0);
      final flying = Unit('harpy', -2, 0, 80);
      s.units.addAll([flying, Unit('skeleton', -2, 0, 20)]);
      s.step(.05);
      expect(s.kills, 1);
      expect(s.ultimate, 0);
      expect(flying.hp, 80);
      expect(s.structures[1].cd, greaterThan(0));
      expect(s.structures[2].cd, greaterThan(0));
      s.units.clear();
      s.step(12);
      expect(s.structures[2].cd, lessThanOrEqualTo(0));
    });
  });
  group('Combate y continuidad', () {
    test('el umbral del altar activa la emergencia una vez', () {
      final s = game()
        ..x = 6
        ..y = 6
        ..altarHp = 102;
      s.units.add(Unit('runner', 0, 1, 200));
      s.step(.1);
      expect(s.altarHp, lessThan(100));
      expect(s.toJson()['emergencyUsed'], isTrue);
      expect(s.toJson()['protection'], greaterThan(7));
      expect(s.units.single.hp, lessThan(200));
    });
    test('bloqueo perfecto, básica, habilidades y consumibles', () {
      final s = game();
      final u = Unit('skeleton', 1, 2, 300);
      s.units.add(u);
      s.block();
      s.step(.1);
      expect(s.hp, s.maxHp);
      expect(s.extra['hits'], 0);
      expect(u.hp, lessThan(300));
      expect(s.attack(), isTrue);
      expect(s.extra['hits'], 1);
      expect(u.hp, lessThan(261));
      expect(s.ultimate, greaterThan(0));
      s.cast(0);
      s.cast(1);
      expect(s.energy, 54);
      s.cast(0);
      s.cast(1);
      expect(s.energy, 54);
      s.hp = 20;
      s.cast(2);
      expect(s.hp, greaterThan(50));
      final stock = s.resources['herb']!;
      s.potion();
      expect(s.resources['herb'], stock - 2);
      s.ultimate = 100;
      s.cast(3);
      expect(s.ultimate, 0);
    });
    test('los compañeros luchan y su muerte es permanente', () {
      final s = game();
      s.recruit('wolf');
      final pet = s.pets.single
        ..order = 'Permanecer'
        ..x = 4
        ..y = 4;
      s.units.add(Unit('skeleton', 4, 4, 30));
      s.step(.1);
      expect(s.units.last.hp, lessThan(30));
      pet.hp = 1;
      s.units.last.cd = 0;
      s.step(.2);
      expect(s.pets, isEmpty);
      expect(reload(s).pets, isEmpty);
    });
    test('la muerte conserva el mundo en marcha y el altar puede caer', () {
      final s = game()..hp = 1;
      s.units.add(Unit('skeleton', 1, 2, 400));
      s.step(.1);
      expect(s.deaths, 1);
      expect(s.respawn, greaterThan(5));
      final r = reload(s);
      r.step(6);
      expect(r.hp, closeTo(60, .5));
      expect(r.invulnerable, greaterThan(3));
      expect(r.altarHp, lessThan(r.altarMax));
      r.altarHp = 0;
      r.step(.1);
      expect(r.over, isTrue);
      final finalState = r.toJson();
      r.step(100);
      r.move(1, 1);
      r.skipDay();
      expect(r.toJson(), finalState);
    });
    test(
      'sacrificar una habilidad evita morir, la alternativa permite renacer',
      () {
        final s = game();
        s.gainXp(s.xpNext);
        expect(s.choices.toSet(), hasLength(3));
        s.choose(0);
        s.hp = 1;
        s.units.add(Unit('skeleton', 1, 2, 400));
        s.step(.1);
        expect(s.choices, hasLength(2));
        final b = reload(s);
        b.choose(1);
        expect(b.deaths, 1);
        s.choose(0);
        expect(s.deaths, 0);
        expect(s.hp, greaterThan(0));
        expect(s.extra['learned'], isEmpty);
      },
    );
    test('subidas pendientes, pausa de elección y afinidad irreversible', () {
      final s = game()..gainXp(110 + 140);
      expect(s.level, 3);
      s.step(20);
      expect(s.elapsed, 0);
      s.choose(1);
      expect(s.choices, hasLength(3));
      s.choose(2);
      expect(s.extra['learned'], hasLength(2));
      s.changeAffinity(-120);
      s.changeAffinity(25);
      expect(s.affinity, -100);
    });
    test('prioridad de jefes, presentación y advertencia de impacto', () {
      for (final e in {
        5: 'minotaur',
        10: 'hydra',
        25: 'medusa',
        50: 'hades',
        100: 'titan',
      }.entries) {
        final s = game()
          ..day = e.key
          ..summonBoss();
        expect(s.showingBoss, isTrue);
        expect(s.units.single.type, e.value);
        s.skipAnnouncement();
        s.step(3.4);
        expect(s.shots.any((shot) => shot.type == 'warn'), isTrue);
      }
    });
    test(
      'un asedio continúa igual tras guardado y termina con la última baja',
      () {
        final s = game();
        s.resources.updateAll((_, _) => 100);
        expect(s.build('archer', 2, 0), isTrue);
        expect(s.build('archer', -2, 0), isTrue);
        expect(s.build('archer', 0, 2), isTrue);
        s.skipDay();
        s.step(10);
        final b = reload(s);
        for (int i = 0; i < 100 && s.night; i++) {
          s.step(1);
          b.step(1);
          if (s.choices.isNotEmpty && s.night) {
            s.choose(0);
            b.choose(0);
          }
        }
        expect(s.night, isFalse);
        expect(s.day, 2);
        expect(s.choices, hasLength(3));
        expect(s.kills, greaterThan(10));
        expect(b.toJson(), s.toJson());
        expect(s.extra['bestiary'], isNotEmpty);
      },
    );
  });
}
