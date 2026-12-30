import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/domain/workshop.dart';
import 'package:last_altar/game/simulation.dart';
import 'package:last_altar/ui/companion_care.dart';
import 'package:last_altar/ui/field_lessons.dart';

Simulation _start() => Simulation(seed: 405, difficulty: 'Héroe');
Simulation _resume(Simulation s) =>
    Simulation.fromJson(jsonDecode(jsonEncode(s.toJson())));
List<String> _ids(Simulation s) => s.fieldLessons.map((f) => f.id).toList();

Simulation _village() {
  final s = _start();
  s.resources.updateAll((k, v) => 100);
  expect(s.visit('village'), isTrue);
  s.step(6);
  expect(s.build('house', 2, 0), isTrue);
  expect(s.welcome(s.refugees.single), isTrue);
  expect(s.build('mine', -2, 0), isTrue);
  s.dismissNotice();
  return s;
}

void main() {
  test(
    'Las sugerencias son de solo lectura y ceden ante mensajes y amenazas',
    () {
      final s = _start()..setOutingHidden(true);
      s.gain('iron', 4);
      final before = jsonEncode(s.toJson());
      expect(_ids(s), ['forge']);
      expect(s.fieldLessons.single.route, 'forge');
      expect(jsonEncode(s.toJson()), before);
      s.notifyAction('Aviso', NoticeAction.companions);
      expect(_ids(s), isEmpty);
      s.dismissNotice();
      s.units.add(Unit('skeleton', 2, 2, 12));
      expect(_ids(s), isEmpty);
      s.units.clear();
      s.choices.add('Recompensa');
      expect(_ids(s), isEmpty);
      s.choices.clear();
      s.respawn = 1;
      expect(_ids(s), isEmpty);
      s.respawn = 0;
      s.night = true;
      expect(_ids(s), isEmpty);
      s.night = false;
      s.inDungeon = true;
      expect(_ids(s), isEmpty);
      s.inDungeon = false;
      expect(_ids(s), ['forge']);
    },
  );

  test('Solo fabricar cuenta, no la espada inicial, el botín o un fallo', () {
    final s = _start();
    final w = Workshop(s)
      ..equipStarterSword()
      ..create(2, 0);
    expect(w.craft(1), 'Te faltan materiales');
    expect(_ids(s), isEmpty);
    s.resources.addAll(w.recipe(1));
    expect(_ids(s), ['forge']);
    while (!w.bagFull) {
      w.create(2, 0);
    }
    expect(_ids(s), isEmpty);
    expect(w.craft(1), contains('mochila'));
    w.bag.removeLast();
    expect(_ids(s), ['forge']);
    s.gain('iron', 10);
    s.gain('wood', 20);
    expect(w.craft(3), contains('Lanza'));
    w.bag.clear();
    expect(_ids(_resume(s)), isEmpty);
  });

  test(
    'El santuario, la ofrenda y una orden válida son pasos independientes',
    () {
      final s = _start();
      expect(_ids(s), isEmpty);
      expect(s.visit('shrine'), isTrue);
      s.step(6);
      s.dismissNotice();
      expect(_ids(s), ['rescue']);
      expect(s.fieldLessons.single.route, 'pets');
      expect(s.rescue(), isTrue);
      final (key, count, _) = s.offering;
      s.resources[key] = count - 1;
      expect(_ids(s), isEmpty);
      s.gain(key, 1);
      expect(_ids(s), ['tame']);
      expect(s.tame(), isTrue);
      s.dismissNotice();
      final pet = s.pets.single;
      expect(s.assign(pet, 'Inválida'), isFalse);
      expect(_ids(s), ['orders']);
      expect(s.assign(pet, 'Guarnición'), isTrue);
      expect(_ids(_resume(s)), isEmpty);
      expect(s.assign(pet, 'Seguir'), isTrue);
      s.pets.single.hp = 0;
      s.extra['taming'] = 1;
      expect(_ids(s), isEmpty);
    },
  );

  test(
    'Una orden anterior y un desafío pendiente se reconocen sin intervenir',
    () {
      final s = _start();
      s.extra['taming'] = 1;
      s.resources['herb'] = 0;
      expect(s.fieldLessons.single.detail, contains('Desafía'));
      expect(s.challenge(), isTrue);
      s.dismissNotice();
      s.units.single.x = 30;
      expect(_ids(s), isEmpty);
      final loaded = _start()
        ..recruit('wolf')
        ..dismissNotice();
      loaded.pets.single.order = 'Atacar';
      expect(_ids(loaded), isEmpty);
      loaded.pets.single.order = 'Seguir';
      expect(_ids(loaded), ['orders']);
      expect(loaded.assign(loaded.pets.single, 'Atacar'), isTrue);
      expect(loaded.assign(loaded.pets.single, 'Seguir'), isTrue);
      expect(_ids(_resume(loaded)), isEmpty);
    },
  );

  test(
    'Solo se proponen empleos libres para habitantes con casa y alimento',
    () {
      final s = _village();
      final who = s.residents.single;
      final mine = s.structures.last;
      expect(_ids(s), ['job', 'forge']);
      expect(s.fieldLessons.first.resident, who);
      expect(s.fieldLessons.first.route, 'settlement');
      mine.wear = 1;
      expect(s.setWork(who, mine), isFalse);
      expect(_ids(s), ['forge']);
      mine.wear = 0;
      s.day = 6;
      expect(_ids(s), ['forge']);
      expect(s.serveMeal(who), isTrue);
      final house = s.structures[1]..hp = 0;
      expect(_ids(s), ['forge']);
      house.hp = house.maxHp;
      expect(_ids(s), ['job', 'forge']);
      expect(s.setWork(who, mine), isTrue);
      expect(s.setWork(who, null), isTrue);
      expect(_ids(_resume(s)), ['forge']);
    },
  );

  test('El cuartel tiene su propia lección y conserva los turnos previos', () {
    final s = _village()..day = 6;
    final who = s.residents.single;
    expect(s.serveMeal(who), isTrue);
    expect(s.build('barracks', 0, 2), isTrue);
    final post = s.structures.last;
    s.recruit('wolf');
    s.dismissNotice();
    expect(_ids(s), ['orders', 'barracks', 'job', 'forge']);
    expect(s.fieldLessons[1].resident, who);
    expect(s.setWork(who, post), isTrue);
    expect(
      s.extra.remove('lesson:barracks'),
      isTrue,
    ); // Simula un turno anterior a la guía.
    expect(_ids(s), ['orders', 'forge']);
    expect(s.setWork(who, null), isTrue);
    expect(_ids(_resume(s)), ['orders', 'job', 'forge']);
  });
}
