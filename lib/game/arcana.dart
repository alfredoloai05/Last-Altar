part of 'simulation.dart';

extension Arcana on Simulation {
  double _left(String key) => math.max(0, _mod(key) - elapsed);
  double get brewDelay => _left('drinkUntil');
  double get brewRegen => _left('nectarUntil') > 0 ? maxHp * .04 : 0;
  double get arcaneMight => _left('furyUntil') > 0 ? 12 : 0;
  double get barrier => _left('amberUntil') > 0 ? _mod('ward') : 0;
  List<String> get effects => [
    if (brewRegen > 0) 'Néctar ${_left("nectarUntil").ceil()} s',
    if (arcaneMight > 0) 'Furia ${_left("furyUntil").ceil()} s',
    if (barrier > 0)
      'Escudo ${barrier.ceil()} · ${_left("amberUntil").ceil()} s',
    if (_left('styxUntil') > 0) 'Estigia ${_left("styxUntil").ceil()} s',
    if (_left('windUntil') > 0) 'Céfiro ${_left("windUntil").ceil()} s',
  ];
  void _clearBrews() {
    for (final name in ['nectar', 'fury', 'amber', 'styx', 'wind']) {
      extra.remove('${name}Until');
    }
    extra.remove('ward');
  }

  double _wardHit(double damage) {
    final shield = barrier;
    if (shield > 0) {
      extra['ward'] = math.max(0, shield - damage);
      damage = math.max(0, damage - shield);
      shots.add(Shot('divine', x, y, x, y, .24));
    }
    if (damage >= hp && _left('styxUntil') > 0) {
      extra.remove('styxUntil');
      hp = maxHp * .25;
      _invulnerable = 2;
      shots.add(Shot('void', x, y, x, y, .55));
      message = 'Estigia · Escapaste de la muerte';
      return 0;
    }
    return damage;
  }

  void drinkBrew() {
    if (_locked || showingBoss || brewDelay > 0) return;
    final i = brewSlot;
    if (i == 0) {
      if (hp >= maxHp) {
        message = 'Ya tienes toda la vida.';
        return;
      }
      if (!_pay(brews.first.price)) return;
      hp = math.min(maxHp, hp + maxHp * .32);
    } else {
      if (bottles(i) <= 0) {
        extra['flask'] = 0;
        return;
      }
      if ((i == nectarSlot && brewRegen > 0) ||
          (i == 3 && arcaneMight > 0) ||
          (i == 4 && barrier > 0) ||
          (i == 5 && _left('styxUntil') > 0) ||
          (i == 6 && !rooted && !disarmed && _left('windUntil') > 0)) {
        message = '$brewName ya está activa.';
        return;
      }
      if (i == 2 &&
          energy >= maxEnergy &&
          cooldowns.take(3).every((t) => t <= 0)) {
        message = 'Ya tienes energía y habilidades listas.';
        return;
      }
      switch (i) {
        case nectarSlot:
          hp = math.min(maxHp, hp + maxHp * .2);
          extra['nectarUntil'] = elapsed + 8;
        case 2:
          energy = math.min(maxEnergy, energy + 65);
          for (int j = 0; j < 3; j++) {
            cooldowns[j] = math.max(0, cooldowns[j] - 3);
          }
        case 3:
          extra['furyUntil'] = elapsed + 18;
        case 4:
          extra['ward'] = maxHp * .55;
          extra['amberUntil'] = elapsed + 25;
        case 5:
          extra['styxUntil'] = elapsed + 16;
        case 6:
          extra.remove('rootedUntil');
          extra.remove('disarmedUntil');
          extra['windUntil'] = elapsed + 12;
      }
      _increment('brew:$i', -1);
      if (bottles(i) == 0) extra['flask'] = 0;
    }
    extra['drinkUntil'] = elapsed + 2;
    _increment('drinks');
    shots.add(
      Shot(
        const ['heal', 'heal', 'ice', 'fire', 'divine', 'void', 'ice'][i],
        x,
        y,
        x,
        y,
        .5,
      ),
    );
    message = i > 0 && brewSlot == 0
        ? '${brews[i].name} · Vuelves a usar hierbas'
        : 'Has usado ${brews[i].name}';
  }

  double _onSigilStrike(Unit u, double damage) {
    switch (sigil) {
      case 'Invierno' || 'Áspid':
        final weapon = runeWeapon;
        if (weapon == null) break;
        final n = (weapon['runeHit'] as int? ?? 0) + 1;
        weapon['runeHit'] = n % 3;
        if (n % 3 == 0) {
          if (sigil == 'Invierno') {
            u.slow = 3;
          } else {
            u.poison = 4;
          }
          shots.add(
            Shot.fromHero(
              sigil == 'Invierno' ? 'ice' : 'poison',
              x,
              y,
              u.x,
              u.y,
              .27,
            ),
          );
        }
      case 'Conducto':
        if (_left('conduitUntil') == 0) {
          energy = math.min(maxEnergy, energy + 3);
          extra['conduitUntil'] = elapsed + 1;
        }
      case 'Yunque':
        if (u.slow > 0 || u.poison > 0) {
          u.slow = 0;
          u.poison = 0;
          shots.add(Shot.fromHero('fire', x, y, u.x, u.y, .26));
          return damage * 1.7;
        }
    }
    return damage;
  }

  List<Unit> _targets(double radius) => [
    for (final u in _enemies.around(x, y, radius))
      if (u.hp > 0 && dist2(x, y, u.x, u.y) <= radius * radius) u,
  ];

  // Default techniques continue to use Combat.cast. A failed cast is consumed
  // here as an input only, so it cannot fall back to the old technique.
  bool _castSpell(int index) {
    if (index < 0 || index >= 4 || index >= abilities.length) return true;
    if (showingBoss || _locked || cooldowns[index] > 0) return true;
    if (abilities[index] == basicArts[index].name) return false;
    final f = grimoire
        .where((a) => a.slot == index && a.name == abilities[index])
        .firstOrNull;
    if (f == null || !knows(f)) return true;
    if (index == 3 && ultimate < 100) {
      message = 'Carga tu definitiva con golpes y bajas.';
      return true;
    }
    if (energy < f.energy) {
      message = 'Necesitas ${f.energy} de energía.';
      return true;
    }
    _reindex();
    final targets = _targets(index == 3 ? 10 : 4);
    final primary = index == 1 ? aimTarget(8) : null;
    final garden = f.name == 'Jardín';
    bool wounded(num px, num py, num life, num cap) =>
        life > 0 && life < cap && dist2(x, y, px, py) <= 16;
    final friends = garden
        ? _allies
              .where((p) => p.active && wounded(p.x, p.y, p.hp, p.maxHp))
              .toList()
        : const <Unit>[];
    final houses = garden && !inDungeon
        ? structures.where((b) => wounded(b.x, b.y, b.hp, b.maxHp)).toList()
        : const <Structure>[];
    if (garden && hp == maxHp && houses.isEmpty && friends.isEmpty) {
      message = 'Nadie necesita curación cerca de ti.';
      return true;
    }
    if (!garden && (index == 1 ? primary == null : targets.isEmpty)) {
      message = 'No hay enemigos al alcance.';
      return true;
    }
    cancelCharge();
    energy -= f.energy;
    cooldowns[index] = f.delay;
    _recordCast(index);
    final magic = _mod('magic') + level * 2;
    void strike(Unit u, double amount, String kind) {
      shots.add(Shot.fromHero(kind, x, y, u.x, u.y, .48));
      _hit(u, amount, element: kind, personal: true);
    }

    switch (f.name) {
      case 'Falla':
        for (final u in targets) {
          _trace(u, 'earth');
          strike(u, 34 + magic, 'hit');
        }
      case 'Escarcha':
        for (final u in targets) {
          strike(u, 28 + magic, 'ice');
        }
      case 'Pira':
        final a = primary!;
        _face(a.x - x, a.y - y, action: true);
        bool combo = false;
        for (final u in _enemies.around(a.x, a.y, 1.65)) {
          if (u.hp <= 0 || dist2(u.x, u.y, a.x, a.y) > 1.65 * 1.65) continue;
          final cold = u.slow > 0;
          combo = combo || cold;
          strike(u, 57 + magic * 1.4, 'fire');
        }
        if (combo && noticeAction == null) {
          message = '¡Choque térmico! · Daño doble';
        }
        if (combo) _increment('combos');
      case 'Jardín':
        final heal = magic + 9 * _power('Aurora');
        hp = math.min(maxHp, hp + maxHp * .25 + heal);
        shots.add(Shot('heal', x, y, x, y, .55));
        for (final p in friends) {
          p.hp = math.min(p.maxHp, p.hp + p.maxHp * .25 + heal);
          shots.add(Shot('heal', x, y, p.x, p.y, .52));
        }
        for (final b in houses) {
          b.hp = math.min(
            b.maxHp,
            b.hp + (b.type == 'altar' ? 12 : 25) + heal * .3,
          );
          shots.add(Shot('heal', x, y, b.x.toDouble(), b.y.toDouble(), .52));
        }
      case 'Laberinto':
        for (final u in targets) {
          final interrupted = u.wind > 0;
          strike(u, (interrupted ? 53 : 27) + magic, 'void');
          if (interrupted) {
            _clearWarning(u);
            u.wind = 0;
          }
          u.special = math.max(2, u.special);
          u.cd = math.max(1.6, u.cd);
          u.slow = 2;
        }
      case 'Cadena':
        Unit? current = primary;
        final hit = <Unit>{};
        double cx = x, cy = y;
        while (current != null &&
            hit.length < (weather.wet && !inDungeon ? 7 : 5)) {
          final u = current;
          hit.add(u);
          shots.add(Shot('divine', cx, cy, u.x, u.y, .5));
          _hit(
            u,
            (53 + magic) * (1 + .20 * _power('Centella')),
            personal: true,
            element: 'divine',
          );
          cx = u.x;
          cy = u.y;
          current = null;
          double best = 16;
          for (final other in _enemies.around(cx, cy, 4)) {
            if (other.hp <= 0 || hit.contains(other)) continue;
            final d = dist2(cx, cy, other.x, other.y);
            if (d <= best) {
              current = other;
              best = d;
            }
          }
        }
      case 'Sangría':
        for (final u in targets) {
          strike(u, 31 + magic, 'void');
          _trace(u, 'blood');
        }
        hp = math.min(maxHp, hp + maxHp * .09 * math.min(4, targets.length));
        shots.add(Shot('heal', x, y, x, y, .44));
      case 'Cataclismo':
        for (final u in targets) {
          strike(
            u,
            (127 + magic * 3) * (u.hp > u.maxHp / 2 ? 1.6 : 1),
            'poison',
          );
        }
      case 'Apoteosis':
        for (final u in targets) {
          strike(u, 120 + magic * 2, 'divine');
        }
        _invulnerable = math.max(_invulnerable, 4);
        if (!inDungeon && dist2(0, 0, x, y) <= 16 && altarHp > 0) {
          altarHp = math.min(altarMax, altarHp + altarMax * .12);
          shots.add(Shot('heal', x, y, 0, 0, .6));
        }
    }
    if (index == 3) ultimate = 0;
    return true;
  }
}
