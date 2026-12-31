import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/domain/workshop.dart';
import 'package:last_altar/game/simulation.dart';

Simulation ready() {
  final s = Simulation(seed: 691, difficulty: 'Héroe');
  s.resources.updateAll((k, v) => 50);
  for (final key in ingredientNames.keys) {
    s.gainIngredient(key, 30);
  }
  return s;
}

Simulation reload(Simulation s) =>
    Simulation.fromJson(jsonDecode(jsonEncode(s.toJson())));

void main() {
  test('Laberinto retira la señal del asedio interrumpido tras cargar', () {
    final spell = grimoire.firstWhere((f) => f.name == 'Laberinto');
    final s = ready();
    if (spell.seal != null) s.extra['seal:${spell.seal}'] = true;
    expect(s.prepareSpell(spell), isTrue);
    final boss = Unit('hades', 2, 1, 750, boss: true)
      ..wind = .8
      ..tx = 2
      ..ty = 1;
    s.units.add(boss);
    s.shots.add(Shot.fromUnit('warn', boss, 2, 1, .8));
    s.shots.add(Shot('warn', 8, 2, 7, 1, .8));
    final restored = reload(s);
    expect(restored.shots.where((s) => s.type == 'warn'), hasLength(2));
    restored.cast(spell.slot);
    expect(restored.units.single.wind, 0);
    expect(restored.shots.where((s) => s.type == 'warn').single.tx, 7);
  });

  test('La alquimia es atómica y guarda los frascos por campaña', () {
    final s = Simulation(seed: 317, difficulty: 'Héroe');
    final herbs = s.stock('herb');
    expect(s.brew(1), isFalse);
    expect(s.stock('herb'), herbs);
    s.gainIngredient('dew', 1);
    expect(s.brew(1), isTrue);
    expect(s.brewCount, 1);
    expect(s.stock('herb'), herbs - 2);
    expect(s.stock('dew'), 0);
    expect(s.brew(1), isFalse);
    final restored = reload(s)..hp = 20;
    restored.potion();
    expect(restored.hp, closeTo(44, .01));
    expect(restored.brewSlot, 0);
    expect(restored.bottles(1), 0);
    final active = reload(restored);
    expect(active.brewRegen, greaterThan(0));
    active.potion();
    expect(active.stock('herb'), herbs - 2);
    active.step(9);
    expect(active.brewRegen, 0);
    expect(active.hp, greaterThan(80));
  });
  test('Un elixir no se pierde si no hay nada que restaurar', () {
    final s = ready()..brew(2);
    s.potion();
    expect(s.bottles(2), 1);
    s.cooldowns[1] = 6;
    s.energy = 10;
    s.potion();
    expect(s.cooldowns[1], 3);
    expect(s.energy, 75);
    expect(s.bottles(2), 0);
    s.step(2.1);
    s.brew(3);
    s.potion();
    expect(s.arcaneMight, 12);
    expect(s.effects, contains('Furia 18 s'));
    s.step(19);
    expect(s.arcaneMight, 0);
  });
  test(
    'Ámbar protege y la Estigia evita una sola muerte después de guardar',
    () {
      final s = ready();
      expect(s.brew(5), false);
      s.extra['seal:styx'] = true;
      s.brew(4);
      s.potion();
      final first = s.barrier;
      s.units.add(Unit('skeleton', 1, 1, 500));
      s.step(.1);
      expect(s.barrier, lessThan(first));
      expect(s.hp, s.maxHp);
      s.units.clear();
      s.step(26);
      expect(s.barrier, 0);
      expect(s.brew(5), true);
      s.potion();
      final r = reload(s)..hp = 1;
      r.units.add(Unit('skeleton', 1, 1, 500));
      r.step(.05);
      expect(r.deaths, 0);
      expect(r.invulnerable, greaterThan(1));
      expect(r.effects, isEmpty);
      r.hp = 1;
      r.step(3.5);
      expect(r.deaths, 1);
    },
  );
  test(
    'Aprender y equipar conserva las recargas y la combinación de frío y fuego',
    () {
      final s = ready();
      expect(s.prepareSpell(grimoire[0]), isTrue);
      expect(s.prepareSpell(grimoire[1]), isTrue);
      expect(s.prepareSpell(grimoire[4]), isFalse);
      s.cast(0);
      expect(s.energy, 100);
      s.units.add(Unit('runner', 2, 1, 500));
      s.cast(0);
      expect(s.units.first.slow, greaterThan(0));
      final r = reload(s);
      final target = r.units.first;
      final before = target.hp;
      r.cast(1);
      expect(before - target.hp, closeTo(119.6, .01));
      expect(target.slow, 0);
      expect(r.extra['combos'], 1);
      expect(r.prepareSpell(basicArts[1]), true);
      expect(r.prepareSpell(grimoire[1]), true);
      expect(r.stock('ember'), 28);
      final energy = r.energy;
      r.cast(1);
      expect(r.energy, energy);
      expect(r.cooldowns[1], 7);
    },
  );
  test('Cada técnica sellada tiene efecto y coste, incluida la definitiva', () {
    for (final f in grimoire.skip(2).take(6)) {
      final s = ready();
      if (f.seal != null) s.extra['seal:${f.seal}'] = true;
      expect(s.prepareSpell(f), true, reason: f.name);
      s.altarHp = 700;
      s.hp = 70;
      s.units.addAll([Unit('golem', 2, 1, 500), Unit('healer', 3, 1, 500)]);
      if (f.slot == 3) {
        s.cast(3);
        expect(s.cooldowns[3], 0);
        s.ultimate = 100;
      }
      s.cast(f.slot);
      expect(s.cooldowns[f.slot], f.delay, reason: f.name);
      expect(s.energy, 100 - f.energy);
      if (f.slot == 3) expect(s.ultimate, 0);
      if (f.name == 'Jardín') {
        expect(s.altarHp, greaterThan(700));
        expect(s.hp, greaterThan(70));
      } else {
        expect(s.units.first.hp, lessThan(500), reason: f.name);
      }
      if (f.name == 'Sangría') expect(s.hp, greaterThan(70));
      if (f.name == 'Cadena') expect(s.units.last.hp, lessThan(500));
      if (f.name == 'Laberinto') expect(s.units.last.cd, greaterThan(0));
      if (f.name == 'Apoteosis') expect(s.invulnerable, 4);
    }
  });
  test(
    'La runa pertenece al arma y se desactiva cuando la guardas o se rompe',
    () {
      final s = ready();
      expect(s.inscribe(inscriptions.first), false);
      final w = Workshop(s)..equipStarterSword();
      expect(s.inscribe(inscriptions.first), true);
      expect(s.inscribe(inscriptions.first), false);
      w.equip(w.bag.first);
      expect(s.sigil, isEmpty);
      w.equip(w.bag.first);
      final r = reload(s);
      final rw = Workshop(r)..refresh();
      expect(r.sigil, 'Invierno');
      r.units.add(Unit('skeleton', 1.5, 1, 1000));
      for (int i = 0; i < 3; i++) {
        r.attack();
        r.step(.82);
      }
      expect(r.units.first.slow, greaterThan(0));
      rw.bag.first['life'] = 0;
      rw.refresh();
      expect(r.sigil, isEmpty);
    },
  );
  test(
    'El pacto de la llama dura hasta el amanecer y no admite cambios dobles',
    () {
      final s = ready();
      expect(s.flameLevel, 2);
      expect(s.setFlame(5), false);
      s.day = 6;
      expect(s.setFlame(5), true);
      expect(s.flamePressure, 1.6);
      expect(s.setFlame(1), false);
      final r = reload(s)..skipDay();
      expect(r.nightEvent, r.forecast);
      expect(r.setFlame(2), false);
      final json = r.toJson();
      json['remaining'] = 0;
      final cleared = Simulation.fromJson(json)..step(.1);
      expect(cleared.flameLevel, 2);
      expect(cleared.stock('ember'), 33);
      expect(cleared.day, 7);
      expect(cleared.earned(vows[10]), true);
    },
  );
  test('Los objetivos son opcionales y no se pueden cobrar dos veces', () {
    final s = ready();
    expect(s.claimVow(vows[1]), false);
    s.brew(1);
    expect(s.suggestedVow, vows[1]);
    expect(s.claimVow(vows[1]), true);
    expect(reload(s).claimVow(vows[1]), false);
  });
}
