part of 'simulation.dart';

class Vow {
  const Vow(
    this.id,
    this.title,
    this.task,
    this.hint,
    this.icon,
    this.reward, {
    this.route,
  });
  final String id, title, task, hint, icon, reward;
  final String? route;
}

const hephaestusVow = Vow(
  'hephaestus',
  'El encargo de Hefesto',
  'Hierro de Ceniza',
  'Extrae 4 de hierro de las vetas de Ceniza. Puedes gastarlo sin perder el avance. Lleva 4 de hierro y 1 cristal a la Fragua de Hefesto.',
  'tools',
  'ember',
  route: 'discovery',
);

// The offering is made in person at the forge. Its seal is the receipt,
// including after restoring a save.
const _expeditions = [...vows, hephaestusVow];
const _withMarble = [..._expeditions, marbleVow];

const vows = [
  Vow(
    'outpost',
    'La primera guardia',
    'Construye una defensa',
    'En Construir, elige una torre, un muro o una trampa. Toca el terreno y confirma.',
    'tower',
    'herb',
  ),
  Vow(
    'salve',
    'El primer remedio',
    'Prepara una poción',
    'Recoge hierbas para obtener rocío. En Alquimia, destila Néctar.',
    'heart',
    'ember',
    route: 'alchemy',
  ),
  Vow(
    'fire',
    'Guardia nocturna',
    'Sobrevive una noche',
    'Ataca pulsando la espada. Si ves un golpe venir, desliza el escudo para esquivar.',
    'dusk',
    'dew',
  ),
  Vow(
    'rune',
    'Un nombre en el acero',
    'Graba una runa',
    'Equipa un arma en buen estado y ve a Runas. Las inscripciones permanecen en el arma.',
    'tools',
    'shard',
    route: 'runes',
  ),
  Vow(
    'breaker',
    'Quebrar el hielo',
    'Combina frío y fuego',
    'Aprende Escarcha y Pira. Golpea con Pira mientras el enemigo siga ralentizado por el frío.',
    'flame',
    'ichor',
    route: 'spells',
  ),
  Vow(
    'shelter',
    'Un hogar en ruinas',
    'Acoge a un superviviente',
    'Construye una casa y busca aldeas. Los recién llegados necesitan una cama libre y provisiones.',
    'temple',
    'herb',
    route: 'settlement',
  ),
  Vow(
    'seal',
    'Lo que guarda el mármol',
    'Recupera un sello',
    'Sigue la pista de una leyenda. Algunas ruinas piden ofrendas y otras esconden acertijos.',
    'scroll',
    'crystal',
    route: 'discovery',
  ),
  Vow(
    'pact',
    'Dos contra la noche',
    'Mejora el vínculo',
    'Domestica una criatura en un santuario. Aliméntala o entrénala hasta alcanzar vínculo 2 con ella.',
    'paw',
    'dew',
    route: 'pets',
  ),
  Vow(
    'hunt',
    'Trofeo del laberinto',
    'Derrota a un jefe',
    'El primer jefe llega la noche 5. Ataca al ver su aviso de carga y sal de la zona marcada.',
    'horn',
    'divine',
  ),
  Vow(
    'ruins',
    'Hasta el fondo',
    'Completa una mazmorra',
    'Supera las tres salas y abre el cofre de la última. El tiempo exterior queda en pausa mientras exploras.',
    'chest',
    'void',
    route: 'map',
  ),
  Vow(
    'blaze',
    'Desafío de las brasas',
    'Resiste con la llama al máximo',
    'Desde el día 6 puedes fijar la intensidad V. Prepara la fortaleza antes de encenderla.',
    'altar',
    'divine',
    route: 'flame',
  ),
  Vow(
    'olympus',
    'Los siete sellos',
    'Resuelve las siete leyendas',
    'Revisa las pistas y vuelve a los lugares que quedan por resolver.',
    'wreath',
    'shard',
    route: 'discovery',
  ),
];

const flameNames = [
  'Rescoldo',
  'Equilibrio',
  'Hoguera',
  'Incendio',
  'Sol negro',
];
const flameDays = [1, 1, 2, 4, 6];
const flameWaves = [-20, 0, 18, 35, 60];
const flameYields = [-25, 0, 12, 22, 35];

extension Omens on Simulation {
  int get flameLevel => (extra['flameLevel'] as int? ?? 2).clamp(1, 5);
  double get flameProduction => 1 + flameYields[flameLevel - 1] / 100;
  double get flamePressure => 1 + flameWaves[flameLevel - 1] / 100;
  bool get flameLocked =>
      night || inDungeon || _locked || showingBoss || extra['flameDay'] == day;
  bool setFlame(int level) {
    if (flameLocked ||
        level == flameLevel ||
        level < 1 ||
        level > 5 ||
        day < flameDays[level - 1])
      return false;
    extra['flameLevel'] = level;
    extra['flameDay'] = day;
    message = 'Llama · ${flameNames[level - 1]} hasta el alba';
    return true;
  }

  void _flameDawn() {
    if (flameLevel >= 3) gainIngredient('ember', flameLevel - 2);
    if (flameLevel >= 4) gainIngredient('shard', 1);
    if (flameLevel == 5) {
      _increment('blazingNights');
      gainIngredient('ichor', 1);
    }
    // Each new day starts at equilibrium. No campaign is trapped on hard mode.
    extra.remove('flameLevel');
    extra.remove('flameDay');
  }

  // Older terrain has no guaranteed ash seam. Preserve its original offer.
  bool get hasAshQuest => _worldRevision >= 3 && _world.ashVeins.length == 2;
  List<Vow> get objectives => !hasAshQuest
      ? vows
      : hasMarbleQuest
      ? _withMarble
      : _expeditions;
  int get ashIron => _count('ashIron').clamp(0, vowTotal(hephaestusVow));
  bool fulfilled(Vow v) =>
      v == hephaestusVow ? legendSolved(v.id) : extra['vow:${v.id}'] == true;
  // Only the id is saved. Looking at another task must never start a new
  // counter, grant an item or discard any of the player's achievements.
  Vow? get pinnedVow {
    final id = extra['pinnedVow'];
    if (id is! String) return null;
    for (final v in objectives) {
      if (v.id == id) return fulfilled(v) ? null : v;
    }
    return null;
  }

  bool pinVow(Vow? v) {
    if (v == null) {
      extra.remove('pinnedVow');
    } else {
      if (!objectives.contains(v) || fulfilled(v)) return false;
      extra['pinnedVow'] = v.id;
    }
    return true;
  }

  int vowTotal(Vow v) => switch (v.id) {
    'marble' => 2,
    'hephaestus' => legends['hephaestus']!.offer['iron']!,
    'olympus' => legends.length,
    'pact' => 2,
    'ruins' => 3,
    _ => 1,
  };

  int vowProgress(Vow v) {
    final total = vowTotal(v);
    if (fulfilled(v)) return total;
    switch (v.id) {
      case 'marble':
        return marbleCarried ? 1 : 0;
      case 'hephaestus':
        return ashIron;
      case 'olympus':
        return sealsFound;
      case 'pact':
        // One creature needs bond 2. Two creatures with bond 1 do not count.
        var best = 0;
        for (final pet in units) {
          if (!pet.friendly || pet.hp <= 0) continue;
          best = math.max(best, trust(pet));
          if (best >= total) return total;
        }
        return best;
      case 'ruins':
        // The third room is complete only after taking its relic.
        if (_count('relics') > 0) return total;
        return inDungeon ? (room - 1).clamp(0, total - 1) : 0;
    }
    final done = switch (v.id) {
      'outpost' => structures.any((s) => s.defensive),
      'salve' => _count('distilled') > 0,
      'fire' => day >= 2,
      'rune' => _count('engraved') > 0,
      'breaker' => _count('combos') > 0,
      'seal' => sealsFound > 0,
      'shelter' => Settler.values.any(rescued),
      'hunt' => bosses > 0,
      'blaze' => _count('blazingNights') > 0,
      _ => false,
    };
    return done ? 1 : 0;
  }

  bool earned(Vow v) =>
      v == hephaestusVow ? fulfilled(v) : vowProgress(v) == vowTotal(v);

  Vow? get suggestedVow {
    final open = objectives.where((v) => !fulfilled(v));
    return open.where(earned).firstOrNull ?? open.firstOrNull;
  }

  bool claimVow(Vow v) {
    if (_locked || !vows.contains(v) || fulfilled(v) || !earned(v))
      return false;
    extra['vow:${v.id}'] = true;
    if (extra['pinnedVow'] == v.id) pinVow(null);
    if (ingredientNames.containsKey(v.reward)) {
      gainIngredient(v.reward, 1);
    } else {
      gain(v.reward, 1);
    }
    message = '${v.title} · ${ingredientName(v.reward)} +1';
    return true;
  }

  String get forecast {
    if (day % 50 == 0) return 'Eclipse';
    if (day >= 6 && day % 6 == 0) {
      return const ['Cacería', 'Marea ósea', 'Asedio'][hashCell(day, 31, seed) %
          3];
    }
    if (difficulty == 'Caos' || day % 4 == 0) return 'Presagio incierto';
    return day % 5 == 0 ? 'Se acerca un jefe' : 'Noche normal';
  }

  String get omenHint {
    final sky = night ? nightEvent : forecast;
    if (day % 25 == 0 && (!night || _bossPending)) {
      final type = siegeBossFor(day);
      final omen = Siege.byType[type]!;
      final eclipse = sky == 'Eclipse' ? 'La noche dura más. ' : '';
      return '$eclipse${Unit.names[type]} prepara ${omen.nameInBattle}. ${omen.advice}';
    }
    return switch (sky) {
      'Cacería' => 'Los cazadores te perseguirán lejos del altar.',
      'Marea ósea' =>
        'Tras cada cambio de portal aparecen esqueletos adicionales.',
      'Asedio' => 'Los arietes y saboteadores marchan juntos.',
      'Eclipse' => 'El eclipse alarga la noche.',
      'Presagio incierto' => 'El augurio se revelará al caer el sol.',
      'Luna de sangre' => 'La invasión trae un 38 % más de enemigos.',
      'Frenesí' => 'Los enemigos se mueven un 35 % más rápido.',
      'Fractura' => 'Las oleadas entran por un portal adicional.',
      'Niebla' => 'La niebla reduce la visibilidad.',
      _ =>
        day % 5 == 0
            ? 'Un jefe llegará durante la última oleada.'
            : 'Prepárate para defender ambos flancos.',
    };
  }
}
