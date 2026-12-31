import 'dart:math';
import '../game/simulation.dart';

const classes = [
  'Puños',
  'Espada',
  'Espada y escudo',
  'Lanza',
  'Arco',
  'Martillo',
  'Dagas dobles',
  'Bastón',
  'Poder divino',
  'Hoja corrupta',
  'Coraza',
  'Amuleto',
  'Reliquia del santuario',
];
const ranks = ['Común', 'Inusual', 'Rara', 'Épica', 'Legendaria', 'Mítica'];
const attributes = [
  'Vitalidad',
  'Fuerza',
  'Agilidad',
  'Resistencia',
  'Ingeniería',
  'Suerte',
  'Inteligencia',
  'Destreza',
];
const attributeHelp = [
  '+8 de vida y regeneración',
  '+2 de daño y capacidad cada 3 puntos',
  '+4 % de velocidad de ataque y más movimiento',
  'Reduce el daño físico',
  'Refuerza trampas y estructuras',
  'Aumenta el botín adicional',
  '+6 de energía y +3 de daño mágico',
  '+2 % de probabilidad de crítico',
];
const sacrifices = [
  '12 de vida máxima',
  '80 de madera y 60 de piedra',
  'Última habilidad adquirida',
  '20 de afinidad divina',
  '20 % de la salud máxima del altar',
  'Maldición del hierro · pierde 3 de defensa',
  'Una pieza épica o superior',
];
const resourcesEs = {
  'wood': 'Madera',
  'stone': 'Piedra',
  'iron': 'Hierro',
  'gold': 'Oro',
  'herb': 'Hierbas',
  'crystal': 'Cristales',
  'void': 'Vacío',
  'divine': 'Esencia',
};
const types = ['Arma', 'Armadura', 'Talismán'];

/// Keep the base equipment IDs. Appearance, durability, trading and existing
/// saves still work with an ordinary hammer, cuirass or amulet.
enum TidePiece {
  mantle(
    10,
    2,
    'Coraza de sal',
    'Los primeros herreros templaban el bronce con agua de mar. Suma 2 de defensa.',
    {'iron': 16, 'crystal': 3, 'bronze': 1},
  ),
  pendant(
    11,
    3,
    'Nudo de Nereo',
    'Guarda el ritmo de las mareas. La réplica tras esquivar dura medio segundo más.',
    {'gold': 32, 'crystal': 5, 'bronze': 1},
  ),
  hammer(
    5,
    4,
    'Rompeolas',
    'Hefesto hundió su yunque para apagar la última fragua del Olimpo. Sus golpes cargados mojan al objetivo durante 4 s. Sigue con Rayo.',
    {'iron': 32, 'crystal': 8, 'divine': 2, 'bronze': 2},
  );

  const TidePiece(this.base, this.rank, this.title, this.story, this.price);
  final int base, rank;
  final String title, story;
  final Map<String, int> price;
  int get day => reinforcementDay(rank);
  static TidePiece? of(Data item) => values
      .where((piece) => item['tide'] == piece.name && item['id'] == piece.base)
      .firstOrNull;
}

String itemTitle(Data item) => TidePiece.of(item)?.title ?? classes[item['id']];

/// Dedications are paid once per piece. Two pieces give a small bonus,
/// three require committing both the weapon and the two equipment slots.
enum Regalia {
  aegis('Atenea', 3, '+3 defensa', '+15 % ingeniería', {
    'iron': 4,
    'gold': 6,
    'crystal': 1,
  }),
  hunt('Artemisa', 4, '+6 % crítico', '+12 % velocidad de ataque', {
    'wood': 12,
    'gold': 8,
    'herb': 3,
  }),
  oracle('Apolo', 6, '+8 magia', '+1 vida por segundo', {
    'divine': 1,
    'crystal': 2,
    'gold': 10,
  });

  const Regalia(this.title, this.day, this.pair, this.full, this.cost);
  final String title, pair, full;
  final int day;
  final Map<String, int> cost;
}

class Workshop {
  Workshop(this.s);
  final Simulation s;
  Data get d => s.extra;
  int value(String key) => d[key] ?? 0;
  List<Data> get bag => (d['bag'] ??= <Data>[]).cast<Data>();

  /// Only new campaigns receive a blade. Reopening or selling the first
  /// sword must not cause the next visit to create another one.
  void equipStarterSword() {
    if (value('created') != 0 || bag.isNotEmpty) return;
    create(1, 0);
    bag.single['power'] = 2;
    equip(bag.single);
  }

  String slot(int n) =>
      types[n < 10
          ? 0
          : n == 10
          ? 1
          : 2];
  Data? equipped(int k) => bag
      .where((e) => e['equipped'] == true && slot(e['id']) == types[k])
      .firstOrNull;
  int get space => 6 + value('bagUp') * 3 + value('Fuerza') ~/ 3;
  // Reading a hint must not initialize the bag in a new campaign.
  bool get bagFull => ((d['bag'] as List?)?.length ?? 0) >= space;
  int get points =>
      3 * (s.level - 1) - attributes.fold<int>(0, (sum, k) => sum + value(k));
  Regalia? dedication(Data entry) =>
      Regalia.values.where((e) => e.name == entry['dedication']).firstOrNull;
  int setCount(Regalia set) => bag
      .where(
        (e) =>
            e['equipped'] == true &&
            e['life'] > 0 &&
            e['dedication'] == set.name,
      )
      .length;
  String dedicate(Data entry, Regalia set) {
    if (TidePiece.of(entry) != null) return 'Esta pieza pertenece a la Marea';
    if (!bag.contains(entry) ||
        entry['life'] <= 0 ||
        s.over ||
        s.respawn > 0 ||
        s.choices.isNotEmpty)
      return 'Necesitas una pieza en buen estado';
    if (s.day < set.day) return 'Disponible el día ${set.day}';
    if (dedication(entry) != null) return 'Esta pieza ya tiene una dedicación';
    if (!pay(set.cost)) return 'Te faltan materiales';
    entry['dedication'] = set.name;
    refresh();
    return 'Pieza consagrada a ${set.title}';
  }

  bool pay(Map<String, int> price) {
    if (price.entries.any((p) => s.resources[p.key]! < p.value)) return false;
    for (final e in price.entries) {
      s.resources[e.key] = s.resources[e.key]! - e.value;
    }
    return true;
  }

  void allocate(String k) {
    if (points <= 0 || !attributes.contains(k)) return;
    d[k] = value(k) + 1;
    if (k == 'Vitalidad') {
      s.maxHp += 8;
      s.hp += 8;
    }
    if (k == 'Inteligencia') {
      s.maxEnergy += 6;
      s.energy += 6;
    }
    refresh();
  }

  void refresh() {
    final weapon = equipped(0);
    final w = weapon == null || weapon['life'] == 0 ? null : weapon;
    final int id = w?['id'] ?? 0;
    final int bonus = w?['power'] ?? 0;
    final tides = {
      for (final item in bag)
        if (item['equipped'] == true && item['life'] > 0)
          if (TidePiece.of(item) case final TidePiece piece) piece,
    };
    d['forgeSet'] = tides.length;
    d['breakerHammer'] = tides.contains(TidePiece.hammer);
    d['counterCharm'] = tides.contains(TidePiece.pendant);
    final int accessory = equipped(2)?['power'] ?? 0;
    final int defense = equipped(1)?['power'] ?? 0;
    final aegis = setCount(Regalia.aegis),
        hunt = setCount(Regalia.hunt),
        oracle = setCount(Regalia.oracle);
    d['weapon'] = classes[id];
    d['sigil'] = w?['sigil'] ?? '';
    d['bonusDamage'] =
        value('Fuerza') * 2 +
        bonus +
        value('pacts') * 4 +
        (id == 5
            ? 18
            : id == 9
            ? 16
            : 0);
    d['haste'] =
        value('Agilidad') * 4 +
        (hunt >= 3 ? 12 : 0) +
        (id == 6
            ? 38
            : id == 5
            ? -30
            : 0);
    d['armor'] =
        value('Resistencia') +
        (tides.contains(TidePiece.mantle) ? 2 : 0) +
        (aegis >= 2 ? 3 : 0) +
        defense ~/ 2 +
        (id == 2 ? 4 : 0) -
        3 * value('curse');
    d['magic'] =
        value('Inteligencia') * 3 +
        (oracle >= 2 ? 8 : 0) +
        accessory +
        ([7, 8].contains(id) ? bonus : 0);
    d['regen'] = value('Vitalidad') * .12 + (oracle >= 3 ? 1 : 0);
    d['crit'] =
        value('Destreza') * 2 + (id == 6 ? 12 : 0) + (hunt >= 2 ? 6 : 0);
    d['engineering'] = value('Ingeniería') * 5 + (aegis >= 3 ? 15 : 0);
    d['luck'] = value('Suerte') * 3;
    final int rank = w?['rank'] ?? 0;
    d['range'] = switch (id) {
      3 => 2.7,
      4 => 4.5 + .4 * rank,
      7 || 8 => 4.5 + .2 * rank,
      _ => 1.75,
    };
  }

  void _settleWear() {
    final hits = value('hits');
    if (hits != value('wear')) {
      final w = equipped(0);
      if (w != null && w['life'] > 0) {
        final spent = min(w['life'] as int, hits - value('wear'));
        w['life'] -= spent;
        if (w['id'] == 9 && s.hp > 0 && s.respawn <= 0)
          s.hp = max(1.0, s.hp - spent);
        if (w['life'] == 0) {
          s.notifyAction('Arma rota', NoticeAction.repair);
          refresh();
        }
      }
      d['wear'] = hits;
    }
  }

  void tick() {
    _settleWear();
    for (final k in ['relics', 'chests']) {
      if (value(k) > value('claimed$k') && bag.length < space) {
        final i = value('claimed$k') + 1;
        final r = Random(s.seed + i * 351);
        if (k == 'relics') {
          // A fully cleared dungeon earns one extra tier, not an automatic
          // mythical item from the dungeon next to the starting altar.
          create(12, min(ranks.length - 1, _availableRank + 1));
        } else {
          final luck = min(15, value('Suerte'));
          final roll = r.nextInt(100) + luck;
          final rank = switch (roll) {
            >= 99 => 5,
            >= 94 => 4,
            >= 84 => 3,
            >= 65 => 2,
            >= 36 => 1,
            _ => 0,
          };
          create(_lootType(r), min(rank, _availableRank));
        }
        d['claimed$k'] = i;
        s.notifyAction(
          'Hallazgo · ${classes[bag.last['id']]} · ${ranks[bag.last['rank']]}',
          NoticeAction.equipment,
        );
      }
    }
  }

  int get _availableRank {
    for (int i = ranks.length - 1; i > 0; i--) {
      if (s.day >= reinforcementDay(i)) return i;
    }
    return 0;
  }

  int _lootType(Random r) {
    // Mundane pieces come first. The celestial and corrupted weapons must
    // be forged with their respective essences until the first boss falls.
    if (s.day >= reinforcementDay(2)) return 1 + r.nextInt(11);
    const common = [1, 2, 3, 4, 5, 6, 7, 10, 11];
    return common[r.nextInt(common.length)];
  }

  void create(int id, int rank) {
    final i = value('created') + 1;
    final r = Random(s.seed + i * 101 + id);
    d['created'] = i;
    bag.add(<String, dynamic>{
      'id': id,
      'rank': rank,
      'power': 4 + rank * 4 + r.nextInt(5),
      'life': 100,
      'equipped': false,
    });
  }

  void equip(Data item) {
    if (!bag.contains(item)) return;
    _settleWear();
    final on = item['equipped'] as bool;
    for (final e in bag) {
      if (slot(e['id']) == slot(item['id'])) e['equipped'] = false;
    }
    item['equipped'] = !on;
    refresh();
  }

  Map<String, int> recipe(int id) => {
    'wood': id == 4 ? 18 : 10,
    'iron': switch (id) {
      2 || 5 || 10 => 12,
      8 || 9 => 14,
      1 || 4 => 6,
      _ => 8,
    },
    if (id == 8) 'divine': 3,
    if (id == 9) 'void': 3,
    if (id == 7 || id == 11) 'crystal': 4,
  };
  String craft(int id) {
    if (id <= 0 || id >= 12) return 'Plano desconocido';
    if (bagFull) return 'Amplía tu mochila o vende una pieza';
    if (!pay(recipe(id))) return 'Te faltan materiales';
    create(id, 0);
    // create() also handles loot and the starter sword.
    d['lesson:forge'] = true;
    s.gainXp(6);
    if (equipped(types.indexOf(slot(id))) == null) equip(bag.last);
    return 'Has forjado ${classes[id]}';
  }

  String? tideLock(TidePiece piece) {
    if (!s.legendSolved('hephaestus')) return 'Restaura el yunque de Hefesto';
    if (bag.any((item) => TidePiece.of(item) == piece)) return 'En tu mochila';
    if (s.day < piece.day) return 'Disponible el día ${piece.day}';
    return null;
  }

  String forgeTide(TidePiece piece) {
    final reason = tideLock(piece);
    if (reason != null) return reason;
    if (bagFull) return 'Necesitas espacio en la mochila';
    if (!s.spendTideMaterials(piece.price))
      return 'Revisa los materiales o vuelve al exterior';
    create(piece.base, piece.rank);
    bag.last['tide'] = piece.name;
    d['lesson:forge'] = true;
    if (equipped(types.indexOf(slot(piece.base))) == null) equip(bag.last);
    s.recordMilestone('Forjaste ${piece.title}.');
    s.gainXp(12);
    return 'Has forjado ${piece.title}';
  }

  int improveDay(Data e) => reinforcementDay((e['rank'] as int) + 1);

  Map<String, int> improveCost(Data e) {
    final n = (e['rank'] as int) + 1;
    return {'iron': 6 * n + 2, 'crystal': 2 * n};
  }

  String improve(Data e) {
    if (!bag.contains(e) || e['rank'] >= 5) return 'Rango máximo';
    _settleWear();
    final unlock = improveDay(e);
    if (s.day < unlock) return 'Mejora disponible al amanecer del día $unlock';
    final n = (e['rank'] as int) + 1;
    if (!pay(improveCost(e))) return 'Te faltan materiales';
    e['power'] += 4;
    e['rank'] = n;
    e['life'] = 100;
    refresh();
    s.gainXp(8);
    return 'Mejora completada';
  }

  String repair(Data e) {
    _settleWear();
    if (!bag.contains(e) || e['life'] == 100) return 'La pieza está intacta';
    if (!pay({'iron': 2})) return 'Necesitas 2 de hierro';
    e['life'] = 100;
    refresh();
    return 'Arma reparada';
  }

  String expand(bool tools) {
    if (!pay(tools ? {'wood': 25, 'iron': 6} : {'gold': 35, 'herb': 4}))
      return 'Te faltan recursos';
    final k = tools ? 'tools' : 'bagUp';
    d[k] = value(k) + 1;
    return tools
        ? 'Herramientas más rápidas y productivas'
        : 'Mochila ampliada';
  }

  bool get trader =>
      !s.night &&
      !s.inDungeon &&
      (s.day == 1 || value('village') > 0 || Random(s.seed + s.day).nextBool());
  bool get rareTrader => s.day % 5 == 0;
  int get pieceRank => min(rareTrader ? 4 : 2, _availableRank);
  int get piecePrice => const [36, 52, 76, 110, 160][pieceRank];

  List<(String, int, int)> get offers {
    final r = Random(s.seed + s.day * 711);
    final list = ['wood', 'stone', 'iron', 'herb', 'crystal']..shuffle(r);
    return [
      for (final k in list.take(3))
        (
          k,
          switch (k) {
            'crystal' => 1,
            'herb' || 'iron' => 3,
            _ => 6,
          },
          k == 'crystal' ? 18 : 11 + r.nextInt(5),
        ),
    ];
  }

  String buy(int i) {
    if (!trader) return 'El mercader ya se fue';
    if (i < 0 || i > 3) return 'Producto no disponible';
    if (i == 3) {
      if (bag.length >= space) return 'No hay espacio en la mochila';
      if (d['purchase'] == s.day) return 'Agotado por hoy';
      if (!pay({'gold': piecePrice})) return 'Oro insuficiente';
      create(_lootType(Random(s.seed + s.day)), pieceRank);
      d['purchase'] = s.day;
      return 'Adquiriste ${classes[bag.last['id']]}';
    }
    final offer = offers[i];
    if (!pay({'gold': offer.$3})) return 'Oro insuficiente';
    s.gain(offer.$1, offer.$2);
    return 'Compra completada';
  }

  String sell(Data item) {
    if (!trader || !bag.contains(item) || item['equipped'] == true)
      return 'Desequipa la pieza para venderla';
    bag.remove(item);
    s.gain('gold', 7 + 9 * (item['rank'] as int));
    return 'Venta completada';
  }

  String errand() {
    if (!trader || d['errand'] == s.day) return 'Ya completaste el encargo';
    if (!pay({'herb': 5, 'iron': 3}))
      return 'Necesitas 5 hierbas y 3 de hierro';
    d['errand'] = s.day;
    s.gain('gold', 28);
    s.gain('divine', 1);
    s.gainXp(20);
    return 'El pueblo recibe las provisiones';
  }

  bool offer(int i) {
    if (s.over ||
        s.inDungeon ||
        s.respawn > 0 ||
        i < 0 ||
        i >= sacrifices.length)
      return false;
    switch (i) {
      case 0:
        if (s.maxHp <= 32) return false;
        s.maxHp -= 12;
        s.hp = min(s.hp, s.maxHp);
      case 1:
        if (!pay({'wood': 80, 'stone': 60})) return false;
      case 2:
        if (!s.sacrificeSkill()) return false;
      case 3:
        if (s.affinity < 20 || s.affinity == 100) return false;
      case 4:
        if (s.altarHp <= s.altarMax * .2) return false;
        s.altarHp -= s.altarMax * .2;
      case 5:
        if (value('curse') >= 3) return false;
        d['curse'] = value('curse') + 1;
      case 6:
        final e = bag
            .where((e) => e['rank'] >= 3 && e['equipped'] == false)
            .firstOrNull;
        if (e == null) return false;
        bag.remove(e);
    }
    d['pacts'] = value('pacts') + 1;
    s.changeAffinity(i == 3 ? -20 : -12);
    s.gain('void', 2);
    refresh();
    if (value('pacts') % 3 == 0) s.summonBoss();
    return true;
  }
}
