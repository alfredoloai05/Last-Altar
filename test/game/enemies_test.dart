import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/game/simulation.dart';

Simulation arena() => Simulation(seed: 81, difficulty: 'Héroe')
  ..x = 6
  ..y = 6;
void main() {
  test('las ramas y la manifestación del Vacío se conservan en la campaña', () {
    final s = arena()
      ..day = 101
      ..summonVoid();
    expect(s.skillsMetadata.keys, contains('Abismo'));
    expect(s.units.single.title, 'Vacío Primordial');
    s.skipAnnouncement();
    s.units.single
      ..hp = 1
      ..x = s.x
      ..y = s.y + 1;
    s.attack();
    s.step(.1);
    expect(s.bosses, 1);
    expect(s.extra['abyssKills'], 1);
    expect(Simulation.fromJson(s.toJson()).extra['abyssKills'], 1);
  });

  test('un cofre remoto puede despertar un guardián que se retira al huir', () {
    final s = arena();
    outer:
    for (int x = 22; x < 120; x++) {
      for (int y = 0; y < 80; y++) {
        if (s.feature(x, y) != 'chest') continue;
        s.x = x.toDouble();
        s.y = y.toDouble();
        s.target(s.x, s.y);
        s.step(.05);
        if (s.bossAlive) break outer;
      }
    }
    expect(s.units.single.guardian, isTrue);
    s.skipAnnouncement();
    s.gain('crystal', 5);
    s.returnHome();
    s.step(.05);
    expect(s.bossAlive, isFalse);
    expect(s.bosses, 0);
  });

  test('la lanza perfora en línea pero no golpea a los flancos', () {
    final s = arena();
    s.extra.addAll({'weapon': 'Lanza', 'range': 2.7});
    s.units.addAll([
      Unit('skeleton', 7, 6, 100),
      Unit('skeleton', 8, 6, 100),
      Unit('skeleton', 6, 8, 100),
    ]);
    s.attack();
    s.step(.1);
    expect(s.units[0].hp, lessThan(100));
    expect(s.units[1].hp, lessThan(100));
    expect(s.units[2].hp, 100);
  });

  test('las trampas de la mazmorra conservan su cuenta al cargar', () {
    final s = arena()
      ..x = 13
      ..y = -2;
    s.target(13, -2);
    s.step(.1);
    s.units.clear();
    s.units.add(Unit('skeleton', -5, -5, 1e6)..cd = 30);
    final state = s.toJson()..['hazardIn'] = .05;
    final armed = Simulation.fromJson(state)..step(.1);
    expect(armed.shots.any((shot) => shot.type == 'warn'), isTrue);
    final r = Simulation.fromJson(armed.toJson())..step(1.6);
    expect(r.hp, lessThan(r.maxHp));
    expect(r.phaseLeft, s.phaseLeft);
  });

  test('volver al altar evita edificios que ocupen la posición inicial', () {
    final s = arena();
    s.build('wall', 1, 1);
    s.gain('crystal', 5);
    s.returnHome();
    expect((s.x, s.y), isNot((1, 1)));
    expect(s.x * s.x + s.y * s.y, lessThan(3));
  });

  test('el sacerdote recibe y cura al atacante en retirada', () {
    final s = arena();
    final wounded = Unit('skeleton', -5, 1, 120)
      ..hp = 12
      ..special = 0;
    final healer = Unit('healer', -7, 1, 120)..special = 0;
    s.units.addAll([wounded, healer]);
    s.step(.15);
    expect(wounded.hp, greaterThan(12));
    expect(wounded.state, 'retreat');
    expect(wounded.x, lessThan(-5));
    expect(s.shots.map((shot) => shot.type), contains('heal'));
  });
  test('el infiltrado sabotea la producción y el demoledor el muro', () {
    final s = arena();
    s.gain('stone', 10);
    s.build('sawmill', -5, 0);
    s.build('wall', 0, -5);
    final mill = s.structures[1], wall = s.structures[2];
    s.upgrade(wall);
    final ram = Unit('ram', 0, -6, 300);
    s.units.addAll([Unit('sapper', -6, 0, 200), ram]);
    s.step(.1);
    expect(mill.hp, lessThan(mill.maxHp));
    expect(wall.hp, lessThan(wall.maxHp));
    expect(ram.hp, lessThan(300));
  });
  test(
    'el invocador añade enemigos y el explosivo detona al alcanzar su objetivo',
    () {
      final s = arena();
      s.units.add(Unit('summoner', -6, 1, 90)..special = 0);
      s.units.add(Unit('bomber', 0, -1, 60));
      s.step(.1);
      expect(s.altarHp, lessThan(s.altarMax));
      expect(s.units.map((u) => u.type), contains('skeleton'));
      expect(s.units.map((u) => u.type), isNot(contains('bomber')));
    },
  );
  test('área de martillo y mejora de agilidad afectan a la simulación', () {
    final s = arena(), basic = arena();
    s.extra.addAll({'weapon': 'Martillo', 'haste': 40});
    s.units.addAll([Unit('skeleton', 6, 7, 110), Unit('skeleton', 7, 6, 110)]);
    s.attack();
    s.step(.1);
    expect(s.units.every((u) => u.hp < 110), isTrue);
    s.move(-1, 0);
    basic.move(-1, 0);
    s.step(.3);
    basic.step(.3);
    expect(s.x, lessThan(basic.x));
  });
  test('catapulta, veneno, curación divina y absorción del Vacío', () {
    final s = arena();
    s.resources.updateAll((_, v) => 1000);
    for (final pair in [
      ('divine', 1),
      ('poison', 2),
      ('void', -2),
      ('catapult', -1),
    ]) {
      s.build(pair.$1, pair.$2, 0);
    }
    final drain = s.structures[3]..hp = 120;
    s.altarHp = 500;
    final first = Unit('golem', 0, -3, 300);
    final second = Unit('skeleton', 0, -4, 300);
    s.units.addAll([first, second]);
    s.step(.1);
    expect(drain.hp, greaterThan(120));
    expect(s.altarHp, greaterThan(500));
    expect(first.poison, greaterThan(0));
    expect(second.hp, lessThan(270));
  });
  test('el infiltrado desactiva trampas sin recibir daño', () {
    final s = arena();
    s.build('frost', -2, 0);
    final sapper = Unit('sapper', -2, 0, 60);
    s.units.add(sapper);
    s.step(.1);
    expect(sapper.hp, 60);
    expect(s.structures.last.cd, greaterThan(12));
  });
  test(
    'cada patrón de jefe resuelve el área anunciada y puede herir el altar',
    () {
      for (final day in [5, 10, 25, 50, 100]) {
        final s = arena()
          ..x = 12
          ..y = 12
          ..day = day
          ..summonBoss();
        final boss = s.units.first;
        boss.x = 4;
        boss.y = 0;
        boss.special = 0;
        s.skipAnnouncement();
        s.step(.1);
        expect(boss.wind, greaterThan(0));
        final resumed = Simulation.fromJson(s.toJson());
        resumed.step(1.6);
        expect(resumed.altarHp, lessThan(resumed.altarMax));
        if (day == 5) expect(resumed.units.first.x, 0);
        if (day == 50) expect(resumed.units.last.type, 'warlock');
      }
    },
  );
  test('un campamento lejano no congela la fortaleza en superficie', () {
    final s = arena()
      ..x = 120
      ..y = 120;
    s.units.add(Unit('runner', -1, 0, 100));
    s.step(3);
    expect(s.altarHp, lessThan(990));
  });
}
