import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/game/simulation.dart';
import 'package:last_altar/game/world.dart';

Simulation _start() => Simulation(seed: 417, difficulty: 'Héroe');
Simulation _resume(Simulation s) =>
    Simulation.fromJson(jsonDecode(jsonEncode(s.toJson())));

void main() {
  test('El claro conserva tres restos, sin tapar vetas ni leyendas', () {
    final s = _start();
    final ruins = <(int, int)>[];
    for (int i = -11; i <= 12; i++) {
      for (int j = -11; j <= 12; j++) {
        if (!s.revealed(i, j)) continue;
        final tag = s.feature(i, j);
        expect(tag, isNot(anyOf('dungeon', 'rift')));
        if (salvageStone.containsKey(tag)) ruins.add((i, j));
      }
    }
    expect(ruins, unorderedEquals([(-5, 0), (4, 4), (2, -6)]));
    expect(s.feature(3, -3), 'stone');
    final site = s.legendSite('persephone')!;
    expect(s.feature(site.$1, site.$2), 'legend');
    expect(s.feature(-4, -5), 'village');
    expect(s.feature(5, 3), 'shrine');
  });

  test(
    'Cancelar al caminar no entrega material y pasar junto a ruinas no las consume',
    () {
      final s = _start();
      final stock = s.stock('stone');
      s.target(-5, 0);
      for (var i = 0; i < 100 && !s.gathering; i++) {
        s.step(.05);
      }
      expect(s.gathering, isTrue);
      expect(s.message, contains('Despejando'));
      s.move(1, 0);
      s.step(.45);
      s.move(-1, 0);
      s.step(.45);
      s.move(0, 0);
      s.step(3);
      expect(s.stock('stone'), stock);
      expect(s.feature(-5, 0), 'ruin');
      expect(s.gathering, isFalse);
    },
  );

  test(
    'Un desescombro se reanuda, se cobra una vez y deja terreno para construir',
    () {
      final s = _start();
      final stock = s.stock('stone'), xp = s.xp;
      s.target(-5, 0);
      for (var i = 0; i < 100 && !s.gathering; i++) {
        s.step(.05);
      }
      expect(s.gathering, isTrue);
      final r = _resume(s)..step(1.5);
      expect(r.stock('stone'), stock + 2);
      expect(r.feature(-5, 0), isEmpty);
      expect(r.prepStone, isFalse);
      expect(r.xp, xp);
      r.target(-5, 0);
      r.step(2);
      expect(r.stock('stone'), stock + 2);
      r.target(-4, 0);
      r.step(1);
      expect(r.build('wall', -5, 0), isTrue);
      r.dismantle(r.structures.last);
      final later = _resume(r)..day = 850;
      expect(later.feature(-5, 0), isEmpty);
      expect(later.feature(4, 4), 'ruin');
      expect(later.feature(2, -6), 'stela');
    },
  );

  test('Reubicar una construcción no permite recoger ruinas a distancia', () {
    final s = _start();
    expect(s.build('wall', -5, 0), isTrue);
    final stock = s.stock('stone');
    final wall = s.structures.last;
    expect(s.feature(-5, 0), isEmpty);
    expect(s.relocate(wall, 4, 4), isTrue);
    expect(s.stock('stone'), stock);
    expect(s.feature(-5, 0), 'ruin');
    expect(s.feature(4, 4), isEmpty);
    expect(s.build('wall', 5, 3), isFalse);
  });

  test('El objetivo de la cripta primero propone solo terreno revelado', () {
    final s = _start();
    final ruins = vows.singleWhere((v) => v.id == 'ruins');
    s.pinVow(ruins);
    final first = s.planVowTrail()!;
    final entrances = World(s.seed).firstEntrances;
    expect(first.frontier, isTrue);
    expect(first.steps.every((p) => s.revealed(p.$1, p.$2)), isTrue);
    expect(entrances.any((p) => s.revealed(p.$1, p.$2)), isFalse);
    expect(s.followVowTrail(first), isTrue);
    s.step(10);
    expect(s.inDungeon, isFalse);
    final second = s.planVowTrail()!;
    expect(second.frontier, isFalse);
    expect(entrances, contains(second.end));
    expect(s.followVowTrail(second), isTrue);
    s.step(4);
    expect(s.inDungeon, isTrue);
    expect(s.feature(-5, 0), isNot('ruin'));
  });

  test('Las partidas antiguas conservan los accesos de exploración', () {
    for (final rev in [1, 2, 3, 4]) {
      final s = Simulation.fromJson(_start().toJson()..['worldRevision'] = rev);
      expect(s.feature(6, -5), 'dungeon');
      expect(s.feature(-8, 5), 'rift');
      s.target(-5, 0);
      s.step(5);
      expect(_resume(s).feature(-5, 0), isEmpty);
      expect(s.toJson()['worldRevision'], rev);
    }
  });
}
