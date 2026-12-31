import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/game/simulation.dart';

Simulation _prep() {
  final s = Simulation(seed: 417, difficulty: 'Héroe')
    ..units.add(Unit('skeleton', 2, 1, 3000)..cd = 60);
  s.resources.updateAll((k, v) => 100);
  for (final key in ingredientNames.keys) {
    s.gainIngredient(key, 10);
  }
  s.extra['seal:hephaestus'] = true;
  s.extra['seal:persephone'] = true;
  return s;
}

Simulation _reload(Simulation s) =>
    Simulation.fromJson(jsonDecode(jsonEncode(s.toJson())));
void _cast(Simulation s, String name) {
  final spell = grimoire.firstWhere((f) => f.name == name);
  if (s.abilities[spell.slot] != name)
    expect(s.prepareSpell(spell), isTrue, reason: name);
  s.cast(spell.slot);
  expect(s.cooldowns[spell.slot], spell.delay);
}

void main() {
  test('Cada reacción se descubre jugando y se puede fijar tras reanudar', () {
    for (final r in Reaction.values) {
      final s = _prep();
      s.pinReaction(r);
      expect(s.pinnedReaction, isNull);
      switch (r) {
        case Reaction.frostfire:
          _cast(s, 'Escarcha');
          _cast(s, 'Pira');
        case Reaction.venom:
          s.units.first.poison = 2;
          _cast(s, 'Pira');
          expect(s.units.first.poison, 0);
        case Reaction.fracture:
          _cast(s, 'Escarcha');
          s.extra['weapon'] = 'Martillo';
          s.attack();
          expect(s.units.first.slow, 0);
        case Reaction.gust:
          expect(s.weather, Weather.breeze);
          _cast(s, 'Pira');
        case Reaction.lava:
          _cast(s, 'Falla');
          _cast(s, 'Pira');
        case Reaction.blood:
          s.hp = 50;
          _cast(s, 'Sangría');
          final hp = s.hp;
          s.extra['weapon'] = 'Hoja corrupta';
          s.attack();
          expect(s.hp, closeTo(hp + 5, .001));
        case Reaction.eclipse:
          _cast(s, 'Rayo');
          s.extra['weapon'] = 'Hoja corrupta';
          s.attack();
        case Reaction.storm:
          for (int d = 2; d < 100 && !s.weather.wet; d++) {
            s.day = d;
          }
          expect(s.weather.wet, isTrue);
          _cast(s, 'Rayo');
      }
      expect(s.reactionsMade(r), 1, reason: r.title);
      expect(s.discoveredReactions, 1, reason: r.title);
      s.pinReaction(r);
      final loaded = _reload(s);
      expect(loaded.pinnedReaction, r);
      loaded.pinReaction(null);
      expect(loaded.pinnedReaction, isNull);
      expect(loaded.reactionsMade(r), 1);
    }
  });

  test('La marea de Poseidón conduce rayos solo en la zona inundada', () {
    for (final inside in [true, false]) {
      final s = _prep();
      expect(s.weather.wet, isFalse);
      s.units.add(Unit('poseidon', 5, 1, 10000, boss: true)..special = 0);
      s.step(1.6);
      final tide = s.siegeField!;
      s.units.first
        ..x = tide.tx + (inside ? 1 : 2.1)
        ..y = tide.ty;
      _cast(s, 'Rayo');
      expect(s.reactionsMade(Reaction.storm), inside ? 1 : 0);
    }
  });

  test('Falla se guarda por víctima y caduca antes de un segundo intento', () {
    final s = _prep();
    s.units.add(Unit('archer', 5.3, 1, 2000)..cd = 60);
    _cast(s, 'Falla');
    final r = _reload(s);
    expect(r.units.first.trace, 'earth');
    expect(r.units.last.trace, isEmpty);
    r.step(4.1);
    _cast(r, 'Pira');
    expect(r.reactionsMade(Reaction.lava), 0);
    expect(r.units.first.trace, isEmpty);
    _cast(s, 'Pira');
    expect(s.reactionsMade(Reaction.lava), 1);
  });

  test('Céfiro libera al héroe y el bronce lo dejan solo los jefes', () {
    final s = _prep();
    final index = brews.indexWhere((f) => f.name == 'Céfiro');
    expect(s.brew(index), isTrue);
    s.extra['rootedUntil'] = 1.0;
    s.extra['disarmedUntil'] = 1.0;
    s.potion();
    expect(s.effects, contains('Céfiro 12 s'));
    expect(s.rooted || s.disarmed, isFalse);
    final start = s.stock('bronze');
    s.units.first.hp = 1;
    s.attack();
    expect(s.stock('bronze'), start);
    s.step(.7);
    s.units.add(Unit('hydra', 2, 1, 1, boss: true));
    s.attack();
    expect(s.stock('bronze'), start + 1);
    expect(_reload(s).stock('bronze'), start + 1);
  });
}
