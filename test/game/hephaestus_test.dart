import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/domain/workshop.dart';
import 'package:last_altar/game/navigation.dart';
import 'package:last_altar/game/simulation.dart';
import 'package:last_altar/game/world.dart';

const _vow = hephaestusVow;
Simulation _start(int seed) => Simulation(seed: seed, difficulty: 'Héroe');
Simulation _resume(Simulation s) =>
    Simulation.fromJson(jsonDecode(jsonEncode(s.toJson())));

void _arrive(Simulation s, Cell destination) {
  for (var i = 0; i < 100 && s.moving; i++) {
    s.step(.5);
  }
  expect(s.moving, isFalse);
  expect(s.inDungeon, isFalse);
  expect(s.choices, isEmpty);
  expect((s.x, s.y), destination, reason: 'Semilla ${s.seed}');
}

void _walk(Simulation s, Cell destination) {
  s.target(destination.$1.toDouble(), destination.$2.toDouble());
  _arrive(s, destination);
}

// Walk exactly the preview offered by the map, including intermediate
// frontiers. Neither opening nor confirming a route may reveal new cells.
VowTrail _follow(Simulation s) {
  final known = s.toJson()['known'];
  final plan = s.planVowTrail();
  final context = 'Semilla ${s.seed} · ${s.vowTarget(_vow)} · ${s.x},${s.y}';
  expect(plan, isNotNull, reason: context);
  expect(s.moving, isFalse);
  expect(plan!.steps.every((p) => s.revealed(p.$1, p.$2)), isTrue);
  final (x, y) = plan.end;
  if (plan.frontier) {
    expect(s.feature(x, y), isEmpty, reason: context);
    expect(
      [
        (x + 1, y),
        (x - 1, y),
        (x, y + 1),
        (x, y - 1),
      ].any((p) => !s.revealed(p.$1, p.$2)),
      isTrue,
      reason: context,
    );
  } else {
    final target = s.vowTarget(_vow);
    if (target == 'forge') {
      expect(plan.end, s.legendSite(_vow.id));
    } else if (target == 'ashIron') {
      expect(s.terrain(x, y), 'ash');
      expect(s.feature(x, y), 'iron');
    } else {
      expect(s.feature(x, y), target);
    }
  }
  expect(s.followVowTrail(plan), isTrue, reason: context);
  expect(s.toJson()['known'], known, reason: context);
  _arrive(s, plan.end);
  return plan;
}

void main() {
  test('La pista llega por tramos a la Fragua sin revelar la niebla', () {
    var frontiers = 0;
    for (final seed in [1, 4, 9, 14, 44, 87, 139, 405, 817, 240425]) {
      final s = _start(seed);
      expect(s.objectives, contains(_vow));
      expect(s.pinVow(_vow), isTrue);
      expect(s.vowTarget(_vow), 'ashIron');
      expect(s.legendKnown(_vow.id), isFalse);
      for (var i = 0; i < 12 && !s.atLegend(_vow.id); i++) {
        if (_follow(s).frontier) frontiers++;
      }
      expect(s.atLegend(_vow.id), isTrue, reason: 'Semilla $seed');
      expect(s.ashIron, 4);
      expect(s.earned(_vow), isFalse);
      expect(s.claimVow(_vow), isFalse);
      expect(s.invokeLegend(_vow.id), isTrue);
      expect(s.pinnedVow, isNull);
      expect(s.vowTarget(_vow), isNull);
    }
    expect(frontiers, greaterThan(0));
  });

  test('Ni la mina, ni el comercio, ni el hierro de otro bioma cuentan', () {
    final s = _start(405)..pinVow(_vow);
    _walk(s, (1, -5));
    expect(s.terrain(1, -5), isNot('ash'));
    expect(s.stock('iron'), greaterThan(2));
    final workshop = Workshop(s);
    final index = workshop.offers.indexWhere((o) => o.$1 == 'iron');
    expect(index, isNonNegative);
    s.gain('gold', 20);
    final beforeTrade = s.stock('iron');
    workshop.buy(index);
    expect(s.stock('iron'), greaterThan(beforeTrade));
    s.gain('stone', 2);
    expect(s.build('mine', 2, 1), isTrue);
    final beforeProduction = s.stock('iron');
    s.step(31);
    expect(s.stock('iron'), greaterThan(beforeProduction));
    _walk(s, s.legendSite(_vow.id)!);
    expect(s.stock('iron'), greaterThanOrEqualTo(4));
    expect(s.vowTarget(_vow), 'ashIron');
    expect(s.ashIron, 0);
    final stock = {...s.resources};
    expect(s.invokeLegend(_vow.id), isFalse);
    expect(s.resources, stock);
  });

  test('Interrumpir la extracción no consume la veta ni acredita hierro', () {
    final s = _start(405);
    final (x, y) = World(s.seed).ashVeins.first;
    final stock = s.stock('iron');
    s.target(x.toDouble(), y.toDouble());
    for (var i = 0; i < 100 && !s.gathering; i++) {
      s.step(.25);
    }
    expect(s.gathering, isTrue);
    s.move(1, 0);
    s.step(.25);
    s.move(0, 0);
    s.step(2);
    expect(s.gathering, isFalse);
    expect(s.ashIron, 0);
    expect(s.stock('iron'), stock);
    expect(s.feature(x, y), 'iron');
  });

  test('Guardar 2/4 sin fijar, gastar y reponer el hierro y el cristal', () {
    final start = _start(405);
    final veins = World(start.seed).ashVeins;
    final initial = start.stock('iron');
    _walk(start, veins.first);
    expect(start.stock('iron'), initial + 2);
    final s = _resume(start);
    expect(s.pinnedVow, isNull);
    expect(s.ashIron, 2);
    expect(s.vowCounter(_vow), '2/4');
    expect(s.feature(veins.first.$1, veins.first.$2), isEmpty);
    _walk(s, veins.last);
    expect(s.stock('iron'), initial + 4);
    expect(s.ashIron, 4);
    expect(s.vowTarget(_vow), 'forge');
    expect(s.invokeLegend(_vow.id), isFalse);
    expect(s.build('bomb', 2, 1), isTrue);
    expect(s.build('gate', 3, 1), isTrue);
    expect(s.build('frost', 4, 1), isTrue);
    expect(s.ashIron, 4);
    expect(s.stock('crystal'), 0);
    expect(s.pinVow(_vow), isTrue);
    expect(s.vowTarget(_vow), 'iron');
    expect(s.vowCounter(_vow), '3/4');
    _follow(s);
    expect(s.vowTarget(_vow), 'crystal');
    expect(s.vowCounter(_vow), '0/1');
    _walk(s, s.legendSite(_vow.id)!);
    final before = {...s.resources};
    expect(s.invokeLegend(_vow.id), isFalse);
    expect(s.resources, before);
    _follow(s);
    expect(s.vowTarget(_vow), 'forge');
    expect(s.ashIron, 4);
    expect(s.earned(_vow), isFalse);
  });

  test('La ofrenda habilita Yunque una sola vez sin inscribir la espada', () {
    final s = _start(139);
    Workshop(s).equipStarterSword();
    for (final p in World(s.seed).ashVeins) {
      _walk(s, p);
    }
    _walk(s, s.legendSite(_vow.id)!);
    final formula = legends[_vow.id]!.formula;
    expect(formula.name, 'Yunque');
    s.gain('iron', 4);
    s.gain('crystal', 1);
    s.gain('gold', 10);
    s.gainIngredient('ember', 1);
    expect(s.canMake(formula), isFalse);
    expect(s.pinnedVow, isNull);
    final before = {...s.resources}, embers = s.stock('ember');
    expect(s.invokeLegend(_vow.id), isTrue);
    expect(s.resources, {
      ...before,
      'iron': before['iron']! - 4,
      'crystal': before['crystal']! - 1,
    });
    expect(s.earned(_vow), isTrue);
    expect(s.fulfilled(_vow), isTrue);
    final r = _resume(s);
    expect(r.legendSolved(_vow.id), isTrue);
    expect(r.fulfilled(_vow), isTrue);
    expect(r.pinVow(_vow), isFalse);
    expect(r.claimVow(_vow), isFalse);
    expect(r.invokeLegend(_vow.id), isFalse);
    expect(r.resources, s.resources);
    expect(r.stock('ember'), embers + 1);
    expect(r.sigil, isEmpty);
    expect(r.canMake(formula), isTrue);
    expect(r.inscribe(formula), isTrue);
    expect(r.sigil, 'Yunque');
    for (final entry in formula.price.entries) {
      expect(r.stock(entry.key), s.stock(entry.key) - entry.value);
    }
  });

  test('Los mapas antiguos mantienen la ofrenda original y su sello', () {
    for (final revision in [1, 2]) {
      final data = _start(139).toJson()..['worldRevision'] = revision;
      final s = Simulation.fromJson(data);
      expect(s.objectives, isNot(contains(_vow)));
      expect(s.pinVow(_vow), isFalse);
      s.gain('iron', 2);
      _walk(s, s.legendSite(_vow.id)!);
      expect(s.ashIron, 0);
      expect(s.invokeLegend(_vow.id), isTrue);
      final r = _resume(s);
      expect(r.toJson()['worldRevision'], revision);
      expect(r.stock('iron'), 0);
      expect(r.stock('crystal'), 0);
      expect(r.legendSolved(_vow.id), isTrue);
      expect(r.fulfilled(_vow), isTrue);
      expect(r.invokeLegend(_vow.id), isFalse);
    }
  });
}
