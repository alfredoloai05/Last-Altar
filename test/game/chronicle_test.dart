import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/domain/story.dart';
import 'package:last_altar/game/simulation.dart';
import 'package:last_altar/game/world.dart';

Simulation _new([String mode = 'Héroe']) =>
    Simulation(seed: 405, difficulty: mode);
Simulation _reload(Simulation s) =>
    Simulation.fromJson(jsonDecode(jsonEncode(s.toJson())));
RunChronicle _archive(Simulation s) =>
    RunChronicle.fromJson(jsonDecode(jsonEncode(s.chronicle.toJson())));

void _enterDungeon(Simulation s) {
  s.target(13, -2);
  for (int i = 0; i < 100 && !s.inDungeon; i++) {
    s.step(.1);
  }
  expect(s.inDungeon, isTrue);
}

void main() {
  test('Una partida sin hitos conserva solo lo conocido', () {
    final s = _new();
    s.altarHp = 0;
    s.step(.01);
    final report = _archive(s);
    expect(report.hasAchievement, isFalse);
    expect(report.achievement, isNot(contains('nivel 1')));
    expect(report.lastAttack, isNull);
    expect(report.fallenCompanions, isEmpty);
    expect(report.milestones, isEmpty);
    expect(report.lastDecision, isNull);
    expect(report.heroName, isNull);
    expect(report.cityRank, isNull);
    expect(report.toJson(), isNot(contains('cityRank')));
    expect(report.workshops, 0);
    expect(report.bastions, 0);
  });

  test('El rango sobrevive al asedio y no se hereda al repetir la semilla', () {
    final s = _new()
      ..extra['folk'] = <String, dynamic>{
        Settler.doros.name: <String, dynamic>{},
        Settler.irene.name: <String, dynamic>{},
      };
    s.resources.updateAll((k, v) => 200);
    expect(s.build('house', 2, 0), isTrue);
    final house = s.structures.last;
    expect(s.welcome(Settler.doros), isTrue);
    expect(s.welcome(Settler.irene), isTrue);
    expect(s.build('mine', 3, 0), isTrue);
    expect(s.setWork(Settler.doros, s.structures.last), isTrue);
    expect(s.build('wall', -2, 0), isTrue);
    expect(s.advanceCity(CityRank.village, CityPolicy.workshops), isTrue);
    house.hp = 0;
    s.step(.05);
    expect(s.cityRepairs, isNotEmpty);
    for (int i = 0; i < 15; i++) {
      s.recordMilestone('Recuerdo $i.');
    }
    final restored = _reload(s)..altarHp = 0;
    restored.step(.05);
    expect(restored.over, isTrue);
    final run = _archive(restored);
    expect(run.cityRank, CityRank.village.label);
    expect(run.workshops, 1);
    expect(run.bastions, 0);
    expect(run.decisions, 0);
    final retry = run.restart();
    expect(retry.cityRank, CityRank.camp);
    expect(retry.workshops, 0);
    expect(retry.bastions, 0);
    expect(retry.chronicle.cityRank, isNull);
  });

  test(
    'Un jefe derrotado y el primer amanecer dejan dos recuerdos distintos',
    () {
      final s = _new()..night = true;
      s.units.add(Unit('hydra', 2, 1, 1, boss: true));
      s.cast(1);
      s.skipAnnouncement();
      s.step(.05);
      final run = _archive(_reload(s));
      expect(run.bosses, 1);
      expect(run.nights, 1);
      expect(run.hasAchievement, isTrue);
      expect(run.achievement, contains('Hidra'));
      expect(run.milestones.first, contains('Noche 1 · Derrotaste'));
      expect(run.milestones.last, contains('Día 2 · Sobreviviste'));
      expect(run.milestones, hasLength(2));
    },
  );

  test(
    'El derribo sigue al autor, al tiempo y al altar durante la resurrección',
    () {
      final s = _new()..hp = 1;
      s.units.add(Unit('skeleton', 1, 2, 400));
      s.step(.1);
      expect(s.heroFall, 'Hoplita');
      expect(s.heroFallText, contains('6 s'));
      expect(s.over, isFalse);
      expect(s.deaths, 1);
      final copy = _reload(s);
      expect(copy.heroFall, s.heroFall);
      expect(copy.heroFallText, s.heroFallText);
      copy.units.clear();
      copy.altarHp = 420;
      copy.step(1);
      expect(copy.heroFallText, contains('5 s'));
      expect(copy.heroFallText, contains('42 %'));
      copy.step(5);
      expect(copy.heroFallText, isNull);
      expect(copy.heroFall, isNull);
      expect(copy.hp, closeTo(60, .5));
      expect(copy.over, isFalse);
      expect(_archive(copy).milestones.single, contains('Hoplita'));
    },
  );

  test(
    'Una habilidad o Estigia pueden salvar la vida sin inventar una muerte',
    () {
      final s = _new()..hp = 1;
      s.gainXp(s.xpNext);
      s.choose(0);
      s.units.add(Unit('harpy', 1, 2, 500));
      s.step(.1);
      expect(s.heroFall, 'Arpía');
      expect(s.heroFallText, isNot(contains('Vuelves')));
      final r = _reload(s);
      r.choose(1);
      expect(r.heroFall, 'Arpía');
      expect(r.deaths, 1);
      s.choose(0);
      expect(s.heroFallText, isNull);
      expect(s.deaths, 0);
      expect(s.chronicle.milestones, isEmpty);
      final b = _new()..hp = 1;
      b.extra['styxUntil'] = 10;
      b.units.add(Unit('skeleton', 1, 2, 500));
      b.step(.1);
      expect(b.deaths, 0);
      expect(b.heroFall, isNull);
      expect(b.chronicle.milestones, isEmpty);
    },
  );

  test(
    'El altar recuerda el último golpe efectivo y distingue el golpe letal',
    () {
      final s = _new()
        ..x = 10
        ..y = 10;
      s.units.add(Unit('runner', 1, 0, 100));
      s.step(.1);
      expect(s.altarHp, lessThan(s.altarMax));
      expect(s.lastAltarHit, 'Sabueso');
      expect(s.chronicle.lastAttack, isNull);
      final r = _reload(s);
      expect(r.lastAltarHit, s.lastAltarHit);
      // No known cause in an older save. The previous hit was non-lethal.
      s.altarHp = 0;
      s.step(.1);
      expect(s.chronicle.lastAttack, isNull);
      r.units.clear();
      r.altarHp = 1;
      r.units.add(Unit('ram', 1, 0, 100));
      r.step(.1);
      expect(r.over, isTrue);
      final run = _archive(r);
      expect(run.lastAttack, 'Demoledor');
      expect(run.lastAttackType, 'ram');
      expect(run.tip, contains('demoledores'));
      expect(run.nights, 0);
      expect(run.toJson(), _reload(r).chronicle.toJson());
    },
  );

  test('Un ataque de área registra al agresor y cada caída una sola vez', () {
    final s = _new()
      ..altarHp = 1
      ..hp = 1;
    final p = Unit('wolf', 0, 1, 1, friendly: true)..cd = 10;
    s.units.add(p);
    expect(s.renamePet(p, 'Argos'), isTrue);
    s.units.add(Unit('bomber', 1, 1, 300));
    s.step(.05);
    expect(s.over, isTrue);
    expect(s.heroFallText, isNull);
    expect(s.deaths, 1);
    final run = _archive(s);
    expect(run.lastAttack, 'Explosivo');
    expect(run.tip, contains('resucita'));
    expect(run.milestones.where((e) => e.contains('Argos')), hasLength(1));
    expect(run.milestones, hasLength(2));
    expect(run.fallenCompanions.single, 'Día 1 · Argos (Lobo) · Explosivo');
    expect(_reload(s).fallenCompanions, run.fallenCompanions);
  });

  test('La trampa de una sala derriba al héroe sin inventar un enemigo', () {
    final s = _new();
    _enterDungeon(s);
    final saved = s.toJson()
      ..['hazardIn'] = .01
      ..['hazardArmed'] = true
      ..['hazardX'] = s.x
      ..['hazardY'] = s.y;
    final r = Simulation.fromJson(saved)..hp = 1;
    r.step(.05);
    expect(r.heroFall, 'Trampa ancestral');
    expect(r.inDungeon, isFalse);
    expect(r.lastAltarHit, isNull);
    expect(r.deaths, 1);
  });

  test(
    'El memorial distingue la guarnición y la sala tras volver y recargar',
    () {
      final s = _new();
      s.recruit('wolf');
      s.renamePet(s.pets.single, 'Argos');
      s.recruit('lion');
      _enterDungeon(s);
      final inside = _reload(s);
      expect(inside.garrison.single.type, 'lion');
      inside.units.removeWhere((u) => !u.friendly);
      inside.pets.single
        ..x = 0
        ..y = 2
        ..hp = 1
        ..cd = 10;
      inside.units.add(Unit('skeleton', 0, 2, 250));
      inside.step(.1);
      expect(inside.pets, isEmpty);
      expect(
        inside.fallenCompanions.single,
        'Día 1 · Sala 1 · Argos (Lobo) · Hoplita',
      );
      final outside = _reload(inside)..returnHome();
      expect(outside.inDungeon, isFalse);
      expect(outside.pets.single.type, 'lion');
      outside.pets.single
        ..hp = 1
        ..cd = 10;
      outside.units.add(Unit('bomber', 1, -1, 250));
      outside.step(.05);
      expect(outside.fallenCompanions, [
        'Día 1 · Sala 1 · Argos (Lobo) · Hoplita',
        'Día 1 · León · Explosivo',
      ]);
      for (int i = 0; i < 15; i++) {
        outside.recordMilestone('Recuerdo $i.');
      }
      final run = _archive(_reload(outside));
      expect(run.milestones.any((e) => e.contains('Argos')), isFalse);
      expect(run.fallenCompanions, outside.fallenCompanions);
      expect(run.restart().fallenCompanions, isEmpty);
    },
  );

  test(
    'El memorial mantiene las 30 bajas más recientes aunque coincidan nombres',
    () {
      final s = _new();
      for (int i = 0; i < 32; i++) {
        s.recruit('wolf');
        final p = s.pets.last
          ..hp = 1
          ..cd = 10
          ..x = 1
          ..y = 0;
        s.renamePet(p, i < 30 ? 'Guardián $i' : 'Nube');
      }
      s.units.add(Unit('bomber', 1, 0, 500));
      s.step(.05);
      final entries = _archive(s).fallenCompanions;
      expect(entries, hasLength(30));
      expect(entries.first, contains('Guardián 2 (Lobo)'));
      expect(entries.where((e) => e.contains('Nube')), hasLength(2));
      expect(() => entries.clear(), throwsUnsupportedError);
      expect(() => s.fallenCompanions.clear(), throwsUnsupportedError);
    },
  );

  test(
    'Refugio, puesto, compañero y decisiones cuentan hechos confirmados',
    () {
      final s = _new();
      final story = Chronicle(s);
      final pick = story.current!.options.first.title;
      expect(story.choose('spark', 0), isTrue);
      s.resources.updateAll((k, v) => 200);
      expect(s.visit('village'), isTrue);
      s.step(6);
      final who = s.refugees.single;
      expect(s.welcome(who), isFalse);
      expect(s.chronicle.milestones, isEmpty);
      expect(s.build('house', 2, 0), isTrue);
      expect(s.welcome(who), isTrue);
      expect(s.build('mine', 3, 0), isTrue);
      final mine = s.structures.last;
      expect(s.setWork(who, mine), isTrue);
      expect(s.setWork(who, mine), isFalse);
      final p = Unit('wolf', 0, 1, 120, friendly: true)..active = false;
      s.units.add(p);
      expect(s.renamePet(p, 'Argos'), isTrue);
      s.units.add(Unit('skeleton', 0, 1, 300));
      s.step(1.1);
      final r = _archive(_reload(s));
      expect(r.milestones.where((e) => e.contains(who.title)), hasLength(2));
      expect(r.milestones.where((e) => e.contains('Argos')), hasLength(1));
      expect(r.lastDecision, pick);
      expect(r.decisions, 1);
      expect(r.built, 2);
    },
  );

  test(
    'El registro cabe en una campaña infinita y no cambia tras archivarlo',
    () {
      final s = _new()
        ..day = 9
        ..elapsed = 3678.4;
      s.extra.addAll({
        'chests': 2,
        'relics': 1,
        'vow:marble': true,
        'seal:hephaestus': true,
      });
      for (int i = 1; i <= 50; i++) {
        s.recordMilestone('Hito $i.');
      }
      s.altarHp = 0;
      s.step(.1);
      final run = _archive(s);
      expect(run.milestones, hasLength(12));
      expect(run.milestones.first, 'Día 9 · Hito 39.');
      expect(run.milestones.last, 'Día 9 · Hito 50.');
      expect(run.duration, '1:01:18');
      expect(run.nights, 8);
      expect(run.finds, 5);
      expect(run.seals, 1);
      expect(run.achievement, contains('Mármol'));
      expect(run.lastDecision, isNull);
      expect(run.lastAttack, isNull);
      s.extra.clear();
      expect(run.toJson(), RunChronicle.fromJson(run.toJson()).toJson());
    },
  );

  test(
    'Repetir Caos conserva la apariencia y el reto, nunca el inventario',
    () {
      final original = _new('Caos');
      final hero = {
        'name': 'Aster',
        'hair': 2,
        'gender': 0,
        'skin': 1,
        'face': 3,
      };
      original.extra.addAll(hero);
      original.extra.addAll({
        'runId': 'otro',
        'learned': ['Furia'],
        'seal:athena': true,
        'bag': [
          {'rank': 4},
        ],
        'pinnedVow': 'salve',
      });
      original.gain('gold', 500);
      original.altarHp = 0;
      original.step(.1);
      final run = _archive(original);
      expect(run.appearance, hero);
      expect(run.heroName, 'Aster');
      final edited = run.toJson()
        ..['appearance'] = {
          ...run.appearance,
          'runId': 'otro',
          'bag': ['arma'],
        };
      final repeated = RunChronicle.fromJson(edited).restart();
      final expected = _new('Caos')..extra.addAll(hero);
      expect(repeated.toJson(), expected.toJson());
      repeated.skipDay();
      expected.skipDay();
      expect(repeated.toJson(), expected.toJson());
    },
  );

  test(
    'La repetición conserva la revisión del mundo y rechaza versiones desconocidas',
    () {
      for (final n in [1, 2, 3, 4, World.latest]) {
        final s = Simulation.fromJson(_new().toJson()..['worldRevision'] = n);
        final copy = _archive(s).restart();
        expect(copy.toJson()['worldRevision'], n);
        expect(copy.hasAshQuest, n >= 3);
        expect(copy.hasMarbleQuest, n >= 4);
      }
      for (final n in [0, World.latest + 1]) {
        expect(
          () => RunChronicle.fromJson(
            _new().chronicle.toJson()..['worldRevision'] = n,
          ),
          throwsFormatException,
        );
      }
    },
  );
}
