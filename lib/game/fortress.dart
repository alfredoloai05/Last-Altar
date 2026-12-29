part of 'simulation.dart';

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
};
const _output = {
  'sawmill': 'wood',
  'quarry': 'stone',
  'mine': 'iron',
  'garden': 'herb',
  'prism': 'crystal',
};

extension Fortress on Simulation {
  Map<String, int> _quote(Map<String, int> recipe, double rate) {
    final saving =
        1 / (1 + .08 * _power('Artesano') + _mod('engineering') * .003);
    return recipe.map((k, v) => MapEntry(k, (v * rate * saving).ceil()));
  }

  Map<String, int> cost(String type) => _quote(_materials[type] ?? {}, 1);
  Map<String, int> upgradeCost(Structure s) => s == _altar
      ? _quote({'stone': 28, 'iron': 6, 'crystal': 2}, s.level.toDouble())
      : _quote(_materials[s.type] ?? {}, .5 + s.level * .32);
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
        !_blocked(cell) &&
        !_buildings.containsKey(cell) &&
        feature(tx, ty).isEmpty &&
        !portals.contains(cell) &&
        (x.round(), y.round()) != cell;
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
      ..hp = s.hp
      ..level = s.level
      ..blessing = s.blessing
      ..cd = s.cd
      ..wear = s.wear;
    structures[structures.indexOf(s)] = next;
    _buildings.remove((s.x, s.y));
    _buildings[(tx, ty)] = next;
    _fieldDirty = true;
    message = 'Estructura reubicada.';
    return true;
  }

  bool build(String type, int tx, int ty) {
    if (_locked || inDungeon || !_materials.containsKey(type)) return false;
    if (type == 'prism' && day < 3) {
      message = 'El prisma se descubre al amanecer del día 3.';
      return false;
    }
    final current = (tx, ty);
    if (!_siteAvailable(tx, ty)) {
      message = 'Elige un terreno libre y explorado.';
      return false;
    }
    if (!_pay(cost(type))) return false;
    final hp = switch (type) {
      'wall' => 260.0,
      'gate' => 220.0,
      'spikes' || 'bomb' || 'gas' || 'frost' => 60.0,
      'catapult' => 180.0,
      _ => 140.0,
    };
    final s = Structure(type, tx, ty, hp);
    structures.add(s);
    _buildings[current] = s;
    _fieldDirty = true;
    built++;
    message = 'Construcción terminada.';
    gainXp(s.trap || type == 'wall' ? 2 : 8);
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
    shots.add(Shot('heal', x, y, s.x.toDouble(), s.y.toDouble()));
    message = 'Reparación completada.';
  }

  void _remove(Structure s) {
    structures.remove(s);
    _buildings.remove((s.x, s.y));
    _fieldDirty = true;
  }

  void dismantle(Structure s) {
    if (!_modifiable(s) || s == _altar) return;
    for (final e in cost(s.type).entries) {
      gain(e.key, (e.value * .75 * (s.hp / s.maxHp)).floor());
    }
    _remove(s);
    message = 'Parte de los materiales vuelve al almacén.';
  }

  void fuse(Structure s) {
    if (!_modifiable(s) || !s.tower) return;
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
          _remove(v);
          _promote(s);
          return;
        }
      }
    }
    if (s.blessing == 'Quimera') {
      message = 'Fusión legendaria completada.';
      return;
    }
    final others = <String, Structure>{};
    for (final v in near) {
      if (v.type != s.type) others.putIfAbsent(v.type, () => v);
    }
    final oldBlessing = s.blessing;
    if (others.length >= 2) {
      for (final v in others.values.take(2)) {
        _remove(v);
      }
      s.blessing = 'Quimera';
    } else if (others.isNotEmpty && s.blessing.isEmpty) {
      final other = others.values.first;
      final pair = {s.type, other.type};
      if (pair.containsAll({'archer', 'poison'})) {
        s.blessing = 'Colmillo';
      } else if (pair.containsAll({'divine', 'void'})) {
        s.blessing = 'Eclipse';
      } else if (pair.containsAll({'catapult', 'void'})) {
        s.blessing = 'Meteorito';
      }
      if (s.blessing.isNotEmpty) _remove(other);
    }
    if (oldBlessing == s.blessing) {
      message = 'Acerca una torre igual del mismo nivel o dos distintas.';
      return;
    }
    s.hp = s.maxHp *= 1.5;
    message = 'Fusión descubierta · ${s.blessing}';
    gainXp(16);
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
    final power = 1 + _power('Bastión') * .15 + _mod('engineering') * .01;
    for (final s in structures) {
      if (s == _altar || s.hp <= 0) continue;
      if (s.factory) {
        if (night || s.wear >= 1) continue;
        s.cd -= dt;
        if (s.cd <= 0) {
          s.cd = s.type == 'prism' ? 42 : 12;
          // Bronze bearings and the heliostat improve all existing buildings.
          if (day >= 6) s.cd /= 1.15;
          final base = s.type == 'prism'
              ? 1
              : s.type == 'sawmill'
              ? 5
              : s.type == 'quarry'
              ? 4
              : 2;
          gain(
            _output[s.type]!,
            ((base + s.level - 1) * (1 + .01 * _mod('engineering'))).round(),
          );
          s.wear += day >= 11 ? .015 : .025;
          if (s.wear >= 1) message = 'Producción detenida. Repara el edificio.';
        }
        continue;
      }
      s.cd -= dt;
      if (s.cd > 0 || !(s.tower || s.trap)) continue;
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
              ? 38.0
              : toxic
              ? 9.0
              : drain
              ? 20.0
              : 15.0) *
          power *
          (1 + (s.level - 1) * .62) *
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
          : .76;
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
