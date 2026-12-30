typedef Data = Map<String, dynamic>;

class Unit {
  String type, order = 'Seguir', state = 'advance';
  bool active = true, guardian = false, friendly, boss;
  double x,
      y,
      hp,
      maxHp,
      cd = 0,
      slow = 0,
      poison = 0,
      dirX = 0,
      dirY = 1,
      wind = 0,
      special = 3,
      tx = 0,
      ty = 0;
  int rank, pattern = 0;
  Unit(
    this.type,
    this.x,
    this.y,
    double health, {
    this.friendly = false,
    this.boss = false,
    this.rank = 1,
  }) : hp = health,
       maxHp = health;
  bool get flying => type == 'harpy';
  bool get enraged => boss && hp < maxHp * .25;
  String get title => names[type] ?? type;
  static const names = {
    'wolf': 'Lobo',
    'eagle': 'Águila',
    'lion': 'León',
    'cerberus': 'Cerbero',
    'phoenix': 'Fénix',
    'skeleton': 'Hoplita',
    'archer': 'Arquero',
    'harpy': 'Arpía',
    'golem': 'Guardián',
    'healer': 'Sacerdote',
    'warlock': 'Cultista',
    'ram': 'Demoledor',
    'sapper': 'Infiltrado',
    'summoner': 'Invocador',
    'bomber': 'Explosivo',
    'runner': 'Sabueso',
    'hydra': 'Hidra',
    'titan': 'Cronos',
    'abyss': 'Vacío Primordial',
    'minotaur': 'Minotauro',
    'medusa': 'Medusa',
    'hades': 'Hades',
  };
  Data toJson() => {
    'type': type,
    'x': x,
    'y': y,
    'hp': hp,
    'maxHp': maxHp,
    'friendly': friendly,
    'boss': boss,
    'guardian': guardian,
    'rank': rank,
    'order': order,
    'state': state,
    'active': active,
    'cd': cd,
    'slow': slow,
    'poison': poison,
    'dx': dirX,
    'dy': dirY,
    'wind': wind,
    'special': special,
    'tx': tx,
    'ty': ty,
    'pattern': pattern,
  };
  factory Unit.fromJson(Data j) =>
      Unit(
          j['type'],
          j['x'],
          j['y'],
          j['maxHp'],
          friendly: j['friendly'],
          boss: j['boss'],
          rank: j['rank'],
        )
        ..hp = j['hp']
        ..guardian = j['guardian'] ?? false
        ..order = j['order']
        ..state = j['state']
        ..active = j['active']
        ..cd = j['cd']
        ..slow = j['slow']
        ..poison = j['poison']
        ..dirX = j['dx']
        ..dirY = j['dy']
        ..wind = j['wind']
        ..special = j['special']
        ..tx = j['tx']
        ..ty = j['ty']
        ..pattern = j['pattern'];
}

class Structure {
  String type, blessing = '';
  final int x, y;
  int level = 1;
  double hp, maxHp, cd = 0, wear = 0;
  Structure(this.type, this.x, this.y, double health)
    : hp = health,
      maxHp = health;
  bool get tower =>
      const {'archer', 'poison', 'catapult', 'divine', 'void'}.contains(type);
  bool get factory =>
      const {'sawmill', 'mine', 'quarry', 'garden', 'prism'}.contains(type);
  bool get trap => const {'gas', 'spikes', 'frost', 'bomb'}.contains(type);
  Data toJson() => {
    'type': type,
    'x': x,
    'y': y,
    'level': level,
    'hp': hp,
    'maxHp': maxHp,
    'cd': cd,
    'blessing': blessing,
    'wear': wear,
  };
  factory Structure.fromJson(Data j) =>
      Structure(j['type'], j['x'], j['y'], j['maxHp'])
        ..hp = j['hp']
        ..level = j['level']
        ..cd = j['cd']
        ..blessing = j['blessing']
        ..wear = j['wear'];
}

class Shot {
  String type;
  double x, y, tx, ty, life, total;
  // Transient identity for animation. Save files keep just the trajectory
  // and remaining lifetime, even if the attacker is already gone.
  final Unit? source;
  final bool byHero;
  Shot(
    this.type,
    this.x,
    this.y,
    this.tx,
    this.ty, [
    double seconds = .24,
    this.source,
    this.byHero = false,
  ]) : life = seconds,
       total = seconds;
  Shot.fromHero(
    String type,
    double x,
    double y,
    double tx,
    double ty, [
    double seconds = .24,
  ]) : this(type, x, y, tx, ty, seconds, null, true);
  Shot.fromUnit(
    String type,
    Unit unit,
    double tx,
    double ty, [
    double seconds = .24,
  ]) : this(type, unit.x, unit.y, tx, ty, seconds, unit);
  Data toJson() => {
    'type': type,
    'x': x,
    'y': y,
    'tx': tx,
    'ty': ty,
    'total': total,
    'life': life,
    if (byHero && this is! HeroStrike) 'byHero': true,
  };
  factory Shot.fromJson(Data j) {
    final shot = j['weapon'] == null
        ? Shot(
            j['type'],
            j['x'],
            j['y'],
            j['tx'],
            j['ty'],
            j['total'],
            null,
            j['byHero'] ?? false,
          )
        : HeroStrike(
            j['type'],
            j['x'],
            j['y'],
            j['tx'],
            j['ty'],
            seconds: j['total'],
            weapon: j['weapon'],
            combo: j['combo'],
            critical: j['critical'],
          );
    return shot..life = j['life'];
  }
}

/// The attack has already resolved. This carries the pose and impact through
/// animation and saves, even if that strike broke the equipped weapon.
class HeroStrike extends Shot {
  final String weapon;
  final int combo;
  final bool critical;
  bool get landed => combo != 0;
  bool get melee => type == 'hit' || type == 'void';
  HeroStrike(
    String type,
    double x,
    double y,
    double tx,
    double ty, {
    required double seconds,
    required this.weapon,
    required this.combo,
    required this.critical,
  }) : super.fromHero(type, x, y, tx, ty, seconds);

  @override
  Data toJson() => {
    ...super.toJson(),
    'weapon': weapon,
    'combo': combo,
    'critical': critical,
  };
}
