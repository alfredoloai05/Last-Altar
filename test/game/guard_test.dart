import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/game/simulation.dart';

const _d = Settler.doros;
const _gate = (0, -4);
Simulation _reload(Simulation s) =>
    Simulation.fromJson(jsonDecode(jsonEncode(s.toJson())));

Simulation _village({GuardRole role = GuardRole.archer, bool clinic = false}) {
  final s = Simulation(seed: 417, difficulty: 'Héroe')..day = 7;
  s.resources.updateAll((key, value) => 200);
  s.extra['folk'] = <String, dynamic>{
    for (final who in [_d, Settler.irene, Settler.thais])
      who.name: <String, dynamic>{},
  };
  final post = Structure('barracks', 2, 0, 140);
  s.structures.addAll([
    Structure('house', -3, -2, 140),
    post,
    Structure('gate', _gate.$1, _gate.$2, 140),
  ]);
  expect(s.welcome(_d), isTrue);
  expect(s.welcome(Settler.irene), isTrue);
  expect(s.setWork(_d, post), isTrue);
  expect(s.organizeGuard(_d, role: role, squad: 1), isTrue);
  if (clinic) {
    s.structures.add(Structure('clinic', -3, -1, 140));
    expect(s.setWork(Settler.irene, s.structures.last), isTrue);
  }
  return s
    ..x = 8
    ..y = 8;
}

void _strike(Simulation s, {int rank = 280, String kind = 'archer'}) {
  final p = s.guardPosition(_d);
  final post = s.workplace(_d)!;
  s.units.add(
    Unit(
      kind,
      p?.x ?? post.x.toDouble(),
      p?.y ?? post.y.toDouble(),
      500,
      rank: rank,
    ),
  );
  s.step(.05);
}

void _dawn(Simulation s) {
  s.units.clear();
  s.step(.05);
  expect(s.night, isFalse);
  s.choose(0);
}

Simulation _patrol() {
  final s = _village(role: GuardRole.infantry);
  expect(s.commandSquad(1, GuardOrder.patrol, gate: _gate), isTrue);
  return s
    ..night = true
    ..units.add(Unit('skeleton', 12, 10, 500)..cd = 100);
}

void main() {
  test('Una partida sin órdenes mantiene al arquero de su cuartel', () {
    final json = _village().toJson()
      ..remove('guardDuties')
      ..remove('guardOrders');
    final s = Simulation.fromJson(jsonDecode(jsonEncode(json)));
    expect(s.guardRole(_d), GuardRole.archer);
    expect(s.guardSquad(_d), 1);
    expect(s.squadOrder(1), GuardOrder.hold);
    expect(s.guardReady(_d), isTrue);
    s.night = true;
    s.units.add(Unit('harpy', 4, 0, 100)..cd = 8);
    s.step(.05);
    expect(s.units.single.hp, lessThan(100));
    expect(s.guardStrike(_d), isNotNull);
    expect(s.guardPosition(_d), isNull);
  });
  test(
    'Los civiles, las escuadras vacías y los accesos inválidos no aceptan órdenes',
    () {
      final s = _village();
      expect(
        s.organizeGuard(Settler.irene, role: GuardRole.archer, squad: 2),
        isFalse,
      );
      expect(s.organizeGuard(_d, role: GuardRole.infantry, squad: 4), isFalse);
      expect(s.commandSquad(1, GuardOrder.patrol, gate: (2, 0)), isFalse);
      expect(s.commandSquad(1, GuardOrder.patrol), isFalse);
      expect(s.commandSquad(3, GuardOrder.rally), isFalse);
      s.structures.add(Structure('barracks', -2, 1, 140));
      expect(s.setWork(Settler.irene, s.structures.last), isTrue);
      expect(
        s.organizeGuard(Settler.irene, role: GuardRole.guardian, squad: 2),
        isTrue,
      );
      expect(s.commandSquad(1, GuardOrder.patrol, gate: _gate), isTrue);
      expect(s.squadMembers(1), [_d]);
      s.night = true;
      expect(s.organizeGuard(_d, role: GuardRole.infantry, squad: 2), isFalse);
      expect(s.commandSquad(2, GuardOrder.rally), isTrue);
      final r = _reload(s);
      expect(r.squadMembers(2), [Settler.irene]);
      expect(r.squadOrder(2), GuardOrder.rally);
      expect(r.squadGate(1), _gate);
      expect(r.guardRole(Settler.irene), GuardRole.guardian);
    },
  );
  test(
    'La patrulla rodea muros, no revela terreno y se reanuda a mitad de camino',
    () {
      final s = _patrol();
      s.structures.add(Structure('wall', 2, -1, 180));
      s.step(.15);
      final first = s.guardPosition(_d)!;
      expect(first.moving, isTrue);
      expect((first.x - 2).abs() + first.y.abs(), lessThan(1));
      final r = _reload(s);
      expect(r.guardPosition(_d), first);
      final known = s.toJson()['known'];
      var reached = false;
      for (var i = 0; i < 70; i++) {
        s.step(.05);
        r.step(.05);
        final p = s.guardPosition(_d)!;
        expect(r.guardPosition(_d), p);
        final tile = (p.x.round(), p.y.round());
        expect(tile, isNot((2, -1)));
        expect(s.revealed(tile.$1, tile.$2), isTrue);
        reached |= tile == _gate;
      }
      expect(reached, isTrue);
      expect(s.toJson()['known'], known);
      expect(s.commandSquad(1, GuardOrder.rally), isTrue);
      s.step(3);
      final p = s.guardPosition(_d)!;
      expect(p.x.abs(), lessThanOrEqualTo(1));
      expect(p.y.abs(), lessThanOrEqualTo(1));
      expect(s.units, hasLength(1));
    },
  );
  test('Una puerta destruida o desmontada da paso al regreso al cuartel', () {
    for (final destroyed in [false, true]) {
      final s = _patrol()..step(.7);
      final gate = s.structures.singleWhere((b) => b.type == 'gate');
      if (destroyed) {
        gate.hp = 0;
      } else {
        s.dismantle(gate);
      }
      s.step(.05);
      expect(s.squadGate(1), isNull);
      expect(s.squadOrder(1), GuardOrder.hold);
      s.step(2);
      expect(s.guardPosition(_d), isNull);
      expect(s.guardReady(_d), isTrue);
    }
  });
  test('Una patrulla cercada espera y sale al abrir el paso', () {
    final s = _patrol();
    for (var x = 1; x <= 3; x++) {
      for (var y = -1; y <= 1; y++) {
        if ((x, y) != (2, 0)) s.structures.add(Structure('wall', x, y, 150));
      }
    }
    s.step(.3);
    expect(s.guardStatus(_d), contains('Sin paso'));
    s.dismantle(s.structures.singleWhere((b) => b.x == 2 && b.y == -1));
    s.step(1.15);
    expect(s.guardPosition(_d)!.y, lessThan(0));
  });
  test(
    'En una mazmorra se suspenden el movimiento, el ataque y las órdenes',
    () {
      final s = _patrol()..step(.32);
      final before = s.toJson()['guardDuties'];
      final cd = s.workplace(_d)!.cd;
      s.inDungeon = true;
      expect(s.commandSquad(1, GuardOrder.rally), isFalse);
      expect(s.guardPosition(_d), isNull);
      s.step(.3);
      expect(s.toJson()['guardDuties'], before);
      expect(s.workplace(_d)!.cd, cd);
      s.inDungeon = false;
      s.step(.2);
      expect(s.toJson()['guardDuties'], isNot(before));
    },
  );
  test(
    'Un guardián recibe un 40 % menos y solo el arquero ataca voladores',
    () {
      double loss(GuardRole role) {
        final s = _village(role: role)..night = true;
        _strike(s, rank: 1);
        return s.guardMaxHealth(_d) - s.guardHealth(_d);
      }

      final hit = loss(GuardRole.infantry);
      expect(hit, greaterThan(0));
      expect(loss(GuardRole.guardian), closeTo(hit * .6, 1e-8));
      for (final role in GuardRole.values) {
        final s = _village(role: role)..night = true;
        s.units.add(Unit('harpy', 2, .2, 500)..cd = 10);
        s.step(.05);
        expect(s.units.single.hp < 500, role == GuardRole.archer);
      }
    },
  );
  test('Un explosivo hiere a la guardia que cubre la entrada', () {
    final s = _patrol()..step(2.3);
    final hp = s.guardHealth(_d);
    _strike(s, rank: 1, kind: 'bomber');
    expect(s.guardHealth(_d), lessThan(hp));
  });
  test(
    'La primera caída retira al soldado incluso con más impactos y órdenes',
    () {
      final s = _village()..night = true;
      _strike(s);
      expect(s.noticeResident, _d);
      final r = _reload(s);
      expect(r.noticeResident, _d);
      r.dismissNotice();
      expect(r.noticeResident, isNull);
      expect(r.guardHealth(_d), 0);
      expect(r.guardReady(_d), isFalse);
      expect(r.guardWounded(_d), isTrue);
      expect(r.commandSquad(1, GuardOrder.rally), isTrue);
      _strike(r);
      expect(r.guardRisk(_d), isFalse);
      expect(r.guardPosition(_d), isNull);
      expect(r.mobilized(_d), isTrue);
      expect(r.fallenGuards, isEmpty);
      expect(r.residents, hasLength(2));
    },
  );
  test(
    'Solo una nueva caída tras autorizar el riesgo libera la plaza y la cama',
    () {
      final s = _village()..night = true;
      expect(s.returnWounded(_d), isFalse);
      _strike(s);
      expect(s.returnWounded(_d), isTrue);
      expect(s.guardHealth(_d), s.guardMaxHealth(_d) / 2);
      expect(s.returnWounded(_d), isFalse);
      final r = _reload(s);
      expect(r.guardRisk(_d), isTrue);
      final post = r.workplace(_d)!;
      _strike(r);
      expect(r.guardHealth(_d), 0);
      expect(r.workerAt(post), isNull);
      expect(r.residents, [Settler.irene]);
      expect(r.refugees, isNot(contains(_d)));
      expect(r.fallenGuards.single, contains('Doros'));
      expect(r.over, isFalse);
      _dawn(r);
      expect(r.lastWatchDay, 7);
      expect(r.lastWatch.join(), contains('Baja definitiva'));
      expect(r.lastWatch.last, endsWith('1'));
      final after = _reload(r);
      expect(after.lastWatch, r.lastWatch);
      expect(after.welcome(_d), isFalse);
      expect(after.welcome(Settler.thais), isTrue);
      expect(after.extra['folk']['irene']['bed'], 1);
      expect(after.extra['folk']['thais']['bed'], 2);
      expect(after.chronicle.fallenGuards, r.fallenGuards);
      expect(after.chronicle.restart().fallenGuards, isEmpty);
    },
  );
  test(
    'Retirar, guardar y volver a enviar no regala salud ni consume hierbas',
    () {
      final s = _village()..night = true;
      _strike(s);
      final herbs = s.resources['herb'];
      expect(s.returnWounded(_d), isTrue);
      _strike(s, rank: 1);
      final hp = s.guardHealth(_d);
      expect(hp, lessThan(s.guardMaxHealth(_d) / 2));
      expect(s.withdrawWounded(_d), isTrue);
      final r = _reload(s);
      expect(r.guardRisk(_d), isFalse);
      expect(r.returnWounded(_d), isTrue);
      expect(r.guardHealth(_d), closeTo(hp, 1e-8));
      expect(r.resources['herb'], herbs);
    },
  );
  test(
    'Curar cuesta dos hierbas una sola vez y elimina el riesgo de muerte',
    () {
      final s = _village()..night = true;
      _strike(s);
      expect(s.returnWounded(_d), isTrue);
      s.resources['herb'] = 1;
      expect(s.treatGuard(_d), isFalse);
      expect(s.resources['herb'], 1);
      expect(s.guardRisk(_d), isTrue);
      s.resources['herb'] = 3;
      expect(s.treatGuard(_d), isTrue);
      expect(s.treatGuard(_d), isFalse);
      expect(s.resources['herb'], 1);
      expect(s.guardWounded(_d), isFalse);
      expect(s.guardHealth(_d), s.guardMaxHealth(_d));
      _strike(s);
      expect(s.guardWounded(_d), isTrue);
      expect(s.rescued(_d), isTrue);
    },
  );
  test('El riesgo se cancela al alba y el reposo tarda dos amaneceres', () {
    final s = _village()..night = true;
    _strike(s);
    expect(s.returnWounded(_d), isTrue);
    _dawn(s);
    expect(s.guardRisk(_d), isFalse);
    expect(s.guardWounded(_d), isTrue);
    expect(s.lastWatch.join(), contains('En reposo'));
    expect(s.returnWounded(_d), isFalse);
    expect(s.organizeGuard(_d, role: GuardRole.guardian, squad: 2), isFalse);
    final r = _reload(s)..night = true;
    expect(r.guardReady(_d), isFalse);
    _dawn(r);
    expect(r.guardWounded(_d), isFalse);
    expect(r.guardHealth(_d), r.guardMaxHealth(_d));
    expect(r.lastWatch.join(), contains('Recuperado'));
  });
  test('La enfermería necesita personal para curar en un amanecer', () {
    for (final open in [false, true]) {
      final s = _village(clinic: true);
      if (!open) expect(s.setWork(Settler.irene, null), isTrue);
      s.night = true;
      _strike(s);
      _dawn(s);
      expect(s.guardWounded(_d), !open);
      expect(s.lastWatch.join(), contains('1 ataque'));
    }
  });
  test('Sin casa ni cuartel no puede forzarse el regreso de un herido', () {
    final s = _village()..night = true;
    _strike(s);
    final house = s.structures.singleWhere((b) => b.type == 'house');
    house.hp = 0;
    expect(s.returnWounded(_d), isFalse);
    house.hp = 100;
    expect(s.returnWounded(_d), isTrue);
    s.dismantle(s.workplace(_d)!);
    expect(s.guardWounded(_d), isTrue);
    expect(s.guardRisk(_d), isFalse);
    expect(s.returnWounded(_d), isFalse);
    expect(s.treatGuard(_d), isTrue);
    expect(s.rescued(_d), isTrue);
  });
}
