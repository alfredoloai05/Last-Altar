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

class Workshop {
  Workshop(this.s);
  final Simulation s;
  Data get d => s.extra;
  int value(String key) => d[key] ?? 0;
  List<Data> get bag => (d['bag'] ??= <Data>[]).cast<Data>();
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
  int get points =>
      3 * (s.level - 1) - attributes.fold<int>(0, (sum, k) => sum + value(k));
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
    final int accessory = equipped(2)?['power'] ?? 0;
    final int defense = equipped(1)?['power'] ?? 0;
    d['weapon'] = classes[id];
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
        (id == 6
            ? 38
            : id == 5
            ? -30
            : 0);
    d['armor'] =
        value('Resistencia') +
        defense ~/ 2 +
        (id == 2 ? 4 : 0) -
        3 * value('curse');
    d['magic'] =
        value('Inteligencia') * 3 +
        accessory +
        ([7, 8].contains(id) ? bonus : 0);
    d['regen'] = value('Vitalidad') * .12;
    d['crit'] = value('Destreza') * 2 + (id == 6 ? 12 : 0);
    d['engineering'] = value('Ingeniería') * 5;
    d['luck'] = value('Suerte') * 3;
    d['range'] = switch (id) {
      3 => 2.7,
      4 => 6.5,
      7 || 8 => 5.5,
      _ => 1.75,
    };
  }

  void tick() {
    final hits = value('hits');
    if (hits != value('wear')) {
      final w = equipped(0);
      if (w != null && w['life'] > 0) {
        final spent = min(w['life'] as int, hits - value('wear'));
        w['life'] -= spent;
        if (w['id'] == 9 && s.hp > 0 && s.respawn <= 0)
          s.hp = max(1.0, s.hp - spent);
        if (w['life'] == 0) {
          s.message = 'Arma rota · repárala en Equipo';
          refresh();
        }
      }
      d['wear'] = hits;
    }
    for (final k in ['relics', 'chests']) {
      if (value(k) > value('claimed$k') && bag.length < space) {
        final i = value('claimed$k') + 1;
        final r = Random(s.seed + i * 351);
        if (k == 'relics') {
          create(12, 5);
        } else {
          final luck = min(15, value('Suerte'));
          final roll = r.nextInt(100) + luck;
          create(
            1 + r.nextInt(11),
            roll >= 99
                ? 5
                : roll >= 94
                ? 4
                : roll >= 84
                ? 3
                : roll >= 65
                ? 2
                : roll >= 36
                ? 1
                : 0,
          );
        }
        d['claimed$k'] = i;
        s.message =
            'Hallazgo · ${classes[bag.last['id']]} · ${ranks[bag.last['rank']]}';
      }
    }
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
    final on = item['equipped'] as bool;
    for (final e in bag) {
      if (slot(e['id']) == slot(item['id'])) e['equipped'] = false;
    }
    item['equipped'] = !on;
    refresh();
  }

  Map<String, int> recipe(int id) => {
    'wood': 8,
    'iron': id == 10 ? 8 : 4,
    if (id == 8) 'divine': 2,
    if (id == 9) 'void': 2,
    if (id == 7 || id == 11) 'crystal': 3,
  };
  String craft(int id) {
    if (id <= 0 || id >= 12) return 'Plano desconocido';
    if (bag.length >= space) return 'Amplía tu mochila o vende una pieza';
    if (!pay(recipe(id))) return 'Te faltan materiales';
    create(id, 0);
    s.gainXp(12);
    if (equipped(types.indexOf(slot(id))) == null) equip(bag.last);
    return 'Has forjado ${classes[id]}';
  }

  String improve(Data e) {
    if (!bag.contains(e) || e['rank'] >= 5) return 'Rango máximo';
    final n = (e['rank'] as int) + 1;
    if (!pay({'iron': 4 * n, 'crystal': n})) return 'Te faltan materiales';
    e['power'] += 4;
    e['rank'] = n;
    e['life'] = 100;
    refresh();
    s.gainXp(8);
    return 'Mejora completada';
  }

  String repair(Data e) {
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
  List<(String, int, int)> get offers {
    final r = Random(s.seed + s.day * 711);
    final list = ['wood', 'stone', 'iron', 'herb', 'crystal']..shuffle(r);
    return [
      for (final k in list.take(3))
        (k, k == 'crystal' ? 2 : 8, k == 'crystal' ? 18 : 9 + r.nextInt(5)),
    ];
  }

  String buy(int i) {
    if (!trader) return 'El mercader ya se fue';
    if (i < 0 || i > 3) return 'Producto no disponible';
    if (i == 3) {
      if (bag.length >= space) return 'No hay espacio en la mochila';
      if (d['purchase'] == s.day) return 'Agotado por hoy';
      if (!pay({'gold': rareTrader ? 140 : 42})) return 'Oro insuficiente';
      create(1 + Random(s.seed + s.day).nextInt(11), rareTrader ? 4 : 2);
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
