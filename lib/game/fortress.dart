part of 'simulation.dart';

final buildingNames = Map<String, String>.unmodifiable({
  'altar': 'Último altar',
  'archer': 'Arqueros',
  'catapult': 'Catapulta',
  'divine': 'Divina',
  'void': 'Vacío',
  'poison': 'Venenosa',
  'wall': 'Muralla',
  'gate': 'Puerta',
  'spikes': 'Pinchos',
  'bomb': 'Explosivos',
  'frost': 'Escarcha',
  'gas': 'Gas',
  ...workplaces,
  'house': villagePlans['house']!.title,
});

const _materials = <String, Map<String, int>>{
  'archer': {'wood': 24, 'stone': 9},
  'catapult': {'wood': 28, 'stone': 22, 'iron': 6},
  'divine': {'stone': 28, 'crystal': 5, 'divine': 1},
  'void': {'stone': 24, 'iron': 5, 'void': 1},
  'poison': {'wood': 20, 'stone': 14, 'herb': 3},
  'gate': {'wood': 8, 'iron': 1},
  'wall': {'wood': 4, 'stone': 3},
  'spikes': {'wood': 5, 'iron': 1},
  'bomb': {'stone': 7, 'iron': 2},
  'gas': {'herb': 2, 'wood': 5},
  'frost': {'stone': 5, 'crystal': 1},
  'sawmill': {'wood': 20, 'stone': 12},
  'quarry': {'wood': 24, 'stone': 10},
  'mine': {'wood': 28, 'stone': 18, 'iron': 3},
  'garden': {'wood': 18, 'herb': 2},
  'prism': {'stone': 36, 'iron': 12, 'divine': 1},
  'house': {'wood': 16, 'stone': 8},
  'farm': {'wood': 18, 'stone': 6, 'herb': 3},
  'clinic': {'wood': 24, 'stone': 16, 'herb': 5},
  'forge': {'wood': 20, 'stone': 25, 'iron': 6},
  'tavern': {'wood': 30, 'stone': 12, 'gold': 12},
  'barracks': {'wood': 32, 'stone': 22, 'iron': 8},
};
const _output = {
  'sawmill': 'wood',
  'quarry': 'stone',
  'mine': 'iron',
  'garden': 'herb',
  'prism': 'crystal',
};

/// New ranks become available at dawn, after the preceding milestone night.
/// Shared by construction and the forge. Rank 0 is always available.
int reinforcementDay(int rank) => switch (rank) {
  <= 0 => 1,
  1 => 3,
  2 => 6,
  _ => 11 + 10 * (rank - 3),
};

typedef FusionPlan = ({int day, List<Structure> consume, String blessing});

extension Fortress on Simulation {
  Map<String, int> _quote(Map<String, int> recipe, double rate) {
    final saving = math.max(
      .55,
      1 / (1 + .08 * _power('Artesano') + _mod('engineering') * .003),
    );
    return recipe.map((k, v) => MapEntry(k, (v * rate * saving).ceil()));
  }

  Map<String, int> cost(String type) {
    final recipe = _materials[type] ?? const <String, int>{};
    // Repeating the same design needs more timber and masonry. The first
    // copy of a different tower remains affordable. No surcharge on walls.
    final copies = structures
        .where(
          (s) =>
              s.type == type &&
              (s.tower || s.factory || villagePlans.containsKey(type)),
        )
        .length;
    if (copies == 0) return _quote(recipe, 1);
    return _quote({
      for (final e in recipe.entries)
        e.key: e.key == 'wood' || e.key == 'stone'
            ? (e.value * (1 + .25 * copies)).ceil()
            : e.value,
    }, 1);
  }

  int upgradeDay(Structure s) {
    final basic = s.trap || s.type == 'wall' || s.type == 'gate';
    return reinforcementDay(basic ? s.level - 1 : s.level);
  }

  Map<String, int> upgradeCost(Structure s) {
    if (s == _altar) {
      return _quote({'stone': 32, 'iron': 8, 'crystal': 3}, s.level.toDouble());
    }
    final recipe = _materials[s.type] ?? const <String, int>{};
    if (!s.tower && !s.factory) return _quote(recipe, .5 + s.level * .32);
    return _quote({
      ...recipe,
      'iron': (recipe['iron'] ?? 0) + 4,
    }, .75 + .45 * s.level);
  }

  Map<String, int> repairCost(Structure s) {
    final fraction = math.max(s.wear, 1 - s.hp / s.maxHp);
    if (fraction <= 0) return {};
    return _quote(
      s == _altar ? {'stone': 26, 'crystal': 5} : {'wood': 10, 'stone': 6},
      fraction * (1 + .15 * (s.level - 1)),
    );
  }

  bool _siteAvailable(int tx, int ty) {
    final cell = (tx, ty);
    return revealed(tx, ty) &&
        _siteHazard(tx, ty) == null &&
        !_blocked(cell) &&
        !_occupiedByGuard(cell) &&
        !_buildings.containsKey(cell) &&
        _buildableGround(tx, ty) &&
        !portals.contains(cell) &&
        (x.round(), y.round()) != cell;
  }

  // Salvage is optional. A building covers rubble just as it did when the
  // rubble was scenery. Moving a free blueprint cannot harvest the map.
  bool _buildableGround(int tx, int ty) {
    final kind = feature(tx, ty);
    return kind.isEmpty || salvageStone.containsKey(kind);
  }

  bool canRelocate(Structure s, int tx, int ty) =>
      s.type != 'altar' &&
      _modifiable(s) &&
      _siteAvailable(tx, ty) &&
      !units.any((u) => u.hp > 0 && u.x.round() == tx && u.y.round() == ty);

  /// Revalidate at confirmation time: an enemy can occupy a previously free
  /// tile while the player is moving the preview. Preserve structure order,
  /// cooldowns and wear without issuing a refund or granting construction XP.
  bool relocate(Structure s, int tx, int ty) {
    if (!canRelocate(s, tx, ty)) {
      message = 'Elige un terreno libre y explorado.';
      return false;
    }
    final next = Structure(s.type, tx, ty, s.maxHp)
      ..worker = s.worker
      ..lastBatch = s.lastBatch
      ..hp = s.hp
      ..level = s.level
      ..blessing = s.blessing
      ..cd = s.cd
      ..wear = s.wear;
    if (s.type == 'gate') _guardPostLost(s);
    structures[structures.indexOf(s)] = next;
    _buildings.remove((s.x, s.y));
    _buildings[(tx, ty)] = next;
    _fieldDirty = true;
    message = 'Estructura reubicada.';
    return true;
  }

  /// Same validation for the preview and the actual placement. No spending
  /// or changes to the current notification while browsing the map.
  String? buildIssue(String type, int tx, int ty) {
    if (_locked || inDungeon || !_materials.containsKey(type))
      return 'Construcción no disponible.';
    final plan = villagePlans[type];
    if (plan != null && day < plan.day) {
      return '${plan.title} disponible el día ${plan.day}.';
    }
    if (type == 'prism' && day < 3) {
      return 'El prisma se descubre al amanecer del día 3.';
    }
    if (!revealed(tx, ty)) return 'Explora esta zona primero.';
    if (_siteHazard(tx, ty) case final danger?) return danger;
    if (!_siteAvailable(tx, ty)) return 'Elige un terreno libre y explorado.';
    if (!cost(type).entries.every((e) => (resources[e.key] ?? 0) >= e.value)) {
      return 'Faltan materiales para esta acción.';
    }
    return null;
  }

  bool build(String type, int tx, int ty) {
    if (_locked || inDungeon || !_materials.containsKey(type)) return false;
    final issue = buildIssue(type, tx, ty);
    if (issue != null) {
      message = issue;
      return false;
    }
    final plan = villagePlans[type];
    final current = (tx, ty);
    if (!_pay(cost(type))) return false;
    final hp = switch (type) {
      'wall' => 260.0,
      'gate' => 220.0,
      'spikes' || 'bomb' || 'gas' || 'frost' => 60.0,
      'catapult' => 180.0,
      _ => 140.0,
    };
    final s = Structure(type, tx, ty, hp);
    // Placement or relocation must never grant an instant production batch.
    if (s.factory) s.cd = _productionPeriod(s);
    structures.add(s);
    _buildings[current] = s;
    _fieldDirty = true;
    built++;
    if (s.defensive) extra['prepDefense'] = true;
    if (plan != null) {
      notifyAction('${plan.title} · ${plan.benefit}', NoticeAction.settlement);
    } else {
      message = 'Construcción terminada.';
    }
    gainXp(s.trap || type == 'wall' || type == 'gate' ? 1 : 4);
    return true;
  }

  bool _modifiable(Structure s) =>
      !_locked && !inDungeon && s.hp > 0 && structures.contains(s);
  void upgrade(Structure s) {
    if (!_modifiable(s)) return;
    if (s.level >= (s == _altar ? 10 : 5)) {
      message = 'Nivel máximo alcanzado.';
      return;
    }
    final unlock = upgradeDay(s);
    if (day < unlock) {
      message = 'Mejora disponible al amanecer del día $unlock.';
      return;
    }
    if (_pay(upgradeCost(s))) _promote(s);
  }

  void _promote(Structure s) {
    s.level++;
    s.maxHp *= s == _altar ? 1.20 : 1.42;
    s.hp = s.maxHp;
    s.wear = 0;
    _fieldDirty = true;
    message = 'Mejora completada · nivel ${s.level}';
    gainXp(8);
  }

  void repair(Structure s) {
    if (!_modifiable(s)) return;
    final price = repairCost(s);
    if (price.isEmpty) {
      message = 'En perfecto estado.';
      return;
    }
    if (!_pay(price)) return;
    s.hp = s.maxHp;
    s.wear = 0;
    _fieldDirty = true;
    s.repairSerial++;
    message = 'Reparación completada.';
  }

  void _remove(Structure s) {
    _guardPostLost(s);
    structures.remove(s);
    _buildings.remove((s.x, s.y));
    _fieldDirty = true;
  }

  void dismantle(Structure s) {
    if (!_modifiable(s) || s == _altar) return;
    // The surcharge paid for repeated designs is not recoverable. In
    // particular, building extra copies cannot raise an earlier refund.
    for (final e in _quote(_materials[s.type] ?? {}, 1).entries) {
      gain(e.key, (e.value * .75 * (s.hp / s.maxHp)).floor());
    }
    _remove(s);
    message = 'Parte de los materiales vuelve al almacén.';
  }

  // Resolve the same recipe for the action label and for confirmation.
  // No ingredient is removed until the entire recipe has been validated.
  FusionPlan? fusionPlan(Structure s) {
    if (!s.tower || !structures.contains(s) || s.hp <= 0) return null;
    final near =
        structures
            .where(
              (v) =>
                  v != s &&
                  v.tower &&
                  v.hp > 0 &&
                  dist2(s.x, s.y, v.x, v.y) <= 25,
            )
            .toList()
          ..sort(
            (a, b) =>
                dist2(s.x, s.y, a.x, a.y).compareTo(dist2(s.x, s.y, b.x, b.y)),
          );
    if (s.level < 5) {
      for (final v in near) {
        if (v.type == s.type && v.level == s.level) {
          return (day: upgradeDay(s), consume: [v], blessing: '');
        }
      }
    }
    if (s.blessing == 'Quimera') return null;
    final others = <String, Structure>{};
    for (final v in near) {
      if (v.type != s.type) others.putIfAbsent(v.type, () => v);
    }
    if (others.length >= 2) {
      return (
        day: reinforcementDay(3),
        consume: others.values.take(2).toList(),
        blessing: 'Quimera',
      );
    }
    if (others.isEmpty || s.blessing.isNotEmpty) return null;
    final other = others.values.first;
    final pair = {s.type, other.type};
    final blessing = switch (pair) {
      _ when pair.containsAll({'archer', 'poison'}) => 'Colmillo',
      _ when pair.containsAll({'divine', 'void'}) => 'Eclipse',
      _ when pair.containsAll({'catapult', 'void'}) => 'Meteorito',
      _ => '',
    };
    if (blessing.isEmpty) return null;
    return (day: reinforcementDay(2), consume: [other], blessing: blessing);
  }

  int fusionDay(Structure s) => fusionPlan(s)?.day ?? reinforcementDay(1);

  void fuse(Structure s) {
    if (!_modifiable(s) || !s.tower) return;
    final recipe = fusionPlan(s);
    final unlock = recipe?.day ?? reinforcementDay(1);
    if (day < unlock) {
      message = 'Fusión disponible al amanecer del día $unlock.';
      return;
    }
    if (recipe == null) {
      message = 'Acerca una torre igual del mismo nivel o dos distintas.';
      return;
    }
    for (final v in recipe.consume) {
      _remove(v);
    }
    if (recipe.blessing.isEmpty) {
      _promote(s);
      return;
    }
    s.blessing = recipe.blessing;
    s.hp = s.maxHp *= 1.5;
    message = 'Fusión descubierta · ${s.blessing}';
    gainXp(16);
  }

  double _productionPeriod(Structure s) {
    final seconds = switch (s.type) {
      'farm' => 60.0,
      'prism' => 60.0,
      'mine' || 'garden' => 30.0,
      _ => 24.0,
    };
    return day >= 6 ? seconds / 1.15 : seconds;
  }

  int _batchSize(Structure s) {
    if (s.type == 'farm') {
      return (pantrySpace - rations).clamp(0, s.level);
    }
    final base = switch (s.type) {
      'sawmill' => 3,
      'quarry' => 2,
      _ => 1,
    };
    final efficiency = 1 + math.min(.5, .005 * _mod('engineering'));
    return ((base + s.level - 1) * efficiency).round();
  }

  double get _factoryClock => (_workdaySeconds / dayLength) * flameProduction;
  double _factoryRate(Structure s, int skill) =>
      1 + _outputBonus(s, skill) / 100;

  double baseProductionCycle(Structure s) {
    assert(s.factory);
    return _productionPeriod(s) / _factoryClock;
  }

  /// Display seconds in the running day at 1×, without progressing the clock.
  /// A worker can be unavailable while the building still operates.
  ({
    String product,
    int amount,
    int bonus,
    double cycle,
    double remaining,
    String? pause,
  })
  production(Structure s, {Settler? preview}) {
    assert(s.factory);
    final skill = preview == null
        ? shift(s)
        : preview.specialties.contains(s.type)
        ? 2
        : 1;
    final rate = _factoryClock * _factoryRate(s, skill);
    final amount = _batchSize(s);
    final pause = switch (s) {
      _ when s.hp <= 0 || !structures.contains(s) => 'Edificio ausente',
      _ when s.wear >= 1 => 'Requiere reparación',
      _ when inDungeon => 'Exterior en pausa',
      _ when night => 'Se reanuda al amanecer',
      _ when amount == 0 => 'Despensa llena',
      _ => null,
    };
    return (
      product: s.type == 'farm' ? 'Raciones' : _labels[_output[s.type]]!,
      amount: amount,
      bonus: _outputBonus(s, skill),
      cycle: _productionPeriod(s) / rate,
      remaining: math.max(0.0, s.cd / rate),
      pause: pause,
    );
  }

  // Local production advances with simulation time even outside the viewport.
  void _towers(double dt) {
    if (_fieldDirty && units.isNotEmpty) {
      _field.rebuild((c) {
        final s = _buildings[c];
        if (s == null || s.trap) return 1;
        return 2 + (s.hp / 36).ceil();
      });
      _fieldDirty = false;
    }
    if (_buildings.length < 2) return;
    // Diminishing returns preserve late-game progression without allowing
    // infinitely many engineering points to trivialise every invasion.
    final bonus = _power('Bastión') * .12 + _mod('engineering') * .008;
    final power = 1 + bonus / (1 + bonus / 1.6);
    final capacity = extra['folk'] == null ? 0 : beds;
    // Keep the daily work budget on the old curve. Extra daylight is for
    // expeditions and planning, not a free multiplier on automated income.
    final workTime = dt * _factoryClock;
    for (final s in structures) {
      if (s == _altar || s.hp <= 0) continue;
      if (s.type == 'barracks') {
        _sentinel(s, dt, capacity);
        continue;
      }
      if (s.factory) {
        if (night || s.wear >= 1) continue;
        final speed = _factoryRate(s, shift(s, capacity: capacity));
        s.cd -= workTime * speed;
        if (s.cd <= 0) {
          s.cd = _productionPeriod(s);
          final amount = _batchSize(s);
          if (amount <= 0) continue;
          if (s.type == 'farm') {
            extra['rations'] = rations + amount;
          } else {
            gain(_output[s.type]!, amount);
          }
          s.lastBatch = (amount: amount, day: day);
          s.wear +=
              (day >= 11 ? .015 : .025) *
              (mastered('Ingeniero') ? .75 : 1) *
              (1 - cityWearReduction / 100);
          if (s.wear >= 1) message = 'Producción detenida. Repara el edificio.';
        }
        continue;
      }
      if (!(s.tower || s.trap)) continue;
      if (_inField('abyss', s.x, s.y)) continue;
      s.cd -= dt;
      if (s.cd > 0) continue;
      final sx = s.x.toDouble(), sy = s.y.toDouble();
      final legendary = s.blessing == 'Quimera';
      final healing =
          s.type == 'divine' || s.blessing == 'Eclipse' || legendary;
      if (healing) {
        Structure? target;
        for (final b in structures) {
          if (b.hp <= 0 || b.hp >= b.maxHp || dist2(sx, sy, b.x, b.y) > 30)
            continue;
          if (target == null || b.hp / b.maxHp < target.hp / target.maxHp)
            target = b;
        }
        if (target != null) {
          target.hp = math.min(
            target.maxHp,
            target.hp + (5 + s.level * 3) * power,
          );
          shots.add(
            Shot('heal', sx, sy, target.x.toDouble(), target.y.toDouble()),
          );
          s.cd = 1.5;
          if (!legendary && s.blessing.isEmpty) continue;
        }
      }
      if (units.isEmpty) continue;
      final range = s.trap
          ? .97
          : ((s.type == 'catapult' ? 7.5 : 5.0) + s.level * .35) *
                (nightEvent == 'Niebla' ? .76 : 1);
      final u = _nearest(
        sx,
        sy,
        range,
        groundOnly: s.trap || s.type == 'catapult' && !legendary,
      );
      if (u == null) {
        s.cd = .12;
        continue;
      }
      if (s.trap) {
        if (u.type == 'sapper') {
          s.cd = 14;
          continue;
        }
        _trigger(s, power);
        continue;
      }
      final heavy = s.type == 'catapult' || s.blessing == 'Meteorito';
      final toxic = s.type == 'poison' || s.blessing == 'Colmillo';
      final drain = s.type == 'void' || s.blessing == 'Eclipse';
      final amount =
          (heavy
              ? 32.0
              : toxic
              ? 8.0
              : drain
              ? 16.0
              : 12.0) *
          power *
          (1 + (s.level - 1) * .5) *
          (legendary
              ? 2.55
              : s.blessing.isEmpty
              ? 1
              : 1.55);
      final element = legendary
          ? 'divine'
          : heavy
          ? 'fire'
          : toxic
          ? 'poison'
          : drain
          ? 'void'
          : healing
          ? 'divine'
          : 'arrow';
      shots.add(Shot(element, sx, sy, u.x, u.y));
      if (heavy || toxic || legendary) {
        _blast(
          u.x,
          u.y,
          legendary ? 2.4 : 1.8,
          amount,
          element,
          groundOnly: heavy && !legendary,
        );
      } else {
        _hit(u, amount, element: element);
      }
      if (drain) s.hp = math.min(s.maxHp, s.hp + amount * .12);
      s.cd = heavy
          ? 2.4
          : toxic
          ? 1.35
          : drain
          ? 1.15
          : .9;
    }
  }

  void _trigger(Structure first, double power) {
    // Each trap enters cooldown before its neighbours, even in a closed ring.
    final queue = [first];
    final seen = {first};
    while (queue.isNotEmpty) {
      final s = queue.removeLast();
      final sx = s.x.toDouble(), sy = s.y.toDouble();
      final element = switch (s.type) {
        'bomb' => 'fire',
        'gas' => 'poison',
        'frost' => 'ice',
        _ => 'hit',
      };
      final dmg = switch (s.type) {
        'bomb' => 62.0,
        'spikes' => 34.0,
        _ => 16.0,
      };
      s.cd = s.type == 'bomb' ? 10 : 4;
      shots.add(Shot(element, sx, sy, sx, sy, .45));
      _blast(
        sx,
        sy,
        s.type == 'spikes' ? 1.25 : 2.2,
        dmg * power * s.level,
        element,
        groundOnly: true,
      );
      for (int i = -1; i <= 1; i++) {
        for (int j = -1; j <= 1; j++) {
          final near = _buildings[(s.x + i, s.y + j)];
          if (near != null &&
              near.trap &&
              near.cd <= .15 &&
              near.hp > 0 &&
              seen.add(near))
            queue.add(near);
        }
      }
    }
  }
}
