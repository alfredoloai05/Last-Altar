part of 'simulation.dart';

typedef CompanionGift = ({String passive, String call, String effect});

const companionSpecies = ['wolf', 'eagle', 'lion', 'cerberus', 'phoenix'];

extension BondActions on Simulation {
  static const maxTrust = 10;
  static const passiveTrust = 2;
  static const activeTrust = 5;
  static const callCost = 15;
  static const callDelay = 32.0;

  CompanionGift gift(Unit pet) => switch (pet.type) {
    'wolf' => (
      passive: '+18 % de daño a tu lado',
      call: 'Aullido',
      effect: 'Frena 3 s a enemigos cercanos. Combina con Pira.',
    ),
    'eagle' => (
      passive: '+3 casillas de visión al seguirte',
      call: 'Picado',
      effect: 'Golpea a tu objetivo hasta 9 casillas',
    ),
    'lion' => (
      passive: '+20 % de daño cerca del altar',
      call: 'Rugido',
      effect: 'Te vuelve invulnerable durante 2 s',
    ),
    'cerberus' => (
      passive: '+25 % de daño bajo la mitad de vida',
      call: 'Tres fauces',
      effect: 'El Vacío golpea en área a 5 casillas',
    ),
    _ => (
      passive: 'Recupera 1 de vida/s al atacar',
      call: 'Renacer',
      effect: 'Cura un 20 % de tu vida y la suya',
    ),
  };

  int trust(Unit pet) => pet.bond?.trust ?? 0;
  bool _ours(Unit pet) =>
      pet.friendly &&
      pet.hp > 0 &&
      units.contains(pet) &&
      !_locked &&
      !showingBoss;
  bool _canRaise(Unit pet) => _ours(pet) && !night && !inDungeon;
  bool canFeed(Unit pet) =>
      _canRaise(pet) && trust(pet) < maxTrust && pet.bond?.lastCare != day;
  bool canTrain(Unit pet) =>
      _canRaise(pet) && trust(pet) < maxTrust && pet.bond?.lastTraining != day;

  bool renamePet(Unit pet, String value) {
    final name = value.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (!_ours(pet) || name.runes.length > 14) return false;
    (pet.bond ??= Bond()).name = name;
    return true;
  }

  /// Healing and feeding share the same daily bond point, even after a save.
  void _recordCare(Unit pet) {
    if (pet.bond?.lastCare == day) return;
    final b = pet.bond ??= Bond();
    b.lastCare = day;
    b.trust = math.min(maxTrust, b.trust + 1);
  }

  bool feedPet(Unit pet) {
    if (!canFeed(pet) || !_pay({'herb': 1})) return false;
    _recordCare(pet);
    pet.hp = math.min(pet.maxHp, pet.hp + pet.maxHp * .35);
    return true;
  }

  bool tend(Unit pet) {
    if (!_ours(pet) || pet.hp >= pet.maxHp || !_pay({'herb': 1})) return false;
    _recordCare(pet);
    pet.hp = math.min(pet.maxHp, pet.hp + pet.maxHp * .35);
    return true;
  }

  bool trainPet(Unit pet) {
    if (!canTrain(pet) || !_pay({'gold': 3})) return false;
    final b = pet.bond ??= Bond();
    b.lastTraining = day;
    b.trust = math.min(maxTrust, b.trust + 2);
    return true;
  }

  bool equipPet(Unit pet, {required bool armor}) {
    if (!_canRaise(pet)) return false;
    if (armor) {
      if (pet.bond?.armor == true || !_pay({'iron': 4, 'wood': 6}))
        return false;
      (pet.bond ??= Bond()).armor = true;
      pet.maxHp += 25;
      pet.hp += 25;
    } else {
      if (pet.bond?.charm == true || !_pay({'gold': 6, 'crystal': 2}))
        return false;
      (pet.bond ??= Bond()).charm = true;
    }
    return true;
  }

  int get scoutBonus =>
      units.any(
        (p) =>
            p.friendly &&
            p.active &&
            p.hp > 0 &&
            p.type == 'eagle' &&
            (p.order == 'Seguir' || p.order == 'Atacar') &&
            trust(p) >= passiveTrust,
      )
      ? 3
      : 0;

  double petPower(Unit p) {
    var factor = 1 + trust(p) * .015 + (p.bond?.charm == true ? .10 : 0);
    if (trust(p) >= passiveTrust) {
      factor += switch (p.type) {
        'wolf' when dist2(x, y, p.x, p.y) <= 9 => .18,
        'lion' when !inDungeon && dist2(0, 0, p.x, p.y) <= 25 => .20,
        'cerberus' when p.hp < p.maxHp * .5 => .25,
        _ => 0.0,
      };
    }
    return factor;
  }

  void _tickBond(Unit p, double dt) {
    final b = p.bond;
    if (b == null) return;
    if (b.cooldown > 0) b.cooldown = math.max(0, b.cooldown - dt);
    if (p.type == 'phoenix' && b.trust >= passiveTrust && p.cd > 0) {
      p.hp = math.min(p.maxHp, p.hp + dt);
    }
  }

  /// Calls are deliberate orders. Failure never consumes energy or starts the
  /// cooldown. The combat selector gives priority to a manually marked enemy.
  String? callUnavailable(Unit pet) {
    if (!_ours(pet) || hp <= 0 || altarHp <= 0) return 'No disponible ahora.';
    if (!pet.active) return 'Activa primero a tu compañero.';
    if (trust(pet) < activeTrust) return 'Requiere vínculo $activeTrust.';
    if (dist2(x, y, pet.x, pet.y) > 36) return 'Acércate a ${pet.title}.';
    final cooldown = pet.bond!.cooldown;
    if (cooldown > 0) return 'Recarga · ${cooldown.ceil()} s';
    if (energy < callCost) return 'Necesitas $callCost de energía.';
    if (pet.type == 'phoenix' && hp >= maxHp && pet.hp >= pet.maxHp) {
      return 'Ambos tienen la vida al máximo.';
    }
    if (pet.type == 'wolf' && aimTarget(4) == null ||
        pet.type == 'eagle' && aimTarget(9) == null ||
        pet.type == 'cerberus' && aimTarget(5) == null) {
      return 'Sin enemigos al alcance.';
    }
    return null;
  }

  bool callPet(Unit pet) {
    if (callUnavailable(pet) != null) return false;
    energy -= callCost;
    pet.bond!.cooldown = callDelay;
    _reindex();
    final power = (36 + level * 2) * petPower(pet);
    switch (pet.type) {
      case 'wolf':
        for (final u in _enemies.around(x, y, 4)) {
          if (u.hp <= 0 || dist2(x, y, u.x, u.y) > 16) continue;
          u.slow = math.max(u.slow, 3);
          shots.add(Shot.fromUnit('ice', pet, u.x, u.y));
        }
      case 'eagle':
        final u = aimTarget(9)!;
        shots.add(Shot.fromUnit('arrow', pet, u.x, u.y));
        _hit(u, power * 1.8, element: 'arrow');
      case 'lion':
        _invulnerable = math.max(_invulnerable, 2);
        shots.add(Shot.fromUnit('divine', pet, x, y, .6));
      case 'cerberus':
        final u = aimTarget(5)!;
        shots.add(Shot.fromUnit('void', pet, u.x, u.y));
        _blast(u.x, u.y, 1.8, power, 'void');
      default:
        hp = math.min(maxHp, hp + maxHp * .2);
        pet.hp = math.min(pet.maxHp, pet.hp + pet.maxHp * .2);
        shots.add(Shot.fromUnit('heal', pet, x, y, .6));
    }
    if (noticeAction == null) message = '${pet.title} · ${gift(pet).call}';
    return true;
  }
}
