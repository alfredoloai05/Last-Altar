import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/game/simulation.dart';

Vow _goal(String id) => vows.singleWhere((v) => v.id == id);
Simulation _start() => Simulation(seed: 405, difficulty: 'Héroe');
Simulation _resume(Simulation s) =>
    Simulation.fromJson(jsonDecode(jsonEncode(s.toJson())));

void main() {
  test('Fijar cualquiera de los doce objetivos no altera la partida', () {
    final s = _start();
    final suggestion = s.suggestedVow;
    final before = jsonEncode(s.toJson());
    expect(vows, hasLength(12));
    for (final v in vows) {
      expect(s.pinVow(v), isTrue);
      expect(s.pinnedVow, same(v));
      expect(s.suggestedVow, same(suggestion));
      expect(s.vowZone(v), isNotEmpty);
      expect(s.vowProgress(v), 0);
      expect(s.claimVow(v), isFalse);
    }
    expect(s.pinVow(null), isTrue);
    expect(s.pinnedVow, isNull);
    expect(jsonEncode(s.toJson()), before);
  });

  test('Cambiar de objetivo y cobrar otro no reinicia los sellos', () {
    final all = _goal('olympus'), first = _goal('seal');
    final s = _start()..pinVow(all);
    for (final id in legends.keys.take(2)) {
      s.extra['seal:$id'] = true;
    }
    final r = _resume(s);
    expect(r.pinnedVow, same(all));
    expect(r.vowCounter(all), '2/7');
    expect(r.earned(all), isFalse);
    final crystals = r.stock('crystal');
    expect(r.claimVow(first), isTrue);
    expect(r.claimVow(first), isFalse);
    expect(r.stock('crystal'), crystals + 1);
    expect(r.pinVow(first), isFalse);
    expect(r.pinnedVow, same(all));
    r.pinVow(_goal('fire'));
    r.pinVow(all);
    expect(r.vowCounter(all), '2/7');
    for (final id in legends.keys.skip(2)) {
      r.extra['seal:$id'] = true;
    }
    expect(r.earned(all), isTrue);
    expect(r.claimVow(all), isTrue);
    expect(r.pinnedVow, isNull);
    expect(_resume(r).claimVow(all), isFalse);
  });

  test('El vínculo toma el máximo de una criatura, nunca la suma', () {
    final pact = _goal('pact');
    final s = _start()..pinVow(pact);
    for (final kind in ['wolf', 'eagle']) {
      expect(s.recruit(kind), isTrue);
      expect(s.feedPet(s.pets.last), isTrue);
    }
    final r = _resume(s);
    expect(r.vowCounter(pact), '1/2');
    expect(r.earned(pact), isFalse);
    expect(r.trainPet(r.pets.first), isTrue);
    expect(r.vowCounter(pact), '2/2');
    expect(r.claimVow(pact), isTrue);
    r.units.clear();
    expect(r.vowProgress(pact), 2);
  });

  test('La tercera sala requiere abrir el cofre antes de cobrar', () {
    final v = _goal('ruins');
    final data = (_start()..pinVow(v)).toJson()
      ..['inDungeon'] = true
      ..['room'] = 3
      ..['cleared'] = true;
    final s = Simulation.fromJson(data);
    expect(s.vowCounter(v), '2/3');
    expect(s.claimVow(v), isFalse);
    final plan = s.planVowTrail()!;
    expect(plan.end, (0, -3));
    expect(s.followVowTrail(plan), isTrue);
    s.step(3);
    expect(s.vowCounter(v), '3/3');
    expect(s.claimVow(v), isTrue);
  });

  test('Una referencia antigua, inválida o cobrada se ignora', () {
    final s = _start();
    expect(_resume(s).pinnedVow, isNull);
    for (final id in ['retirado', 42, 'salve']) {
      s.extra['vow:salve'] = true;
      s.extra['pinnedVow'] = id;
      expect(_resume(s).pinnedVow, isNull);
    }
    const unknown = Vow('retirado', '', '', '', '', 'gold');
    expect(s.pinVow(unknown), isFalse);
  });

  test('El mapa lleva a las flores y respeta el camino al reanudar', () {
    final s = _start()..pinVow(_goal('salve'));
    final plan = s.planVowTrail()!;
    expect(plan.frontier, isFalse);
    expect(s.feature(plan.end.$1, plan.end.$2), 'herb');
    expect(s.moving, isFalse);
    expect(s.followVowTrail(plan), isTrue);
    s.step(.1);
    final r = _resume(s)..step(4);
    expect(r.stock('dew'), greaterThan(0));
    expect(r.planVowTrail(), isNull);
    expect(r.earned(_goal('salve')), isFalse);
    expect(r.brew(nectarSlot), isTrue);
    expect(r.earned(_goal('salve')), isTrue);
  });

  test('La ruta se detiene ante la niebla sin revelar la meta', () {
    final data = (_start()..pinVow(_goal('pact'))).toJson()
      ..['known'] = [
        [1, 1],
        [2, 1],
        [5, 3],
      ];
    final s = Simulation.fromJson(data);
    final plan = s.planVowTrail()!;
    expect(plan.frontier, isTrue);
    expect(plan.steps, [(2, 1)]);
    expect(s.revealed(3, 1), isFalse);
    expect(s.followVowTrail(plan), isTrue);
    s.step(2);
    expect((s.x, s.y), (2.0, 1.0));
    expect(s.canRide, isFalse);
    expect(s.planVowTrail()!.frontier, isFalse);
  });

  test('El mapa propone solo sellos pendientes y caminos conocidos', () {
    for (final seed in [1, 4, 405, 817, 240425]) {
      final s = Simulation(seed: seed, difficulty: 'Héroe')
        ..pinVow(_goal('olympus'));
      final first = s.planVowTrail()!;
      expect(first.frontier, isFalse);
      expect(first.end, s.legendSite('persephone'));
      s.extra['seal:persephone'] = true;
      final next = s.planVowTrail()!;
      expect(next.end, isNot(first.end));
      expect(next.steps.every((p) => s.revealed(p.$1, p.$2)), isTrue);
      if (next.frontier) {
        final (x, y) = next.end;
        expect(s.feature(x, y), isEmpty);
        expect(
          [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)]
              .any((p) => !s.revealed(p.$1, p.$2)),
          isTrue,
        );
      }
      expect(s.followVowTrail(first), isFalse);
    }
  });

  test('La guía de regreso acaba junto al altar sin gastar cristales', () {
    final s = _start()..pinVow(_goal('outpost'));
    s.target(7, 4);
    s.step(5);
    final crystals = s.stock('crystal');
    final trail = s.planVowTrail()!;
    expect(trail.end, isNot((0, 0)));
    expect(s.followVowTrail(trail), isTrue);
    s.step(5);
    expect(s.x * s.x + s.y * s.y, lessThanOrEqualTo(4));
    expect(s.stock('crystal'), crystals);
    expect(s.earned(_goal('outpost')), isFalse);
    expect(s.planVowTrail(), isNull);
  });

  test('Se descartan rutas desactualizadas y el joystick cancela el viaje', () {
    final s = _start()..pinVow(_goal('pact'));
    final plan = s.planVowTrail()!;
    expect(plan.end, (5, 3));
    s.pinVow(_goal('shelter'));
    expect(s.followVowTrail(plan), isFalse);
    final village = s.planVowTrail()!;
    expect(s.followVowTrail(village), isTrue);
    s.move(-1, 0);
    expect(s.targetX, isNull);
    s.move(0, 0);
    s.pinVow(plan.vow);
    for (final (x, y) in [(4, 3), (5, 2), (6, 3), (5, 4)]) {
      expect(s.build('wall', x, y), isTrue);
    }
    expect(s.followVowTrail(plan), isFalse);
    expect(s.moving, isFalse);
  });
}
