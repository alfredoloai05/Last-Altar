part of 'simulation.dart';

const _phaseNotices = {
  2: 'Fase II · Vigila el flanco',
  3: 'Furia · Esquiva los tres impactos',
};

extension Enemies on Simulation {
  bool _bossAction(Unit u, double dt) {
    final state = u.siege;
    if (state != null) {
      state.field = math.max(0, state.field - dt);
      state.opening = math.max(0, state.opening - dt);
    }
    // Retain crossed thresholds through a charge even if the hydra heals
    // before its next turn. The current telegraphed area remains unchanged.
    final threshold = u.hp <= u.maxHp * .25
        ? 3
        : u.hp <= u.maxHp * .6
        ? 2
        : 1;
    u.pendingPhase = math.max(u.pendingPhase, threshold);
    if (u.wind > 0) {
      u.wind -= dt;
      if (u.wind <= 0) {
        final damage = _damage(u);
        final before = hp;
        final nearby = respawn <= 0 && dist2(x, y, u.x, u.y) <= 64;
        final diverted = _groundThunder(u);
        if (!diverted) _areaStrike(u, u.tx, u.ty, 2, damage * 2.3);
        // A perfect counter can end the fight mid-pattern. A fallen hydra
        // must not heal itself or launch the remaining flank strikes.
        if (u.hp <= 0) return true;
        for (final (tx, ty) in u.flanks) {
          _areaStrike(u, tx, ty, 2, damage * 1.2);
          if (u.hp <= 0) return true;
        }
        switch (u.type) {
          case 'minotaur':
            u.x = u.tx;
            u.y = u.ty;
          case 'hydra':
            u.hp = math.min(u.maxHp, u.hp + u.maxHp * .045);
          case 'medusa':
            if (_invulnerable <= 0 && dist2(x, y, u.tx, u.ty) < 4) {
              energy = math.max(0, energy - 32);
            }
          case 'abyss':
            if (_invulnerable <= 0 && dist2(x, y, u.tx, u.ty) <= 4) {
              energy = math.max(0, energy - 22);
              ultimate = math.max(0, ultimate - 15);
            }
            _areaStrike(u, u.x, u.y, 2, damage);
          case 'titan':
            _areaStrike(u, u.x, u.y, 2, damage);
        }
        if (u.hp <= 0 || altarHp <= 0) return true;
        _resolveSiege(u, nearby && before == hp, diverted);
        u.special = u.enraged
            ? 2.6
            : u.phase == 2
            ? 3.9
            : 5;
      }
      return true;
    }
    final next = u.pendingPhase;
    if (next > u.phase) {
      u.phase = next;
      u.special = math.min(u.special, .85);
      if (noticeAction == null) message = _phaseNotices[next]!;
    }
    if (u.special > 0) return false;
    final heroInRange = respawn <= 0 && dist2(x, y, u.x, u.y) < 64;
    final towardHero =
        inDungeon || u.guardian || heroInRange && u.pattern.isEven;
    if (!towardHero && dist2(0, 0, u.x, u.y) > 49) return false;
    u.tx = towardHero ? x : 0;
    u.ty = towardHero ? y : 0;
    u.pattern++;
    u.wind = u.enraged
        ? .9
        : u.phase == 2
        ? 1.25
        : 1.5;
    u.state = 'charge';
    _prepareSiege(u);
    shots.add(Shot.fromUnit('warn', u, u.tx, u.ty, u.wind));
    return true;
  }

  bool _support(Unit u) {
    if (u.special > 0 || u.boss) return false;
    if (u.type == 'summoner') {
      if (u.pattern < 4 && units.length < 1000) {
        _spawn('skeleton', u.x, u.y, rank: math.max(1, u.rank ~/ 2));
        u.pattern++;
        u.special = 6;
        shots.add(Shot.fromUnit('void', u, u.x, u.y));
        return true;
      }
      return false;
    }
    if (u.type == 'healer') {
      Unit? target;
      for (final v in _enemies.around(u.x, u.y, 4.5)) {
        if (v == u ||
            v.hp <= 0 ||
            v.hp >= v.maxHp ||
            dist2(v.x, v.y, u.x, u.y) > 20.25)
          continue;
        if (target == null || v.hp / v.maxHp < target.hp / target.maxHp)
          target = v;
      }
      if (target != null) {
        target.hp = math.min(target.maxHp, target.hp + 11 + u.rank * 1.6);
        shots.add(Shot.fromUnit('heal', u, target.x, target.y));
        u.special = 2.5;
        u.state = 'heal';
        return true;
      }
      u.special = .6;
    }
    if (u.hp < u.maxHp * .25 &&
        u.type != 'bomber' &&
        u.type != 'healer' &&
        u.pattern == 0) {
      u.special = 1.2;
      for (final v in _enemies.around(u.x, u.y, 5)) {
        if (v.type != 'healer' || v.hp <= 0 || dist2(v.x, v.y, u.x, u.y) > 25)
          continue;
        u.pattern++;
        u.state = 'retreat';
        u.tx = v.x;
        u.ty = v.y;
        u.special = 1.7;
        return true;
      }
    }
    return false;
  }

  Structure _siegeTarget(Unit u) {
    Structure best = _altar;
    double limit = u.type == 'sapper' ? 64 : 36;
    for (final s in structures) {
      if (s.hp <= 0 || s == _altar) continue;
      if (u.type == 'sapper' && !s.factory) continue;
      if (u.type == 'ram' && (s.trap || s.factory)) continue;
      final score = dist2(s.x, s.y, u.x, u.y) * (.55 + .45 * s.hp / s.maxHp);
      if (score < limit) {
        best = s;
        limit = score;
      }
    }
    return best;
  }

  void _enemyTick(Unit u, double dt) {
    // A wild guardian protects its own region. Running away ends this
    // encounter and must never drag an optional boss into the fortress.
    if (u.guardian && (respawn > 0 || dist2(x, y, u.x, u.y) > 14 * 14)) {
      u.hp = 0;
      return;
    }
    u.cd -= dt;
    u.special -= dt;
    u.slow -= dt;
    if (u.traceLeft > 0) {
      u.traceLeft -= dt;
      if (u.traceLeft <= 0) u.trace = '';
    }
    if (u.poison > 0) {
      u.poison -= dt;
      _hit(u, dt * (4.5 + .5 * day));
      if (u.hp <= 0) return;
    }
    if (!u.boss && _resolveThreat(u, dt)) return;
    if (u.boss && _bossAction(u, dt) || _support(u)) return;
    final speed = switch (u.type) {
      'runner' => 2.15,
      'harpy' => 1.74,
      'golem' => .74,
      'ram' => .86,
      'sapper' || 'bomber' => 1.68,
      _ => 1.23,
    };
    final step =
        dt *
        speed *
        (u.slow > 0 ? .38 : 1) *
        (u.enraged || nightEvent == 'Frenesí' && !inDungeon ? 1.35 : 1);
    if (u.state == 'retreat' && u.special > 0) {
      _approach(u, u.tx, u.ty, step);
      return;
    }
    final reach = switch (u.type) {
      'archer' => 4.4,
      'warlock' => 3.8,
      'healer' || 'summoner' => 2.6,
      'hydra' || 'hades' || 'medusa' || 'poseidon' || 'zeus' => 3.1,
      _ => 1.12,
    };
    final ignoreHero =
        u.type == 'runner' || u.type == 'ram' || u.type == 'sapper';
    final siege = u.type == 'sapper' || u.type == 'ram';
    Structure? target = inDungeon
        ? null
        : siege
        ? _siegeTarget(u)
        : _altar;
    Unit? ally;
    final heroD = dist2(u.x, u.y, x, y);
    double aggro = ignoreHero ? 0 : math.max(reach * reach, 7.8);
    if (!inDungeon &&
        nightEvent == 'Cacería' &&
        (u.type == 'harpy' || u.type == 'archer')) {
      aggro = 121;
    }
    if (respawn <= 0 && (heroD <= aggro || inDungeon || u.guardian)) {
      target = null;
      aggro = heroD;
    }
    if (!ignoreHero || inDungeon) {
      for (final p in _allies) {
        if (p.hp <= 0) continue;
        final d = dist2(u.x, u.y, p.x, p.y);
        if (d < aggro) {
          target = null;
          ally = p;
          aggro = d;
        }
      }
    }
    // Soldiers intercept ordinary attackers only inside striking distance.
    // Siege units and runners keep their original objectives.
    final soldier = !ignoreHero && _deployed.isNotEmpty
        ? _defenderInReach(u, math.min(aggro, reach * reach))
        : null;
    if (soldier != null) {
      target = null;
      ally = null;
    }
    double tx =
        soldier?.duty.x ??
        soldier?.post.x.toDouble() ??
        target?.x.toDouble() ??
        ally?.x ??
        x;
    double ty =
        soldier?.duty.y ??
        soldier?.post.y.toDouble() ??
        target?.y.toDouble() ??
        ally?.y ??
        y;
    double d2 = dist2(u.x, u.y, tx, ty);
    if (!inDungeon && !u.flying) {
      if (target == _altar && d2 > reach * reach) {
        final next = _field.next((u.x.round(), u.y.round()));
        if (next != null) {
          tx = next.$1.toDouble();
          ty = next.$2.toDouble();
        }
      }
      // Ground units may deliberately breach a weaker or isolated defence.
      // Ranged enemies can fire over it once within attack range.
      if (reach < 2 || d2 > reach * reach) {
        final d = math.max(.01, distance(u.x, u.y, tx, ty));
        final ahead = (
          (u.x + (tx - u.x) / d * .63).round(),
          (u.y + (ty - u.y) / d * .63).round(),
        );
        final wall = _buildings[ahead];
        if (wall != null &&
            wall.hp > 0 &&
            wall != _altar &&
            wall != soldier?.post &&
            !wall.trap) {
          target = wall;
          ally = null;
          tx = wall.x.toDouble();
          ty = wall.y.toDouble();
          d2 = dist2(u.x, u.y, tx, ty);
        }
      }
    }
    if (d2 > reach * reach) {
      u.state = 'advance';
      _approach(u, tx, ty, step);
      return;
    }
    u.state = 'attack';
    if (u.cd > 0) return;
    if (!u.boss &&
        ally == null &&
        soldier == null &&
        _prepareThreat(u, target, tx, ty))
      return;
    u.cd = (u.enraged ? .7 : 1.15) * (reach > 2 ? 1.28 : 1);
    final damage = _damage(u);
    if (u.type == 'bomber') {
      _areaStrike(u, u.x, u.y, 1.8, damage);
      u.hp = 0;
      return;
    }
    if (shots.length < 300) {
      final element = u.type == 'warlock'
          ? 'void'
          : reach > 2
          ? 'arrow'
          : 'hit';
      shots.add(Shot.fromUnit(element, u, tx, ty));
    }
    if (target != null) {
      _harmStructure(target, u, damage * (siege && target != _altar ? 2.5 : 1));
    } else if (soldier != null) {
      _guardHurt(soldier, u, damage);
    } else if (ally != null) {
      _harmAlly(ally, u, damage);
      if (ally.hp <= 0) message = '${ally.title} ha caído en combate.';
    } else {
      _harmHero(u, damage);
      if (u.type == 'warlock' && _invulnerable <= 0) {
        energy = math.max(0, energy - 6);
      }
    }
  }
}
