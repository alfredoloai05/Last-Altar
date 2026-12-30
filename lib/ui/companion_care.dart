import 'dart:math' as math;

import 'package:last_altar/game/simulation.dart';

/// Bonds are run-local. Both the unfinished encounter and the challenger's order
/// are part of the campaign save, so closing the menu cannot reroll an animal.
extension CompanionCare on Simulation {
  static const _kinds = ['wolf', 'eagle', 'lion', 'cerberus', 'phoenix'];
  int get shrines => (extra['taming'] as int?) ?? 0;
  int get _bonds => (extra['bonds'] as int?) ?? 0;
  String get wildKind => _kinds[(seed + _bonds * 3) % _kinds.length];
  bool get _available => !over && !inDungeon && respawn <= 0 && choices.isEmpty;
  bool get challengeActive =>
      units.any((u) => !u.friendly && u.order == 'Desafío' && u.hp > 0);
  bool get trusted =>
      extra['trusted'] == true ||
      extra['challenge'] == true && !challengeActive;
  (String, int, String) get offering => switch (wildKind) {
    'wolf' => ('herb', 2, 'hierbas'),
    'eagle' => ('crystal', 2, 'cristales'),
    'lion' => ('iron', 4, 'de hierro'),
    'cerberus' => ('void', 1, 'fragmento del Vacío'),
    _ => ('divine', 1, 'esencia divina'),
  };
  bool rescue() {
    if (!_available ||
        shrines == 0 ||
        trusted ||
        challengeActive ||
        (resources['herb'] ?? 0) < 2)
      return false;
    resources['herb'] = resources['herb']! - 2;
    extra['trusted'] = true;
    return true;
  }

  bool challenge() {
    if (!_available || shrines == 0 || trusted || challengeActive) return false;
    final u = Unit(wildKind, x + 1, y, 64.0 + level * 7, rank: level)
      ..order = 'Desafío';
    units.add(u);
    extra['challenge'] = true;
    message = 'Vence a la criatura para ganarte su confianza.';
    return true;
  }

  bool tame() {
    final (key, quantity, _) = offering;
    if (!_available ||
        shrines == 0 ||
        !trusted ||
        (resources[key] ?? 0) < quantity)
      return false;
    if (!recruit(wildKind)) return false;
    resources[key] = resources[key]! - quantity;
    extra['taming'] = shrines - 1;
    extra['bonds'] = _bonds + 1;
    extra.remove('challenge');
    extra.remove('trusted');
    return true;
  }

  bool tend(Unit pet) {
    if (!pets.contains(pet) ||
        pet.hp >= pet.maxHp ||
        (resources['herb'] ?? 0) < 1)
      return false;
    resources['herb'] = resources['herb']! - 1;
    pet.hp = math.min(pet.maxHp, pet.hp + pet.maxHp * .35);
    return true;
  }

  bool assign(Unit pet, String order) {
    if (!pets.contains(pet)) return false;
    if (order == 'Guarnición') {
      if (inDungeon) return false;
      pet.active = false;
      pet.order = 'Defender';
      return true;
    }
    if (!const {'Atacar', 'Seguir', 'Defender', 'Permanecer'}.contains(order))
      return false;
    if (!pet.active && pets.where((p) => p.active).length >= 3) return false;
    pet.active = true;
    pet.order = order;
    return true;
  }
}
