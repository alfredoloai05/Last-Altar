part of 'simulation.dart';

const ingredientNames = {
  'dew': 'Rocío sagrado',
  'ember': 'Brasa',
  'shard': 'Polvo astral',
  'ichor': 'Icor',
  'bronze': 'Bronce estelar',
};
const ingredientSources = {
  'dew': 'Recoge hierbas o tala tres árboles.',
  'ember': 'Extrae hierro o pica tres rocas.',
  'shard': 'Extrae cristales o vence a un jefe.',
  'ichor': 'Derrota ocho enemigos o un jefe.',
  'bronze': 'Cada jefe derrotado deja una pieza de bronce estelar.',
  'herb': 'Busca plantas verdes en el mapa.',
  'crystal': 'Busca vetas luminosas o elige cristales al amanecer.',
  'gold': 'Vence enemigos o vende piezas al mercader.',
  'divine': 'Elige Llama al amanecer o derrota a un jefe.',
  'void': 'Vence a un jefe o elige oro y un fragmento al alba.',
  'iron': 'Pica hierro o busca la recompensa de hierro al alba.',
  'wood': 'Toca un árbol para talarlo.',
  'stone': 'Toca una roca para picarla.',
};

class Formula {
  const Formula(
    this.name,
    this.description,
    this.price, {
    this.seal,
    this.slot = 0,
    this.energy = 0,
    this.delay = 0,
  });
  final String name, description;
  final Map<String, int> price;
  final String? seal;
  final int slot, energy;
  final double delay;
  String get requirement => seal == null ? '' : legends[seal]!.title;
}

// Brew indices also identify bottles in existing campaign saves.
const nectarSlot = 1;
const brews = [
  Formula(
    'Hierbas',
    'Recupera un 32 % de vida al instante. Usa dos hierbas por toma, sin preparar.',
    {'herb': 2},
  ),
  Formula(
    'Néctar',
    'Cura un 20 % y regenera un 4 % por segundo durante 8 s. Útil antes de una incursión.',
    {'herb': 2, 'dew': 1},
  ),
  Formula(
    'Éter',
    'Restaura 65 de energía y reduce en 3 s la recarga de tus tres habilidades normales.',
    {'herb': 1, 'shard': 1},
  ),
  Formula(
    'Furia roja',
    'Durante 18 s, cada ataque de arma suma 12 de daño. El efecto termina al morir.',
    {'ember': 2, 'ichor': 1},
  ),
  Formula(
    'Ámbar',
    'Absorbe hasta un 55 % de tu vida máxima en daño durante 25 s. No se acumula.',
    {'dew': 1, 'ember': 1, 'crystal': 1},
  ),
  Formula(
    'Estigia',
    'Durante 16 s, el primer golpe que te quitaría la vida te deja al 25 % con 2 s de protección.',
    {'ichor': 2, 'void': 1, 'dew': 1},
    seal: 'styx',
  ),
  Formula(
    'Céfiro',
    'Libera de raíces y desarme. Durante 12 s, aviva el fuego incluso en interiores.',
    {'dew': 2, 'shard': 1, 'herb': 2},
    seal: 'persephone',
  ),
];

// Each spell has an immutable slot. Changing a spell never resets that slot's
// cooldown, and every campaign starts with the same four free techniques.
const grimoire = [
  Formula(
    'Escarcha',
    'Congela el suelo a tu alrededor. Frena y daña en un radio de 4 casillas. Combínala con fuego.',
    {'dew': 1, 'crystal': 1},
    energy: 23,
    delay: 6,
  ),
  Formula(
    'Pira',
    'Lanza fuego al rival marcado o más cercano. Si está helado, consume el frío e inflige daño doble.',
    {'ember': 2, 'gold': 5},
    slot: 1,
    energy: 28,
    delay: 7,
  ),
  Formula(
    'Jardín',
    'Cura a tus compañeros, a ti y a las construcciones en pie a 4 casillas o menos.',
    {'dew': 2, 'gold': 7},
    slot: 2,
    energy: 40,
    delay: 18,
    seal: 'persephone',
  ),
  Formula(
    'Laberinto',
    'Interrumpe a los enemigos cercanos y retrasa su siguiente ataque. Un jefe interrumpido recibe daño extra.',
    {'ichor': 2, 'iron': 3},
    energy: 32,
    delay: 10,
    seal: 'crete',
  ),
  Formula(
    'Cadena',
    'Un rayo salta entre cinco enemigos distintos. Con lluvia o tormenta alcanza hasta siete.',
    {'shard': 2, 'divine': 1},
    slot: 1,
    energy: 34,
    delay: 8,
    seal: 'athena',
  ),
  Formula(
    'Sangría',
    'Roba vida a los enemigos que te rodean. Por cada víctima recuperas un 9 %, hasta un máximo del 36 %.',
    {'ichor': 2, 'void': 1},
    slot: 2,
    energy: 30,
    delay: 12,
  ),
  Formula(
    'Cataclismo',
    'Una onda rompe la piedra y envenena a tus rivales. El golpe es más fuerte contra enemigos con más de la mitad de vida.',
    {'ember': 3, 'shard': 2, 'void': 1},
    slot: 3,
    delay: 3,
    seal: 'titans',
  ),
  Formula(
    'Apoteosis',
    'Tu luz castiga al invasor, te hace invulnerable 4 s y restaura el 12 % del altar si está cerca.',
    {'divine': 2, 'shard': 3, 'dew': 2},
    slot: 3,
    delay: 4,
    seal: 'olympus',
  ),
  Formula(
    'Falla',
    'Cubre a los enemigos cercanos de tierra durante 4 s. Usa Pira para convertirla en vidrio ardiente.',
    {'stone': 14, 'ember': 2, 'bronze': 1},
    energy: 24,
    delay: 7,
    seal: 'hephaestus',
  ),
  ...basicArts,
];
const basicArts = [
  Formula(
    'Corte',
    'Golpea a todos los rivales cercanos con tu arma.',
    {},
    energy: 18,
    delay: 3.6,
  ),
  Formula(
    'Rayo',
    'Golpea a un grupo con un rayo divino a distancia.',
    {},
    slot: 1,
    energy: 28,
    delay: 6,
  ),
  Formula(
    'Bálsamo',
    'Cura al menos el 35 % de tu vida al instante.',
    {},
    slot: 2,
    energy: 35,
    delay: 14,
  ),
  Formula(
    'Tempestad',
    'Al cargar la definitiva, arrasa el área con tu afinidad dominante.',
    {},
    slot: 3,
    delay: 2,
  ),
];

const inscriptions = [
  Formula(
    'Invierno',
    'Cada tercer impacto de arma aplica frío durante 3 s. Combínalo con Pira.',
    {'iron': 2, 'dew': 2, 'gold': 4},
  ),
  Formula(
    'Conducto',
    'Recupera 3 de energía al golpear con el arma, una vez por segundo.',
    {'iron': 2, 'shard': 2, 'gold': 5},
  ),
  Formula(
    'Áspid',
    'Cada tercer impacto de arma envenena al enemigo durante 4 s.',
    {'ichor': 2, 'herb': 3, 'iron': 2},
  ),
  Formula(
    'Yunque',
    'Golpear a un enemigo helado o envenenado consume el efecto y causa un 70 % de daño adicional.',
    {'ember': 3, 'gold': 10, 'iron': 4},
    seal: 'hephaestus',
  ),
];

extension Recipes on Simulation {
  int _count(String key) => extra[key] as int? ?? 0;
  void _increment(String key, [int n = 1]) => extra[key] = _count(key) + n;
  String ingredientName(String key) =>
      ingredientNames[key] ?? _labels[key] ?? key;
  int stock(String key) => resources[key] ?? _count('ingredient:$key');
  bool canMake(Formula f) =>
      (f.seal == null || legendSolved(f.seal!)) &&
      f.price.entries.every((e) => stock(e.key) >= e.value);

  bool _make(Formula f) {
    if (_locked || showingBoss || !canMake(f)) return false;
    for (final e in f.price.entries) {
      if (ingredientNames.containsKey(e.key)) {
        _increment('ingredient:${e.key}', -e.value);
      } else {
        resources[e.key] = resources[e.key]! - e.value;
      }
    }
    return true;
  }

  bool spendTideMaterials(Map<String, int> price) =>
      !inDungeon &&
      hp > 0 &&
      price.isNotEmpty &&
      price.entries.every(
        (e) =>
            e.value > 0 &&
            (ingredientNames.containsKey(e.key) ||
                resources.containsKey(e.key)),
      ) &&
      _make(Formula('Marea', '', price, seal: 'hephaestus'));

  String? depositFor(String key) => switch (key) {
    'wood' || 'stone' || 'iron' || 'herb' || 'crystal' => key,
    'dew' => 'herb',
    'ember' => 'iron',
    'shard' => 'crystal',
    _ => null,
  };

  /// Only an explicit tap starts a trip. Use the actual known passable
  /// path and the ordinary harvesting logic instead of revealing more map.
  bool seekMaterial(String key) {
    final kind = depositFor(key);
    if (_locked || showingBoss || inDungeon || kind == null) return false;
    final route = nearestPath(
      (x.round(), y.round()),
      (c) =>
          revealed(c.$1, c.$2) &&
          !_blocked(c) &&
          dist2(x, y, c.$1, c.$2) <= 6400,
      (c) => revealed(c.$1, c.$2) && feature(c.$1, c.$2) == kind,
    );
    if (route.isEmpty) return false;
    _halt();
    _path = route;
    targetX = route.last.$1.toDouble();
    targetY = route.last.$2.toDouble();
    return true;
  }

  void gainIngredient(String key, int amount) {
    if (!ingredientNames.containsKey(key) || amount <= 0 || over) return;
    _increment('ingredient:$key', amount);
    _increment('foundReagents', amount);
  }

  // Pity counters live in the save. Common deposits always move a recipe
  // forward without consuming the wave generator's random sequence.
  String? _gatherReagent(String kind) {
    _increment('gather:$kind');
    final key = switch (kind) {
      'herb' => 'dew',
      'iron' => 'ember',
      'crystal' => 'shard',
      'wood' when _count('gather:wood') % 3 == 0 => 'dew',
      'stone' when _count('gather:stone') % 3 == 0 => 'ember',
      _ => null,
    };
    if (key == null) return null;
    gainIngredient(key, 1);
    return '${ingredientName(key)} +1';
  }

  void _claimEssence(Unit u) {
    if (u.boss) {
      gainIngredient('bronze', 1);
      gainIngredient('shard', 1);
      gainIngredient('ichor', 2);
      _increment('trophy:${u.type}');
    } else if (kills % 8 == 0) {
      gainIngredient('ichor', 1);
      if (kills == 8 && noticeAction == null) {
        notifyAction(
          'Icor +1 · Prepara tu primera mezcla',
          NoticeAction.alchemy,
        );
      }
    }
  }

  int get brewSlot => _count('flask').clamp(0, brews.length - 1);
  int bottles(int index) =>
      index == 0 ? stock('herb') ~/ 2 : _count('brew:$index');
  int get brewCount => bottles(brewSlot);
  String get brewName => brews[brewSlot].name;
  bool brew(int i) {
    if (i < 1 || i >= brews.length || !_make(brews[i])) return false;
    _increment('brew:$i');
    _increment('distilled');
    if (i == nectarSlot) extra['prepNectar'] = true;
    extra['flask'] = i;
    return true;
  }

  bool selectBrew(int i) {
    if (_locked || i < 0 || i >= brews.length || i != 0 && bottles(i) == 0)
      return false;
    extra['flask'] = i;
    return true;
  }

  bool knows(Formula f) =>
      grimoire.contains(f) &&
      (f.price.isEmpty || extra['spell:${f.name}'] == true);
  bool prepareSpell(Formula f) {
    if (_locked ||
        showingBoss ||
        !grimoire.contains(f) ||
        abilities[f.slot] == f.name)
      return false;
    if (!knows(f)) {
      if (!_make(f)) return false;
      extra['spell:${f.name}'] = true;
      _increment('studied');
    }
    abilities[f.slot] = f.name;
    return true;
  }

  Data? get runeWeapon {
    final bag = extra['bag'] as List?;
    return bag
        ?.cast<Data>()
        .where(
          (w) =>
              w['equipped'] == true &&
              w['id'] > 0 &&
              w['id'] < 10 &&
              w['life'] > 0,
        )
        .firstOrNull;
  }

  String get sigil => extra['sigil'] as String? ?? '';
  bool inscribe(Formula f) {
    final weapon = runeWeapon;
    if (weapon == null ||
        !inscriptions.contains(f) ||
        sigil == f.name ||
        !_make(f))
      return false;
    extra['sigil'] = weapon['sigil'] = f.name;
    _increment('engraved');
    return true;
  }
}
