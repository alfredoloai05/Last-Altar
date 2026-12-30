// Run: dart tool/survival.dart [seed] [nights] [mode] [active|revive|passive|ranger|rangerRevive]
// A reproducible player policy, with no changes to the simulation's state,
// starting resources, clocks, damage, XP or random stream. No rendering.
import 'dart:convert';
import 'dart:io';

import 'package:last_altar/domain/story.dart';
import 'package:last_altar/domain/workshop.dart';
import 'package:last_altar/game/simulation.dart';
import 'package:last_altar/ui/companion_care.dart';

const _modes = ['Aprendiz', 'Héroe', 'Pesadilla', 'Caos'];
const _plan = [
  ('archer', 2, 2),
  ('sawmill', 2, -2),
  ('quarry', -2, 2),
  ('archer', -2, -2),
  ('mine', -3, 1),
  ('sawmill', 3, -1),
  ('quarry', 1, 3),
  ('sawmill', -1, -3),
  ('archer', 2, 0),
  ('archer', -2, 0),
  ('archer', 0, -2),
  ('archer', 0, 2),
  ('divine', 1, -1),
  ('poison', -1, 1),
  ('catapult', -1, -1),
  ('void', -3, -1),
  ('prism', -3, 3),
];
const _supplyCircuit = [
  (-4, -1),
  (-3, -3),
  (-4, 2),
  (-6, -2),
  (1, -5),
  (3, -3),
  (4, -1),
  (3, 2),
  (1, 4),
];
const _rangerCircuit = [..._supplyCircuit, (5, 3), (-4, -5)];
const _priority = [
  'Bastión',
  'Artesano',
  'Centella',
  'Égida',
  'Halo',
  'Esencia',
  'Furia',
  'Provisiones',
  'Hierro',
  'Cristales',
  'Llama',
  'Oro',
];
const _attributeCycle = [
  'Ingeniería',
  'Ingeniería',
  'Destreza',
  'Fuerza',
  'Agilidad',
  'Vitalidad',
];

// Passive keeps the same day plan and answers mandatory choices only.
// No attacks, movement, skills, potions, point spending or repairs at night.
enum _Policy {
  active,
  revive,
  passive,
  ranger,
  rangerRevive;

  bool get trades => this == ranger || this == rangerRevive;
  bool get savesSkills => this == revive || this == rangerRevive;
}

class _Player {
  final _Policy policy;
  final Simulation sim;
  late final Workshop workshop = Workshop(sim)..equipStarterSword();
  _Player(int seed, String difficulty, this.policy)
    : sim = Simulation(seed: seed, difficulty: difficulty);
  int _nextSupply = 0, _morning = 0, _allocated = 0;
  int choices = 0, casts = 0, harvests = 0, repairs = 0, upgrades = 0;
  int attacks = 0;
  int _production = 0;
  final _sacrificeNights = <int>[];
  int _sacrificesDuringBoss = 0;
  int? _archersOnDayFive;
  final _faced = <String>{};
  final _killsPerNight = <int>[];
  int _lastKills = 0;
  bool _afford(Map<String, int> cost) =>
      cost.entries.every((e) => sim.resources[e.key]! >= e.value);

  void _answer() {
    var index = 0;
    for (final p in _priority) {
      final i = sim.choices.indexWhere((option) => option.startsWith(p));
      if (i >= 0) {
        index = i;
        break;
      }
    }
    // The first death choice gives up a learned rank to remain in combat.
    final resisted = sim.hp <= 0 && sim.choices[index].startsWith('Perder ');
    if (resisted && policy.savesSkills) index = 1;
    final boss = sim.bossAlive;
    sim.choose(index);
    if (resisted && index == 0 && sim.hp > 0) {
      _sacrificeNights.add(sim.day);
      if (boss) _sacrificesDuringBoss++;
    }
    choices++;
  }

  void _travel() {
    if (sim.moving) return;
    final route = policy.trades ? _rangerCircuit : _supplyCircuit;
    while (_nextSupply < route.length) {
      final (x, y) = route[_nextSupply++];
      if (!sim.revealed(x, y) || sim.feature(x, y).isEmpty) continue;
      sim.target(x.toDouble(), y.toDouble());
      if (sim.moving) return;
    }
    if (sim.x != 1 || sim.y != 1) sim.target(1, 1);
  }

  bool _repair() {
    for (final s in sim.structures) {
      if (s.hp > s.maxHp * .7 && s.wear < .75) continue;
      if (!_afford(sim.repairCost(s))) continue;
      final old = s.hp;
      final wear = s.wear;
      sim.repair(s);
      if (s.hp > old || s.wear < wear) {
        repairs++;
        return true;
      }
    }
    return false;
  }

  // A second build exercises the cases a sword-only run never sees.
  bool _rangerSupplies() {
    if (sim.shrines > 0 && (sim.trusted ? sim.tame() : sim.rescue())) {
      return true;
    }
    if (workshop.equipped(0)?['id'] != 4 &&
        _afford(workshop.recipe(4)) &&
        workshop.bag.length < workshop.space) {
      workshop.craft(4);
      if (workshop.bag.last['equipped'] != true) {
        workshop.equip(workshop.bag.last);
      }
      return true;
    }
    if (sim.day < 2 || !workshop.trader || sim.resources['gold']! <= 20) {
      return false;
    }
    final offers = workshop.offers;
    for (final k in ['iron', 'stone', 'wood']) {
      final stock = k == 'iron' ? 12 : 35;
      final index = offers.indexWhere((o) => o.$1 == k);
      if (sim.resources[k]! < stock && index >= 0) {
        workshop.buy(index);
        return true;
      }
    }
    return false;
  }

  // At most one economic action per second. No changes are made to the
  // fields returned from the game or inventory.
  void _economy() {
    if (_repair()) return;
    if (policy.trades && _rangerSupplies()) return;
    final weapon = workshop.equipped(0);
    if (weapon != null && weapon['life'] < 25 && sim.resources['iron']! >= 2) {
      workshop.repair(weapon);
      return;
    }
    if (weapon == null && _afford(workshop.recipe(4))) {
      workshop.craft(4);
      return;
    }
    for (final (type, x, y) in _plan) {
      if (type == 'prism' && sim.day < 3) continue;
      if (sim.structures.any((s) => s.x == x && s.y == y)) continue;
      if (!_afford(sim.cost(type))) continue;
      if (sim.build(type, x, y)) return;
    }
    final towers = sim.structures.where((s) => s.tower && s.level < 5).toList()
      ..sort((a, b) => a.level.compareTo(b.level));
    for (final tower in towers) {
      if (sim.day < sim.upgradeDay(tower) || !_afford(sim.upgradeCost(tower)))
        continue;
      final level = tower.level;
      sim.upgrade(tower);
      if (tower.level > level) upgrades++;
      return;
    }
    final altar = sim.structures.first;
    if (altar.level < 5 &&
        sim.day >= sim.upgradeDay(altar) &&
        _afford(sim.upgradeCost(altar))) {
      sim.upgrade(altar);
      return;
    }
    if (weapon != null && weapon['rank'] < 5) workshop.improve(weapon);
  }

  void _fight() {
    double closest = double.infinity;
    Unit? enemy;
    for (final u in sim.units) {
      if (u.friendly || u.hp <= 0) continue;
      final dx = u.x - sim.x, dy = u.y - sim.y;
      final d2 = dx * dx + dy * dy;
      if (d2 < closest && u.x * u.x + u.y * u.y <= 64) {
        closest = d2;
        enemy = u;
      }
    }
    if (sim.hp < sim.maxHp * .38 && sim.resources['herb']! >= 2) {
      sim.potion();
      return;
    }
    if (enemy != null && closest <= sim.attackRange * sim.attackRange) {
      sim.move(0, 0);
      if (sim.attackCooldown == 0 && sim.attack()) {
        attacks++;
        workshop.tick();
      }
    } else if (enemy != null) {
      // Chase with the joystick. Tapping an enemy on a dungeon entrance
      // would start a detour and pause the exterior invasion indefinitely.
      sim.move(enemy.x - sim.x, enemy.y - sim.y);
    } else {
      sim.move(0, 0);
      if (sim.x != 1 || sim.y != 1) sim.target(1, 1);
    }
    if (sim.choices.isNotEmpty || sim.showingBoss) return;
    if (closest <= 2.25 && sim.guard <= 0) sim.block();
    final skill = sim.hp < sim.maxHp * .58 && sim.cooldowns[2] <= 0
        ? 2
        : sim.ultimate >= 100 && closest <= 100
        ? 3
        : closest <= 10 && sim.cooldowns[0] <= 0
        ? 0
        : closest <= 64 && sim.cooldowns[1] <= 0
        ? 1
        : null;
    if (skill == null) return;
    final before = sim.cooldowns[skill];
    sim.cast(skill);
    if (sim.cooldowns[skill] > before) casts++;
  }

  Map<String, Object> run(int limit) {
    // Even the longest day + night fits in 1,500 seconds. Bounding the
    // controller's tick count also catches stalled choices or an endless wave.
    final tickBudget = limit * 1500 * 30;
    double lowestAltar = 1, lowestHealth = 1;
    for (int tick = 0; tick < tickBudget && !sim.over; tick++) {
      if (sim.day != _morning) {
        sim.move(0, 0);
        if (_morning > 0) {
          _killsPerNight.add(sim.kills - _lastKills);
          _lastKills = sim.kills;
        }
        _morning = sim.day;
        if (sim.day == 5) {
          _archersOnDayFive = sim.structures
              .where((s) => s.type == 'archer' && s.level == 5)
              .length;
        }
        _nextSupply = 0;
      }
      if (policy.trades && !sim.night && sim.choices.isEmpty) {
        final story = Chronicle(sim);
        final chapter = story.current;
        if (chapter != null) story.choose(chapter.id, 0);
      }
      if (sim.choices.isNotEmpty) {
        _answer();
        continue;
      }
      if (sim.nightsSurvived >= limit) break;
      if (sim.showingBoss) sim.skipAnnouncement();
      for (final u in sim.units) {
        if (u.boss) _faced.add(u.title);
      }
      if (tick % 15 == 0 && sim.respawn <= 0) {
        if (workshop.points > 0 && (!sim.night || policy != _Policy.passive)) {
          workshop.allocate(
            _attributeCycle[_allocated++ % _attributeCycle.length],
          );
        }
        if (sim.night) {
          if (policy != _Policy.passive) {
            if (tick % 90 == 0) _repair();
            _fight();
          }
        } else {
          _travel();
          if (tick % 30 == 0) _economy();
        }
      }
      if (sim.choices.isNotEmpty) continue;
      final collecting = sim.gathering;
      // Measure passive production on frames with no gathering or combat.
      final factoryFrame = !sim.night && !sim.moving && sim.units.isEmpty;
      final loot = workshop.value('loot');
      sim.step(1 / 30);
      workshop.tick();
      final health = sim.hp / sim.maxHp, altar = sim.altarHp / sim.altarMax;
      if (health < lowestHealth) lowestHealth = health;
      if (altar < lowestAltar) lowestAltar = altar;
      if (collecting && !sim.gathering) harvests++;
      if (factoryFrame) _production += workshop.value('loot') - loot;
      if (!sim.hp.isFinite ||
          !sim.altarHp.isFinite ||
          sim.resources.values.any((v) => v < 0)) {
        throw StateError(
          'Estado inválido en ${sim.difficulty}, día ${sim.day}',
        );
      }
    }
    return {
      'dificultad': sim.difficulty,
      'resultado': sim.over
          ? 'derrota'
          : sim.nightsSurvived >= limit
          ? 'objetivo alcanzado'
          : 'presupuesto agotado',
      'nochesSuperadas': sim.nightsSurvived,
      'segundosSimulados': sim.elapsed.round(),
      'nivel': sim.level,
      'bajas': sim.kills,
      'bajasPorNocheCompleta': _killsPerNight,
      'jefesEncontrados': _faced.toList(),
      'jefesDerrotados': sim.bosses,
      'muertes': sim.deaths,
      'muertesEvitadasPorSacrificio': _sacrificeNights.length,
      'caidasDelHeroe': sim.deaths + _sacrificeNights.length,
      'nochesDeSacrificio': _sacrificeNights,
      'sacrificiosDuranteJefe': _sacrificesDuringBoss,
      if (_archersOnDayFive != null)
        'torresArquerosNivel5AlAmanecer5': _archersOnDayFive!,
      'minimoVidaPorcentaje': (lowestHealth * 100).round(),
      'minimoAltarPorcentaje': (lowestAltar * 100).round(),
      'saludAltar': sim.altarHp.round(),
      'saludMaximaAltar': sim.altarMax.round(),
      'construcciones': sim.built,
      'mejorasTorres': upgrades,
      'reparaciones': repairs,
      'recolecciones': harvests,
      'produccionEnReposo': _production,
      'elecciones': choices,
      'ataquesManuales': attacks,
      'arma': sim.extra['weapon'] ?? 'Puños',
      'compañeros': sim.pets.length,
      'habilidadesUsadas': casts,
      'almacen': sim.resources,
    };
  }
}

void main(List<String> args) {
  final seed = args.isEmpty ? 240425 : int.parse(args[0]);
  final nights = args.length < 2 ? 10 : int.parse(args[1]);
  RangeError.checkValueInInterval(nights, 1, 100);
  final modes = args.length > 2 ? [args[2]] : _modes;
  if (!_modes.contains(modes.first))
    throw ArgumentError('Modo no válido. Elige entre ${_modes.join(", ")}.');
  final policy = args.length > 3
      ? _Policy.values.byName(args[3])
      : _Policy.active;
  final runs = [
    for (final mode in modes) _Player(seed, mode, policy).run(nights),
  ];
  stdout.writeln(
    const JsonEncoder.withIndent('  ').convert({
      'semilla': seed,
      'objetivoNoches': nights,
      'estrategia': policy.name,
      'partidas': runs,
    }),
  );
  if (runs.any((r) => r['resultado'] == 'presupuesto agotado')) exitCode = 1;
}
