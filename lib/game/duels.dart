part of 'simulation.dart';

/// A second attack has a fixed target. The cue and the hit must use the
/// same place, even if the hero moves, loads the game or changes rooms.
enum Threat {
  shove('Empuje', 'Sal del círculo o bloquea', .80, 0xffff993a),
  bind('Raíces', 'Sal del círculo o bloquea', 1.05, 0xff97ed76),
  disarm('Desarme', 'Esquiva o bloquea', .95, 0xffe099ff),
  sabotage(
    'Sabotaje',
    'Interrumpe al infiltrado con una carga',
    1.55,
    0xffff7078,
  );

  const Threat(this.label, this.hint, this.duration, this.color);
  final String label, hint;
  final double duration;
  final int color;
  static const radius = 1.15;

  static Threat? of(String type) => switch (type) {
    'golem' => shove,
    'warlock' => bind,
    'harpy' => disarm,
    'sapper' => sabotage,
    _ => null,
  };
}

extension Intent on Unit {
  Threat? get intent =>
      !boss && !friendly && hp > 0 && state == 'intent' && wind > 0
      ? Threat.of(type)
      : null;
}

extension Duels on Simulation {
  bool get disarmed => _left('disarmedUntil') > 0;
  bool get rooted => _left('rootedUntil') > 0;
  bool get riposteReady => _left('riposteUntil') > 0;
  double get chargeDuration => switch (extra['weapon'] ?? 'Puños') {
    'Puños' => .34,
    'Dagas dobles' => .38,
    'Lanza' => .54,
    'Espada y escudo' => .64,
    'Arco' => .68,
    'Martillo' => .82,
    'Bastón' => .62,
    'Poder divino' => .72,
    'Hoja corrupta' => .76,
    _ => Combat.chargeTime,
  };

  void _clearDuel() {
    _pauseLeft = 0;
    for (final key in [
      'riposteUntil',
      'aimUntil',
      'rootedUntil',
      'disarmedUntil',
      'controlUntil',
    ]) {
      extra.remove(key);
    }
  }

  void _perfectDodge() {
    // Only a real attack during the dash counts. Post-dash invulnerability,
    // resurrection and multiple overlapping hits grant no extra counters.
    if (!dodging || _invulnerable > .30 || riposteReady) return;
    _heroCooldown = math.min(_heroCooldown, 0);
    extra['riposteUntil'] =
        elapsed + (extra['counterCharm'] == true ? 2.3 : 1.8);
    _increment('perfectDodges');
    if (extra['dodgePause'] == true) _pauseLeft = .09;
    if (_mod('forgeSet') >= 2) energy = math.min(maxEnergy, energy + 6);
    if (noticeAction == null)
      message = '¡Esquiva perfecta! · Ataca para responder';
  }

  bool _prepareThreat(Unit u, Structure? building, double tx, double ty) {
    if (day < 5 || u.special > 0) return false;
    final intent = Threat.of(u.type);
    if (intent == null ||
        (intent == Threat.sabotage
            ? building?.factory != true
            : building != null)) {
      return false;
    }
    u.state = 'intent';
    u.tx = tx;
    u.ty = ty;
    u.wind = intent.duration;
    u.special = intent.duration + 6;
    if (noticeAction == null && message.isEmpty) {
      message = '${intent.label} · ${intent.hint}';
    }
    return true;
  }

  void _interrupt(Unit u) {
    if (u.intent == null) return;
    u.wind = 0;
    u.state = 'advance';
    u.cd = 1.3;
    _increment('interruptions');
    if (noticeAction == null) message = '¡Ataque interrumpido!';
  }

  bool _resolveThreat(Unit u, double dt) {
    final intent = u.intent;
    if (intent == null) return false;
    u.wind = math.max(0, u.wind - dt);
    if (u.wind > 0) return true;
    u.state = 'attack';
    u.cd = 1.2;
    final x0 = u.tx, y0 = u.ty;
    shots.add(Shot.fromUnit(intent == Threat.bind ? 'void' : 'hit', u, x0, y0));
    if (intent == Threat.sabotage) {
      final site = _buildings[(x0.round(), y0.round())];
      // Redirection never follows a building that was moved out of the way.
      if (site != null &&
          site.hp > 0 &&
          site.factory &&
          !inDungeon &&
          dist2(u.x, u.y, x0, y0) <= 1.5 * 1.5) {
        site.wear = math.min(1, site.wear + .25);
        _harmStructure(site, u, _damage(u));
        if (noticeAction == null)
          message = 'Sabotaje · Repara el taller afectado';
      }
      return true;
    }
    if (respawn > 0 || dist2(x, y, x0, y0) > Threat.radius * Threat.radius)
      return true;
    final before = hp;
    _harmHero(u, _damage(u));
    if (guard > 0 || hp <= 0 || hp >= before || _left('controlUntil') > 0)
      return true;
    // A crowd should not lock the player down indefinitely.
    extra['controlUntil'] = elapsed + 3;
    switch (intent) {
      case Threat.bind:
        extra['rootedUntil'] = elapsed + 1.1;
        if (noticeAction == null)
          message = 'Raíces · Desliza el escudo para escapar';
      case Threat.disarm:
        cancelCharge();
        extra['disarmedUntil'] = elapsed + 1.35;
        if (noticeAction == null)
          message = 'Desarme · Aún puedes lanzar hechizos';
      case Threat.shove:
        // The ordinary golem hit already applies a small knockback.
        final d = distance(x, y, u.x, u.y);
        if (d > .001) _shift(x, y, (x - u.x) / d, (y - u.y) / d, .88);
      case Threat.sabotage:
        break;
    }
    return true;
  }

  /// Hammering a ruin is a deliberate action, never a side effect of combat.
  Cell? get breakableRuin {
    if (inDungeon || extra['weapon'] != 'Martillo') return null;
    Cell? best;
    double limit = 1.75 * 1.75;
    for (int i = x.round() - 2; i <= x.round() + 2; i++) {
      for (int j = y.round() - 2; j <= y.round() + 2; j++) {
        final d = dist2(x, y, i, j);
        if (d > limit ||
            !revealed(i, j) ||
            !salvageStone.containsKey(feature(i, j)))
          continue;
        if (d > .25 &&
            (i - x) * facingX + (j - y) * facingY < math.sqrt(d) * .70)
          continue;
        if (_blocked((i, j))) continue;
        best = (i, j);
        limit = d;
      }
    }
    return best;
  }
}
