import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/domain/workshop.dart';
import 'package:last_altar/game/simulation.dart';

Simulation _play() => Simulation(seed: 417, difficulty: 'Héroe');
Simulation _load(Simulation s) =>
    Simulation.fromJson(jsonDecode(jsonEncode(s.toJson())));
Unit _foe(String type, [double x = 2, double y = 1]) =>
    Unit(type, x, y, 1500)..special = 0;
Simulation _training(String type) => _play()
  ..day = 5
  ..units.add(_foe(type))
  ..step(.03);

void main() {
  test(
    'El pulgar favorece el frente sin cancelar movimiento ni robar la marca',
    () {
      final s = _play()..move(1, 0);
      final side = _foe('skeleton', 1, 1.96)..cd = 60;
      final ahead = _foe('skeleton')..cd = 60;
      s.units.addAll([side, ahead]);
      expect(s.attackTarget, same(ahead));
      s.markEnemy(side);
      s.attack();
      s.move(1, 0);
      s.step(.10);
      expect(s.x, greaterThan(1));
      expect(s.facingY, 1);
      s.step(.12);
      expect(s.facingX, 1);
      expect(ahead.hp, ahead.maxHp);
      expect(s.extra['hits'], 1);
    },
  );

  test('El ritmo de carga cambia según las diez familias', () {
    final s = _play();
    final times = <double>{};
    for (final name in classes.take(10)) {
      s.extra['weapon'] = name;
      times.add(s.chargeDuration);
      expect(s.beginCharge(), isTrue);
      s.step(s.chargeDuration * .9);
      expect(s.chargeReady, isFalse);
      s.step(s.chargeDuration * .1);
      expect(s.releaseCharge(), isTrue);
      s.step(1);
    }
    expect(times, hasLength(10));
    expect(s.extra['hits'], 0);
    expect(s.energy, s.maxEnergy);
  });

  test('Esquiva perfecta con pausa opcional y una sola réplica manual', () {
    final s = _play()
      ..extra['dodgePause'] = true
      ..units.addAll([_foe('warlock'), _foe('warlock')]);
    expect(s.dodge(0, 1), isTrue);
    s.step(.03);
    expect(s.extra['perfectDodges'], 1);
    expect(s.riposteReady, isTrue);
    final time = s.elapsed;
    s.step(.09);
    expect(s.elapsed, time);
    expect(s.extra['hits'], 0);
    final r = _load(s);
    expect(r.attack(), isTrue);
    expect(r.riposteReady, isFalse);
    expect(r.extra['hits'], 1);
    expect(s.units.first.hp, 1500);
    final plain = _play()
      ..dodge(0, 1)
      ..step(.2);
    expect(plain.riposteReady, isFalse);
  });

  test(
    'Las ruinas se cobran una vez, solo al cargar hacia ellas y sin enemigo',
    () {
      final s = _play()
        ..x = 3
        ..y = 4
        ..extra['weapon'] = 'Martillo';
      expect(s.breakableRuin, (4, 4));
      final stone = s.stock('stone');
      s.beginCharge();
      s.step(.9);
      final foe = _foe('skeleton', 4, 4);
      s.units.add(foe);
      expect(s.releaseCharge(), isTrue);
      expect(foe.hp, lessThan(foe.maxHp));
      expect(s.stock('stone'), stone);
      s.units.clear();
      s.beginCharge();
      s.step(.9);
      expect(s.releaseCharge(), isTrue);
      expect(s.stock('stone'), stone + 2);
      final r = _load(s)
        ..beginCharge()
        ..step(.9);
      r.releaseCharge();
      expect(r.stock('stone'), stone + 2);
      expect(r.extra['hits'], 2);
    },
  );

  test(
    'Raíces, desarme y empuje admiten respuesta tras guardar en el aviso',
    () {
      for (final type in ['warlock', 'harpy', 'golem']) {
        final s = _training(type);
        final threat = s.units.single.intent!;
        final r = _load(s);
        expect(r.units.single.intent, threat);
        r.move(0, 1);
        r.step(threat.duration + .02);
        expect(r.hp, r.maxHp, reason: type);
        expect(r.rooted || r.disarmed, isFalse);
        s.step(threat.duration + .02);
        expect(s.hp, lessThan(s.maxHp));
        if (type == 'harpy') {
          expect(s.disarmed, isTrue);
          expect(s.attack(), isFalse);
          s.cast(0);
          expect(s.cooldowns.first, greaterThan(0));
        } else if (type == 'warlock') {
          expect(s.rooted, isTrue);
          s.move(0, 1);
          s.step(.15);
          expect(s.y, 1);
          expect(s.dodge(0, 1), isTrue);
          expect(s.rooted, isFalse);
        } else {
          expect(s.x, lessThan(1));
        }
      }
    },
  );

  test('La carga corta un sabotaje. Una mina desprotegida sí se desgasta', () {
    final s = _play()
      ..day = 6
      ..x = -1.9
      ..y = 1;
    s.resources.updateAll((k, v) => 80);
    expect(s.build('mine', -3, 0), isTrue);
    s.units.add(_foe('sapper', -2, 0));
    s.step(.04);
    expect(s.units.single.intent, Threat.sabotage);
    final stock = s.structures.last.wear;
    final r = _load(s)..step(1.7);
    expect(r.structures.last.wear, greaterThanOrEqualTo(stock + .25));
    s.beginCharge();
    s.step(.7);
    expect(s.releaseCharge(), isTrue);
    s.step(1);
    expect(s.extra['interruptions'], 1);
    expect(s.structures.last.wear, stock);
  });

  test(
    'Del plano a una veta conocida, sin viaje al buscar un premio de jefe',
    () {
      final s = _play();
      expect(s.seekMaterial('bronze'), isFalse);
      expect(s.moving, isFalse);
      expect(s.seekMaterial('iron'), isTrue);
      expect(s.feature(s.targetX!.round(), s.targetY!.round()), 'iron');
      final initial = s.stock('iron');
      final r = _load(s)..step(8);
      expect(r.stock('iron'), greaterThan(initial));
      expect(r.stock('ember'), greaterThan(0));
    },
  );

  test('Los planos de la Marea exigen sello, fecha, bronce y espacio', () {
    final s = _play();
    final w = Workshop(s);
    s.resources.updateAll((k, v) => 120);
    final old = Map.of(s.resources);
    expect(w.forgeTide(TidePiece.hammer), contains('Hefesto'));
    s.extra['seal:hephaestus'] = true;
    expect(w.forgeTide(TidePiece.hammer), contains('día 21'));
    s.day = 21;
    expect(w.forgeTide(TidePiece.hammer), contains('materiales'));
    expect(s.resources, old);
    s.gainIngredient('bronze', 4);
    for (final piece in TidePiece.values) {
      expect(w.forgeTide(piece), contains(piece.title));
      expect(w.forgeTide(piece), contains('mochila'));
    }
    expect(s.stock('bronze'), 0);
    expect(s.extra['forgeSet'], 3);
    expect(w.bag, hasLength(3));
    final r = _load(s);
    final gear = Workshop(r)..refresh();
    final hammer = gear.equipped(0)!;
    expect(itemTitle(hammer), 'Rompeolas');
    expect(hammer['rank'], 4);
    hammer['life'] = 1;
    r.beginCharge();
    r.step(.9);
    r.units.add(_foe('skeleton'));
    r.releaseCharge();
    gear.tick();
    expect(r.units.single.trace, 'water');
    expect(r.extra['weapon'], 'Puños');
    expect(r.extra['forgeSet'], 2);
    expect(r.extra['breakerHammer'], isFalse);
    r.cast(1);
    expect(r.reactionsMade(Reaction.storm), 1);
    expect(gear.repair(hammer), 'Arma reparada');
    expect(r.extra['forgeSet'], 3);
    expect(r.extra['breakerHammer'], isTrue);
    expect(r.extra['weapon'], 'Martillo');
  });

  test(
    'Cambiar el arma justo después del golpe desgasta la pieza correcta',
    () {
      final s = _play()..units.add(_foe('skeleton'));
      final w = Workshop(s)
        ..equipStarterSword()
        ..create(4, 0);
      s.attack();
      w.equip(w.bag.last);
      w.tick();
      expect(w.bag.first['life'], 99);
      expect(w.bag.last['life'], 100);
    },
  );
}
