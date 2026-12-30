import 'package:material_ui/material_ui.dart' hide Simulation;

import '../domain/workshop.dart' show classes;
import '../game/simulation.dart';
import 'relics.dart';

int weaponArtIndex(Simulation sim) {
  final index = classes.indexOf(sim.extra['weapon'] ?? 'Puños');
  return index >= 0 && index < 10 ? index : 0;
}

/// The journal keeps the instructions available between fights.
extension CombatCue on CombatLesson {
  String get title => switch (this) {
    CombatLesson.mark => 'Marca un rival',
    CombatLesson.strike => 'Ataque manual',
    CombatLesson.charge => 'Golpe cargado',
    CombatLesson.block => 'Bloquea el golpe',
    CombatLesson.dodge => 'Esquiva',
  };

  Widget illustration(Simulation sim) => switch (this) {
    CombatLesson.mark => const Sigil('horn', size: 26),
    CombatLesson.strike => ItemArt(weaponArtIndex(sim), size: 26),
    CombatLesson.charge => const SkillArt('Furia', size: 26),
    CombatLesson.block || CombatLesson.dodge => const Sigil('shield', size: 26),
  };

  String get instruction => switch (this) {
    CombatLesson.mark =>
      'Toca un enemigo para darle prioridad. Otro toque quita la marca.',
    CombatLesson.strike =>
      'Acércate y pulsa Atacar por cada golpe. El tercero del combo es más fuerte.',
    CombatLesson.charge =>
      'Mantén Cargar y suelta al brillar, con un rival al alcance. Cuesta ${Combat.chargeCost} de energía al acertar.',
    CombatLesson.block =>
      'Toca el escudo justo antes del impacto para contraatacar.',
    CombatLesson.dodge =>
      'Desliza desde el escudo hacia donde quieras esquivar. Comparte recarga con el bloqueo.',
  };

  String prompt(Simulation sim) => switch (this) {
    CombatLesson.mark => 'Toca al enemigo para marcarlo.',
    CombatLesson.strike => switch (sim.attackTarget) {
      null => 'Acércate y pulsa Atacar.',
      final target when sim.canFinish(target) => 'Pulsa Remata.',
      _ => 'Pulsa Atacar por cada golpe.',
    },
    CombatLesson.charge when sim.chargeReady && sim.attackTarget == null =>
      'Acércate antes de soltar.',
    CombatLesson.charge when sim.chargeReady => '¡Suelta ahora!',
    CombatLesson.charge when sim.charging => 'Mantén hasta que brille.',
    CombatLesson.charge => 'Mantén Cargar y suelta al brillar.',
    CombatLesson.block => 'Toca el escudo antes del golpe.',
    CombatLesson.dodge => 'Desliza desde el escudo.',
  };
}

extension TripCue on DawnTrip {
  String get title =>
      this == DawnTrip.shrine ? 'Ir al santuario' : 'Ir a la aldea';
  String get detail => this == DawnTrip.shrine
      ? 'Desbloquea la montura.'
      : 'Busca supervivientes.';
  String get icon => this == DawnTrip.shrine ? 'paw' : 'temple';
  String get arrival => this == DawnTrip.shrine
      ? 'Santuario descubierto. Ya puedes usar la montura.'
      : 'Visitaste la aldea de los exiliados.';
}
