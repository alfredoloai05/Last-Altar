part of 'simulation.dart';

enum CombatLesson { mark, strike, charge, block, dodge }

extension Combat on Simulation {
  bool practiced(CombatLesson lesson) => extra['combat:${lesson.name}'] == true;

  // Count successful inputs even if the player hid hints or skipped the day.
  // Only the lesson persists. A save never recreates a held button or a mark.
  void _practice(CombatLesson lesson) {
    extra['combat:${lesson.name}'] = true;
  }

  CombatLesson? get combatLesson {
    if (outingHidden ||
        !_canFight ||
        inDungeon ||
        gathering ||
        dodging ||
        message.isNotEmpty) {
      return null;
    }
    final lesson = _nextCombatLesson;
    if (lesson == null || bossAlive) return null;
    // Night alone is not enough. Wait for a nearby foe on explored ground.
    for (final u in units) {
      if (!u.friendly &&
          u.hp > 0 &&
          dist2(x, y, u.x, u.y) <= 36 &&
          revealed(u.x.round(), u.y.round())) {
        return lesson;
      }
    }
    return null;
  }

  CombatLesson? get _nextCombatLesson {
    final canTeachCharge =
        energy >= chargeCost && !practiced(CombatLesson.charge);
    if (charging) return canTeachCharge ? CombatLesson.charge : null;
    if (!practiced(CombatLesson.mark)) return CombatLesson.mark;
    if (!practiced(CombatLesson.strike)) {
      return attackCooldown == 0 ? CombatLesson.strike : null;
    }
    if (canTeachCharge) return CombatLesson.charge;
    if (blockCooldown > 0) return null;
    if (!practiced(CombatLesson.block)) return CombatLesson.block;
    if (!practiced(CombatLesson.dodge)) return CombatLesson.dodge;
    return null;
  }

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

  // Saved shots have no source object. Use the same impact and countdown
  // when interrupting a restored cast or defeating its owner.
  void _clearWarning(Unit u) {
    shots.removeWhere(
      (s) =>
          s.type == 'warn' &&
          (s.source == u ||
              s.source == null &&
                  s.x == u.x &&
                  s.y == u.y &&
                  s.tx == u.tx &&
                  s.ty == u.ty &&
                  (s.life - u.wind).abs() < 1e-6),
    );
  }

  void _hit(
    Unit u,
    double damage, {
    bool personal = false,
    String element = 'hit',
    bool critical = false,
    bool execution = false,
    HeroStrike? strike,
  }) {
    if (u.hp <= 0 || u.friendly) return;
    if (personal && !execution) {
      damage = _react(u, element, damage, strike);
    }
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
    // A wind-up and a successful counter window expose the boss's core.
    final exposed = u.boss && u.coreOpen && personal;
    if (u.boss && personal && damage > 0) _interruptSiege(u);
    final value = damage * resistance * (exposed ? 2.1 : 1);
    final taken = execution ? u.hp : math.min(value, u.hp);
    u.hp -= taken;
    if (personal || u.hp <= 0 && dist2(x, y, u.x, u.y) < 144) {
      _recordImpact(
        CombatImpact(
          u.x,
          u.y,
          elapsed,
          room,
          personal ? math.max(1, taken.round()) : 0,
          critical: critical,
          execution: execution,
          corpse: u.hp <= 0 ? u.type : null,
          mirror: u.dirX < u.dirY,
          element: element,
          boss: u.boss,
          exposed: exposed,
          delay: strike == null ? 0 : strike.total * strike.contactFraction,
          impulse: execution
              ? 3.2
              : strike?.heavy == true
              ? 2.4
              : critical
              ? 1.5
              : 0,
        ),
      );
    }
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
    // A returning shade already yielded its XP, loot and kill credit.
    if (u.raised) {
      if (_markedEnemy == u) _markedEnemy = null;
      return;
    }
    _rememberFallen(u);
    kills++;
    if (personal && mastered('Corrupción'))
      ultimate = math.min(100, ultimate + 3);
    _claimEssence(u);
    if (_markedEnemy == u) _markedEnemy = null;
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
      _rewardSiege(u);
      extra['lastBoss'] = u.title;
      recordMilestone('Derrotaste a ${u.title}.');
      if (noticeAction == null && message == _phaseNotices[u.phase]) {
        dismissNotice();
      }
      if (u.wind > 0) {
        _clearWarning(u);
      }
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
          : 1,
    );
    _legendVictory(u);
  }

  double get attackRange => math.max(1.75, _mod('range'));
  double get attackInterval => .5 / (1 + _mod('haste') * .01);
  double get attackCooldown => _heroCooldown > 1e-9 ? _heroCooldown : 0;
  double get attackProgress =>
      (1 - attackCooldown / attackInterval).clamp(0, 1);

  bool get _canFight => !_locked && !showingBoss && hp > 0 && altarHp > 0;
  int get comboCount => _heroCooldown < -.8 ? 0 : _combo;
  Iterable<CombatImpact> get impacts => _impacts;

  void _recordImpact(CombatImpact hit) {
    // Keep damage popups bounded even when a spell hits an entire wave.
    if (_impacts.length == 20) _impacts.removeAt(0);
    _impacts.add(hit);
  }

  Unit? get markedEnemy {
    final u = _markedEnemy;
    if (u == null || u.hp <= 0 || u.friendly || !units.contains(u)) return null;
    return u;
  }

  /// Tapping a sprite selects it, never attacks or walks to it. Repeating the
  /// gesture clears the mark. An out-of-range mark does not waste attacks.
  bool markEnemy(Unit u) {
    if (!_canFight ||
        u.friendly ||
        u.hp <= 0 ||
        !units.contains(u) ||
        !revealed(u.x.round(), u.y.round()))
      return false;
    _markedEnemy = _markedEnemy == u ? null : u;
    if (_markedEnemy != null) _practice(CombatLesson.mark);
    return true;
  }

  /// Read live positions rather than the previous tick's spatial grid. The
  /// HUD, spell target and actual strike must agree even at equal distances.
  Unit? get attackTarget => aimTarget(attackRange);

  Unit? aimTarget(double reach) {
    if (!_canFight) return null;
    final radius2 = reach * reach;
    final marked = markedEnemy;
    if (marked != null && dist2(x, y, marked.x, marked.y) <= radius2) {
      return marked;
    }
    var best = double.infinity;
    Unit? target;
    for (final u in units) {
      if (u.friendly || u.hp <= 0) continue;
      if ((x - u.x).abs() > reach) continue;
      final d = dist2(x, y, u.x, u.y);
      if (d > radius2) continue;
      // A small directional bias only while steering. A marked target
      // always wins and the effective range never extends beyond reach.
      final ahead = (u.x - x) * _dx + (u.y - y) * _dy;
      final score = d - .24 * math.max(0, ahead);
      if (score < best) {
        target = u;
        best = score;
      }
    }
    return target;
  }

  // Charging is entirely opt-in, advances with game time and cannot cross a
  // save or turn into a delayed attack on its own. Only release commits it.
  static const chargeCost = 12;
  static const chargeTime = .58;
  bool get charging => _chargeSince != null;
  double get chargeProgress => !charging
      ? 0
      : math.min(attackProgress, (elapsed - _chargeSince!) / chargeDuration);
  bool get chargeReady => chargeProgress >= 1 - 1e-9;

  bool beginCharge() {
    if (!_canFight || charging || disarmed) return false;
    if (energy < chargeCost) {
      if (noticeAction == null)
        message = 'Necesitas $chargeCost de energía para cargar.';
      return false;
    }
    _chargeSince = elapsed;
    return true;
  }

  void cancelCharge() => _chargeSince = null;

  void _cancelCombatGestures() {
    cancelCharge();
    _clearDuel();
    _dodgeLeft = 0;
    _markedEnemy = null;
    _impacts.clear();
  }

  bool releaseCharge() {
    if (!charging) return false;
    final ready = chargeReady;
    cancelCharge();
    if (!_canFight) return false;
    if (!ready || energy < chargeCost) {
      if (noticeAction == null) {
        message = ready
            ? 'Falta energía.'
            : 'Mantén Cargar y suelta cuando brille.';
      }
      return false;
    }
    return _strike(charged: true);
  }

  /// One input produces at most one basic attack. Missing gives immediate
  /// feedback but never consumes durability, energy or a random roll.
  bool attack() => _strike(charged: false);

  bool _behind(Unit u) => (x - u.x) * u.dirX + (y - u.y) * u.dirY < -.3;

  bool canFinish(Unit u, {bool charged = false}) {
    if (u.boss || u.friendly || u.hp <= 0) return false;
    final ambush = extra['weapon'] == 'Dagas dobles' && _behind(u);
    return (charged || comboCount == 2 || ambush) &&
        u.hp <= u.maxHp * (ambush ? .25 : .15);
  }

  bool _strike({required bool charged}) {
    if (!_canFight || attackCooldown > 0 || disarmed) return false;
    cancelCharge();
    final reach = attackRange;
    final u = attackTarget;
    final ruin = u == null && charged ? breakableRuin : null;
    if (u != null) {
      _face(u.x - x, u.y - y, action: true);
      extra['aimUntil'] = elapsed + .16;
    }
    final weapon = extra['weapon'] as String? ?? 'Puños';
    final combo = u == null ? 0 : comboCount + 1;
    final behind = u != null && _behind(u);
    final backstab = behind && weapon == 'Dagas dobles';
    final execution = u != null && canFinish(u, charged: charged);
    _combo = combo % 3;
    final element = switch (weapon) {
      'Bastón' => combo == 2 && !charged ? 'ice' : 'fire',
      'Poder divino' => 'divine',
      'Hoja corrupta' => 'void',
      _ => reach > 2.8 ? 'arrow' : 'hit',
    };
    final critical = u != null && _roll(100) < math.min(85, 8 + _mod('crit'));
    _heroCooldown = attackInterval;
    final swing = HeroStrike(
      element,
      x,
      y,
      u?.x ?? ruin?.$1.toDouble() ?? x + reach * facingX,
      u?.y ?? ruin?.$2.toDouble() ?? y + reach * facingY,
      seconds: math.min(charged ? .38 : .30, _heroCooldown),
      weapon: weapon,
      combo: combo,
      critical: critical,
      charged: charged,
      execution: execution,
    );
    shots.add(swing);
    if (ruin != null && _clearRuins(ruin)) {
      energy -= chargeCost;
      _increment('hits');
      _practice(CombatLesson.charge);
      return true;
    }
    if (u == null) return true;
    _practice(charged ? CombatLesson.charge : CombatLesson.strike);
    if (charged) energy -= chargeCost;
    final overload = charged
        ? (weapon == 'Hoja corrupta' ? 2.4 : 1.9) *
              (mastered('Guerrero') ? 1.18 : 1)
        : 1;
    final shatter = weapon == 'Bastón' && u.slow > 0 && element == 'fire';
    final riposte = riposteReady;
    if (riposte) extra.remove('riposteUntil');
    if (charged || riposte) _interrupt(u);
    final amount =
        (20 +
            _mod('bonusDamage') +
            arcaneMight +
            3 * _power('Furia') +
            (level - 1) * .7) *
        (critical ? 1.85 : 1) *
        (backstab
            ? 1.75
            : behind
            ? 1.3
            : 1) *
        (combo == 3 ? 1.45 : 1) *
        (riposte ? 1.35 : 1) *
        overload;
    extra['hits'] = (extra['hits'] ?? 0) + 1;

    _hit(
      u,
      _onSigilStrike(u, amount),
      personal: true,
      element: element,
      critical: critical || backstab,
      execution: execution,
      strike: swing,
    );
    _weaponEffects(u, swing, amount, reach, shatter);
    return true;
  }

  void _weaponEffects(
    Unit u,
    HeroStrike swing,
    double amount,
    double reach,
    bool shatter,
  ) {
    final weapon = swing.weapon, element = swing.type;
    final charged = swing.charged, strong = charged || swing.combo == 3;
    final pierce = weapon == 'Lanza' || weapon == 'Arco' && charged;
    final hammer = weapon == 'Martillo';
    final sweep = strong && (weapon == 'Espada' || weapon == 'Hoja corrupta');
    final chain = _power('Abismo') > 0;
    if (pierce ||
        hammer ||
        sweep ||
        shatter ||
        chain ||
        strong && weapon == 'Poder divino') {
      // Inputs can arrive between simulation ticks, after units have moved.
      _reindex();
    }
    if (pierce) {
      // The facing vector is normalised even at point-blank range.
      for (final other in _enemies.around(x, y, reach)) {
        if (other == u ||
            other.hp <= 0 ||
            dist2(x, y, other.x, other.y) > reach * reach)
          continue;
        final ox = other.x - x, oy = other.y - y;
        if ((facingX * oy - facingY * ox).abs() < .54 &&
            ox * facingX + oy * facingY > 0) {
          _hit(other, amount * .70, element: element, personal: true);
        }
      }
    } else if (hammer || sweep || shatter) {
      final radius = sweep
          ? reach
          : strong && hammer
          ? 2.4
          : 1.9;
      final cx = sweep ? x : u.x, cy = sweep ? y : u.y;
      for (final other in _enemies.around(cx, cy, radius)) {
        if (other == u ||
            other.hp <= 0 ||
            dist2(cx, cy, other.x, other.y) > radius * radius)
          continue;
        _hit(
          other,
          amount * (hammer ? 1 : .55),
          element: element,
          personal: true,
        );
        if (hammer && strong) _push(other, .72);
      }
    }
    if (chain || strong && weapon == 'Poder divino') {
      final other = _nearest(u.x, u.y, 2, except: u);
      if (other != null) {
        final bolt = chain ? 'void' : 'divine';
        shots.add(Shot(bolt, u.x, u.y, other.x, other.y));
        _hit(
          other,
          amount * (.35 + .13 * _power('Abismo')),
          personal: true,
          element: bolt,
        );
      }
    }
    if (strong) {
      if (weapon == 'Espada y escudo' || hammer || weapon == 'Puños') {
        _push(u, weapon == 'Espada y escudo' ? 1.15 : .72);
      } else if (weapon == 'Lanza' && charged && targetX == null) {
        // Do not interrupt automatic pathfinding or overshoot the target.
        final step = math.min(.72, distance(x, y, u.x, u.y) - .84);
        if (step > 0) _shift(x, y, facingX, facingY, step);
      }
    }
  }

  static const _dodgeDuration = .18;
  bool get dodging => _dodgeLeft > 1e-9;
  double get dodgeProgress => 1 - _dodgeLeft / _dodgeDuration;
  double get dodgeX => _dodgeX;
  double get dodgeY => _dodgeY;

  /// A swipe uses world direction after undoing the isometric projection.
  /// The keyboard follows the stick or last facing. A dodge and a guard share
  /// a recovery period, so chaining them cannot grant permanent immunity.
  bool dodge([double dx = 0, double dy = 0]) {
    if (!_canFight || _guardCooldown > 0 || !dx.isFinite || !dy.isFinite)
      return false;
    if (dx == 0 && dy == 0) {
      dx = _dx != 0 || _dy != 0 ? _dx : facingX;
      dy = _dx != 0 || _dy != 0 ? _dy : facingY;
    }
    if (targetX != null) _halt();
    cancelCharge();
    extra.remove('rootedUntil');
    extra.remove('aimUntil');
    _face(dx, dy, action: true);
    _dodgeX = facingX;
    _dodgeY = facingY;
    _dodgeLeft = _dodgeDuration;
    _guardCooldown = 2.2;
    _invulnerable = math.max(_invulnerable, .30);
    _practice(CombatLesson.dodge);
    return true;
  }

  void _stepDodge(double dt) {
    final step = math.min(_dodgeLeft, dt) / _dodgeDuration * 2.2;
    _dodgeLeft = math.max(0, _dodgeLeft - dt);
    _shift(x, y, _dodgeX, _dodgeY, step);
  }

  void _push(Unit foe, double amount) {
    if (foe.hp <= 0 || foe.boss) return;
    final d = distance(x, y, foe.x, foe.y);
    if (d < .001) return;
    _shift(foe.x, foe.y, (foe.x - x) / d, (foe.y - y) / d, amount, foe);
  }

  /// Subdivide impulses and test the two intervening cells on a diagonal.
  /// Neither a wall nor the corner between blocked tiles can be skipped.
  void _shift(
    double cx,
    double cy,
    double dx,
    double dy,
    double distance, [
    Unit? foe,
  ]) {
    final count = (distance / .20).ceil();
    for (int i = 0; i < count; i++) {
      final nx = cx + dx * distance / count, ny = cy + dy * distance / count;
      final next = (nx.round(), ny.round());
      if (next != (cx.round(), cy.round()) &&
          (_blocked(next) ||
              next.$1 != cx.round() &&
                  next.$2 != cy.round() &&
                  (_blocked((cx.round(), next.$2)) ||
                      _blocked((next.$1, cy.round())))))
        break;
      cx = nx;
      cy = ny;
    }
    if (foe != null) {
      foe.x = cx;
      foe.y = cy;
    } else {
      x = cx;
      y = cy;
      _reveal();
    }
  }

  void cast(int index) {
    if (_castSpell(index)) return;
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
    final u = aimTarget(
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
    cancelCharge();
    final bonus = _mod('magic') + level * 2.0;
    energy -= costs[index];
    _recordCast(index);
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
    drinkBrew();
  }

  void block() {
    if (!_canFight || _guardCooldown > 0) return;
    cancelCharge();
    guard = 1.3;
    _guardCooldown = 2.2;
    _practice(CombatLesson.block);
  }

  void _harmHero(Unit? u, double amount) {
    if (respawn > 0 || hp <= 0) return;
    if (_invulnerable > 0) {
      if (u != null && amount > 0) _perfectDodge();
      return;
    }
    final shield = extra['weapon'] == 'Espada y escudo';
    if (guard > (shield ? .91 : 1.04) && u != null) {
      shots.add(Shot('divine', x, y, u.x, u.y));
      _hit(u, amount * 2 + 22, personal: true, element: 'divine');
      if (shield) _push(u, .85);
      if (noticeAction == null) message = '¡Contraataque perfecto!';
      return;
    }
    final defense = _mod('armor') + _power('Égida') * 1.5;
    final taken = _wardHit(
      math.max(1, amount - defense) * (guard > 0 ? .24 : 1),
    );
    if (taken <= 0) return;
    _recordImpact(
      CombatImpact(
        x,
        y,
        elapsed,
        room,
        math.max(1, math.min(hp, taken).round()),
        hero: true,
        impulse: u?.boss == true || taken >= maxHp * .1 ? 2.8 : 0,
      ),
    );
    hp -= taken;
    if (hp > 0 &&
        guard == 0 &&
        u != null &&
        (u.boss || u.type == 'golem' || u.type == 'bomber')) {
      final d = distance(x, y, u.x, u.y);
      if (d > .001) {
        if (targetX != null) _halt();
        final step = math.min(.48, taken / maxHp * 2);
        _shift(x, y, (x - u.x) / d, (y - u.y) / d, step);
      }
    }
    if (hp > 0) return;
    hp = 0;
    extra['heroFall'] = u?.title ?? 'Trampa ancestral';
    cancelCharge();
    _clearDuel();
    _markedEnemy = null;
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
    _clearBrews();
    hp = 0;
    _halt();
    respawn = 6;
    if (heroFall case final who?) recordMilestone('Te derribó $who.');
    mounted = false;
    _combo = 0;
    if (!inDungeon) _placeAtBase();
    message = 'La llama reconstruye tu cuerpo…';
  }

  void _harmStructure(Structure target, Unit u, double amount) {
    if (inDungeon || target.hp <= 0) return;
    if (target == _altar) {
      final bonus =
          _power('Halo') * .09 +
          math.max(0, affinity) * .002 +
          (respawn <= 0 && x * x + y * y < 8 && mastered('Divinidad')
              ? .12
              : 0);
      final before = target.hp;
      target.hp -= amount / ((1 + bonus) * (_protection > 0 ? 4 : 1));
      _recordAltarHit(u, before - math.max(0.0, target.hp));
      if (!_emergencyUsed && target.hp > 0 && target.hp < altarMax * .10) {
        _emergencyUsed = true;
        _protection = 8;
        shots.add(Shot('divine', 0, 0, 0, 0, .8));
        _blast(0, 0, 5.5, 85 + day * 3.0, 'divine');
        message = 'Última llama · protección durante 8 s.';
      }
    } else {
      final oldWeight = (target.hp / 36).ceil();
      final fortified = target.type == 'wall' || target.type == 'gate';
      target.hp -= fortified ? amount * (1 - cityWallReduction / 100) : amount;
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
    // Medusa's central gaze turns companions to stone instead of killing
    // them before a rescue is possible. Her flank strikes are still lethal.
    if (u.type != 'medusa' || cx != u.tx || cy != u.ty) {
      for (final p in _allies) {
        if (dist2(p.x, p.y, cx, cy) <= r2) _harmAlly(p, u, damage);
      }
    }
    if (!inDungeon) {
      for (final g in _deployed) {
        if (dist2(g.duty.x ?? g.post.x, g.duty.y ?? g.post.y, cx, cy) <= r2) {
          _guardHurt(g, u, damage);
        }
      }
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
    if (p.hp <= 0 || petrified(p)) return;
    _tickBond(p, dt);
    p.cd -= dt;
    final defend = guardsAltar(p);
    final stay = p.active && p.order == 'Permanecer';
    final tx = defend ? 0.0 : x, ty = defend ? 0.0 : y;
    final range = p.reach;
    final u = _nearest(p.x, p.y, companionRange(p));
    if (u != null && (stay || dist2(tx, ty, u.x, u.y) < 121)) {
      if (dist2(p.x, p.y, u.x, u.y) > range * range) {
        _approach(p, u.x, u.y, dt * 3.6);
      } else if (p.cd <= 0) {
        p.cd = p.type == 'wolf' ? .64 : 1;
        final element = companionElement(p);
        shots.add(Shot(element, p.x, p.y, u.x, u.y));
        if (defend && extra['firstPetDefense'] != true) {
          extra['firstPetDefense'] = true;
          recordMilestone('${p.title} defendió el altar.');
        }
        _hit(
          u,
          (14 + level * 1.4) *
              petPower(p) *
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
