part of 'simulation.dart';

extension Combat on Simulation {
  Unit? _nearest(
    double cx,
    double cy,
    double radius, {
    bool groundOnly = false,
    Unit? except,
  }) {
    Unit? best;
    double limit = radius * radius;
    for (final u in _enemies.around(cx, cy, radius)) {
      if (u == except || u.hp <= 0 || groundOnly && u.flying) continue;
      final d = dist2(cx, cy, u.x, u.y);
      if (d <= limit) {
        best = u;
        limit = d;
      }
    }
    return best;
  }

  void _blast(
    double cx,
    double cy,
    double radius,
    double damage,
    String element, {
    bool personal = false,
    bool groundOnly = false,
  }) {
    for (final u in _enemies.around(cx, cy, radius)) {
      if (groundOnly && u.flying || dist2(cx, cy, u.x, u.y) > radius * radius)
        continue;
      _hit(u, damage, personal: personal, element: element);
    }
  }

  void _hit(
    Unit u,
    double damage, {
    bool personal = false,
    String element = 'hit',
  }) {
    if (u.hp <= 0 || u.friendly) return;
    final resistance = switch ((u.type, element)) {
      ('golem', 'poison') ||
      ('golem', 'arrow') ||
      ('hades', 'fire') ||
      ('warlock', 'void') => .52,
      ('hydra', 'fire') ||
      ('skeleton', 'divine') ||
      ('harpy', 'divine') ||
      ('golem', 'ice') ||
      ('healer', 'void') => 1.55,
      _ => 1.0,
    };
    // A charged strike exposes a boss's core to direct attacks.
    final value =
        damage * resistance * (u.boss && u.wind > 0 && personal ? 2.1 : 1);
    final taken = math.min(value, u.hp);
    u.hp -= taken;
    if (element == 'poison') u.poison = 4;
    if (element == 'ice') u.slow = 3;
    if (personal) {
      final leech = math.min(
        .24,
        .04 * _power('Drenaje') + math.max(0, -affinity) * .0006,
      );
      if (leech > 0 && hp > 0) hp = math.min(maxHp, hp + taken * leech);
      ultimate = math.min(100, ultimate + taken * .086 + (u.hp <= 0 ? 6 : 0));
    }
    if (u.hp > 0) return;
    kills++;
    if (u.order == 'Desafío') {
      notifyAction('Vínculo disponible', NoticeAction.companions);
    }
    if (night && !inDungeon) _nightKills++;
    // Automatic defences give some income, but fighting in person pays more.
    if (u.boss) {
      gain('gold', 28);
    } else if (_roll(100) < (personal ? 50 : 25)) {
      gain('gold', 1);
    }
    if (_roll(100) < 3 + math.min(12, _mod('luck'))) gain('herb', 1);
    if (u.boss) {
      bosses++;
      if (u.type == 'abyss')
        extra['abyssKills'] = (extra['abyssKills'] ?? 0) + 1;
      gain('crystal', 6);
      gain('divine', 2);
      gain('void', 2);
      _announceBoss(u, '${u.title} ha caído', defeated: true);
    }
    gainXp(
      u.boss
          ? 36
          : personal
          ? 5
          : 2,
    );
  }

  double get attackRange => math.max(1.75, _mod('range'));
  double get attackInterval => .5 / (1 + _mod('haste') * .01);
  double get attackCooldown => _heroCooldown > 1e-9 ? _heroCooldown : 0;
  double get attackProgress =>
      (1 - attackCooldown / attackInterval).clamp(0, 1);

  /// The HUD, world marker and actual strike must agree, including a tie.
  /// Read the latest positions without rebuilding the spatial index in render.
  Unit? get attackTarget {
    if (_locked || showingBoss || hp <= 0 || altarHp <= 0) return null;
    final reach = attackRange;
    var best = reach * reach;
    Unit? target;
    for (final u in units) {
      if (u.friendly || u.hp <= 0) continue;
      final dx = x - u.x;
      if (dx.abs() > reach) continue;
      final dy = y - u.y;
      final distance = dx * dx + dy * dy;
      if (distance <= best && (target == null || distance < best)) {
        target = u;
        best = distance;
      }
    }
    return target;
  }

  /// One input produces at most one basic attack. Missing gives immediate
  /// feedback and costs time, but never consumes durability or rolls loot.
  bool attack() {
    if (_locked ||
        showingBoss ||
        hp <= 0 ||
        altarHp <= 0 ||
        attackCooldown > 0) {
      return false;
    }
    final reach = attackRange;
    final u = attackTarget;
    if (u != null) _face(u.x - x, u.y - y);
    final weapon = extra['weapon'] as String? ?? 'Puños';
    final element = switch (weapon) {
      'Bastón' => 'fire',
      'Poder divino' => 'divine',
      'Hoja corrupta' => 'void',
      _ => reach > 2.8 ? 'arrow' : 'hit',
    };
    if (_heroCooldown < -.8 || u == null) _combo = 0;
    final combo = u == null ? 0 : _combo + 1;
    _combo = combo % 3;
    final critical = u != null && _roll(100) < math.min(85, 8 + _mod('crit'));
    _heroCooldown = attackInterval;
    shots.add(
      HeroStrike(
        element,
        x,
        y,
        u?.x ?? x + reach * facingX,
        u?.y ?? y + reach * facingY,
        seconds: math.min(.30, _heroCooldown),
        weapon: weapon,
        combo: combo,
        critical: critical,
      ),
    );
    if (u == null) return true;
    // Secondary effects query the spatial index between simulation ticks.
    if (weapon == 'Martillo' || weapon == 'Lanza' || _power('Abismo') > 0) {
      _reindex();
    }
    final behind = (x - u.x) * u.dirX + (y - u.y) * u.dirY < -.3;
    final amount =
        (20 + _mod('bonusDamage') + 3 * _power('Furia') + (level - 1) * .7) *
        (critical ? 1.85 : 1) *
        (behind ? 1.3 : 1) *
        (combo == 3 ? 1.45 : 1);
    extra['hits'] = (extra['hits'] ?? 0) + 1;
    if (weapon == 'Martillo') {
      _blast(u.x, u.y, 1.9, amount, 'hit', personal: true);
    } else {
      _hit(u, amount, personal: true, element: element);
    }
    if (weapon == 'Lanza') {
      final dx = u.x - x, dy = u.y - y;
      final length = math.max(.01, distance(x, y, u.x, u.y));
      for (final other in _enemies.around(x, y, reach)) {
        if (other == u ||
            other.hp <= 0 ||
            dist2(x, y, other.x, other.y) > reach * reach)
          continue;
        final ox = other.x - x, oy = other.y - y;
        if ((dx * oy - dy * ox).abs() / length < .54 && ox * dx + oy * dy > 0) {
          _hit(other, amount * .7, personal: true);
        }
      }
    }
    if (_power('Abismo') > 0) {
      final other = _nearest(u.x, u.y, 2, except: u);
      if (other != null) {
        shots.add(Shot('void', u.x, u.y, other.x, other.y));
        _hit(
          other,
          amount * (.35 + .13 * _power('Abismo')),
          personal: true,
          element: 'void',
        );
      }
    }
    return true;
  }

  void cast(int index) {
    if (_locked ||
        index < 0 ||
        index >= abilities.length ||
        cooldowns[index] > 0)
      return;
    const costs = [18, 28, 35, 0];
    if (index == 3 && ultimate < 100) {
      message = 'Carga Tempestad con ataques y bajas directas.';
      return;
    }
    if (energy < costs[index]) {
      message = 'Falta energía.';
      return;
    }
    _reindex();
    final u = _nearest(
      x,
      y,
      index == 0
          ? 3.25
          : index == 1
          ? 8
          : 10,
    );
    if (index != 2 && u == null) {
      message = 'No hay enemigos al alcance.';
      return;
    }
    if (index == 2 && hp >= maxHp) {
      message = 'Tu vida ya está al máximo.';
      return;
    }
    final bonus = _mod('magic') + level * 2.0;
    energy -= costs[index];
    cooldowns[index] = const [3.6, 6.0, 14.0, 2.0][index];
    switch (index) {
      case 0:
        for (final target in _enemies.around(x, y, 3.25)) {
          if (dist2(x, y, target.x, target.y) > 3.25 * 3.25) continue;
          shots.add(Shot.fromHero('hit', x, y, target.x, target.y));
          _hit(target, 42 + _mod('bonusDamage') * 1.5 + bonus, personal: true);
        }
      case 1:
        final dmg = (69 + bonus * 1.4) * (1 + .25 * _power('Centella'));
        shots.add(Shot.fromHero('divine', x, y, u!.x, u.y, .4));
        _blast(u.x, u.y, 1.8, dmg, 'divine', personal: true);
      case 2:
        hp = math.min(maxHp, hp + maxHp * .35 + bonus + 12 * _power('Aurora'));
        shots.add(Shot('heal', x, y, x, y, .6));
      case 3:
        final element = affinity < 0 ? 'void' : 'divine';
        final dmg = (150 + bonus * 3) * (1 + affinity.abs() / 130);
        for (final target in _enemies.around(x, y, 10)) {
          if (dist2(x, y, target.x, target.y) > 100) continue;
          shots.add(Shot.fromHero(element, x, y, target.x, target.y, .6));
          _hit(target, dmg, personal: true, element: element);
        }
        ultimate = 0;
    }
  }

  void potion() {
    if (_locked || hp >= maxHp) return;
    if (!_pay({'herb': 2})) return;
    hp = math.min(maxHp, hp + maxHp * .32);
    shots.add(Shot('heal', x, y, x, y, .35));
    message = 'Poción de hierbas · vida restaurada.';
  }

  void block() {
    if (_locked || _guardCooldown > 0) return;
    guard = 1.3;
    _guardCooldown = 2.2;
  }

  void _harmHero(Unit? u, double amount) {
    if (respawn > 0 || hp <= 0 || _invulnerable > 0) return;
    if (guard > 1.04 && u != null) {
      shots.add(Shot('divine', x, y, u.x, u.y));
      _hit(u, amount * 2 + 22, personal: true, element: 'divine');
      message = '¡Contraataque perfecto!';
      return;
    }
    final defense = _mod('armor') + _power('Égida') * 1.5;
    hp -= math.max(1, amount - defense) * (guard > 0 ? .24 : 1);
    if (hp > 0) return;
    hp = 0;
    _halt();
    if (_skills.isEmpty) {
      _die();
      return;
    }
    if (_prompt == 'skill') _pendingLevels++;
    _prompt = 'death';
    choiceTitle = 'El precio de la vida';
    choices = [
      'Perder ${_skills.last} y resistir',
      'Resucitar en el altar en 6 s',
    ];
  }

  void _die() {
    deaths++;
    hp = 0;
    _halt();
    respawn = 6;
    mounted = false;
    _combo = 0;
    if (!inDungeon) _placeAtBase();
    message = 'La llama reconstruye tu cuerpo…';
  }

  void _harmStructure(Structure target, Unit u, double amount) {
    if (inDungeon || target.hp <= 0) return;
    if (target == _altar) {
      final bonus = _power('Halo') * .09 + math.max(0, affinity) * .002;
      target.hp -= amount / ((1 + bonus) * (_protection > 0 ? 4 : 1));
      if (!_emergencyUsed && target.hp > 0 && target.hp < altarMax * .10) {
        _emergencyUsed = true;
        _protection = 8;
        shots.add(Shot('divine', 0, 0, 0, 0, .8));
        _blast(0, 0, 5.5, 85 + day * 3.0, 'divine');
        message = 'Última llama · protección durante 8 s.';
      }
    } else {
      final oldWeight = (target.hp / 36).ceil();
      target.hp -= amount;
      if (oldWeight != (target.hp / 36).ceil()) _fieldDirty = true;
      if (target.type == 'wall' && target.level >= 2) _hit(u, amount * .28);
    }
    if (target.hp <= 0) _fieldDirty = true;
  }

  double _damage(Unit u) {
    final weight = switch (u.type) {
      'runner' => .66,
      'ram' => 1.55,
      'golem' => 1.35,
      'warlock' => 1.25,
      'bomber' => 4.0,
      _ => u.boss ? 2.1 : 1.0,
    };
    return (7.2 + u.rank * .92) * weight * _danger * (u.enraged ? 1.4 : 1);
  }

  void _areaStrike(Unit u, double cx, double cy, double radius, double damage) {
    final r2 = radius * radius;
    shots.add(Shot.fromUnit('fire', u, cx, cy, .5));
    if (dist2(x, y, cx, cy) <= r2) _harmHero(u, damage);
    for (final p in _allies) {
      if (dist2(p.x, p.y, cx, cy) <= r2) p.hp -= damage;
    }
    if (!inDungeon) {
      for (final s in structures) {
        if (dist2(s.x, s.y, cx, cy) <= r2) _harmStructure(s, u, damage * 1.4);
      }
    }
  }

  void _approach(Unit u, double tx, double ty, double step) {
    final d = distance(u.x, u.y, tx, ty);
    if (d <= .002) return;
    u.dirX = (tx - u.x) / d;
    u.dirY = (ty - u.y) / d;
    u.x += u.dirX * math.min(step, d);
    u.y += u.dirY * math.min(step, d);
  }

  void _petTick(Unit p, double dt) {
    if (p.hp <= 0) return;
    p.cd -= dt;
    final defend = !inDungeon && (!p.active || p.order == 'Defender');
    final stay = p.active && p.order == 'Permanecer';
    final tx = defend ? 0.0 : x, ty = defend ? 0.0 : y;
    final range = p.type == 'eagle' || p.type == 'phoenix' ? 4.5 : 1.28;
    final seek = stay
        ? range
        : p.order == 'Atacar'
        ? 9.0
        : defend
        ? 6.0
        : 3.8;
    final u = _nearest(p.x, p.y, seek);
    if (u != null && (stay || dist2(tx, ty, u.x, u.y) < 121)) {
      if (dist2(p.x, p.y, u.x, u.y) > range * range) {
        _approach(p, u.x, u.y, dt * 3.6);
      } else if (p.cd <= 0) {
        p.cd = p.type == 'wolf' ? .64 : 1;
        final element = p.type == 'phoenix'
            ? 'fire'
            : affinity.abs() < 50
            ? 'hit'
            : affinity < 0
            ? 'void'
            : 'divine';
        shots.add(Shot(element, p.x, p.y, u.x, u.y));
        _hit(
          u,
          (14 + level * 1.4) *
              (1 + _power('Manada') * .25 + affinity.abs() / 230),
          element: element,
        );
      }
    } else {
      if (!stay && dist2(tx, ty, p.x, p.y) > 1.6)
        _approach(p, tx, ty, dt * (mounted ? 6.6 : 4.4));
      if (!inDungeon && dist2(p.x, p.y, 0, 0) < 9)
        p.hp = math.min(p.maxHp, p.hp + dt * 1.1);
    }
  }
}
