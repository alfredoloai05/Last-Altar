typedef Data = Map<String, dynamic>;

/// One bond per individual, including when two companions share a species.
/// No ledger survives the death of a companion.
class Bond {
  // Stable within one campaign, even when two animals have the same name.
  int id = 0;
  String name = '';
  int trust = 0, lastCare = 0, lastTraining = 0;
  bool armor = false, charm = false;
  double cooldown = 0;

  Bond();

  Bond.fromJson(Data data)
    : id = data['id'] ?? 0,
      name = data['name'],
      trust = data['trust'],
      lastCare = data['care'],
      lastTraining = data['trained'],
      armor = data['armor'],
      charm = data['charm'],
      cooldown = (data['cooldown'] as num).toDouble();

  Data toJson() => {
    'id': id,
    'name': name,
    'trust': trust,
    'care': lastCare,
    'trained': lastTraining,
    'armor': armor,
    'charm': charm,
    'cooldown': cooldown,
  };
}

/// The boss carries its own battlefield across a save or an expedition.
/// The centre is the last announced (tx, ty), frozen until the field fades.
class SiegeState {
  double field = 0, opening = 0;
  bool interrupted = false;
  String? shade;

  SiegeState();
  SiegeState.fromJson(Data data)
    : field = (data['field'] as num).toDouble(),
      opening = (data['opening'] as num).toDouble(),
      interrupted = data['interrupted'],
      shade = data['shade'];

  Data toJson() => {
    'field': field,
    'opening': opening,
    'interrupted': interrupted,
    if (shade != null) 'shade': shade,
  };
}

class Unit {
  Bond? bond;
  SiegeState? siege;
  bool raised = false;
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
  // A primer belongs to the specific victim. Its remaining time is frozen
  // when this unit leaves the active world during an expedition.
  String trace = '';
  double traceLeft = 0;
  int phase = 1, pendingPhase = 1;
  // Warning and impact share their positions even after a mid-charge save.
  Iterable<(double, double)> get flanks sync* {
    if (!boss || phase < 2) return;
    final side = pattern.isEven ? 4.1 : -4.1;
    final (dx, dy) = switch (type) {
      'hydra' || 'abyss' => (side * .707, side * .707),
      'medusa' || 'hades' => (side * .707, -side * .707),
      _ => pattern % 3 == 0 ? (0.0, side) : (side, 0.0),
    };
    yield (tx + dx, ty + dy);
    if (phase >= 3) yield (tx - dx, ty - dy);
  }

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
  bool get enraged => boss && (phase >= 3 || hp < maxHp * .25);
  String get species => names[type] ?? type;
  String get title => bond?.name.isNotEmpty == true ? bond!.name : species;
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
    'poseidon': 'Poseidón',
    'zeus': 'Eco de Zeus',
  };
  Data toJson() => {
    'type': type,
    'x': x,
    'y': y,
    'hp': hp,
    'maxHp': maxHp,
    'friendly': friendly,
    if (bond != null) 'bond': bond!.toJson(),
    if (siege != null) 'siege': siege!.toJson(),
    if (raised) 'raised': true,
    'boss': boss,
    'guardian': guardian,
    'rank': rank,
    'order': order,
    'state': state,
    'active': active,
    'cd': cd,
    'slow': slow,
    'poison': poison,
    if (traceLeft > 0) ...{'trace': trace, 'traceLeft': traceLeft},
    'dx': dirX,
    'dy': dirY,
    'wind': wind,
    'special': special,
    'tx': tx,
    'ty': ty,
    'pattern': pattern,
    if (phase > 1) 'phase': phase,
    if (pendingPhase > phase) 'pendingPhase': pendingPhase,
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
        ..bond = j['bond'] == null ? null : Bond.fromJson(j['bond'])
        ..siege = j['siege'] == null ? null : SiegeState.fromJson(j['siege'])
        ..raised = j['raised'] ?? false
        ..guardian = j['guardian'] ?? false
        ..order = j['order']
        ..state = j['state']
        ..active = j['active']
        ..cd = j['cd']
        ..slow = j['slow']
        ..poison = j['poison']
        ..trace = j['trace'] ?? ''
        ..traceLeft = j['traceLeft'] ?? 0.0
        ..dirX = j['dx']
        ..dirY = j['dy']
        ..wind = j['wind']
        ..special = j['special']
        ..tx = j['tx']
        ..ty = j['ty']
        ..phase = j['phase'] ?? 1
        ..pendingPhase = j['pendingPhase'] ?? 1
        ..pattern = j['pattern'];
}

class Structure {
  String type, blessing = '';
  // Keeping the post on the building releases its worker on destruction.
  String? worker;
  // Last real delivery, including partial harvests when the pantry fills.
  ({int amount, int day})? lastBatch;
  final int x, y;
  int level = 1;
  // View signal for paid repairs only. A restored structure starts at zero.
  int repairSerial = 0;
  double hp, maxHp, cd = 0, wear = 0;
  Structure(this.type, this.x, this.y, double health)
    : hp = health,
      maxHp = health;
  bool get tower =>
      const {'archer', 'poison', 'catapult', 'divine', 'void'}.contains(type);
  bool get factory => const {
    'sawmill',
    'mine',
    'quarry',
    'garden',
    'prism',
    'farm',
  }.contains(type);
  bool get trap => const {'gas', 'spikes', 'frost', 'bomb'}.contains(type);
  bool get defensive => tower || trap || type == 'wall' || type == 'gate';
  Data toJson() => {
    'type': type,
    'x': x,
    'y': y,
    'level': level,
    'hp': hp,
    'maxHp': maxHp,
    'cd': cd,
    'blessing': blessing,
    if (worker != null) 'worker': worker,
    if (lastBatch case final batch?) 'batch': [batch.amount, batch.day],
    'wear': wear,
  };
  factory Structure.fromJson(Data j) =>
      Structure(j['type'], j['x'], j['y'], j['maxHp'])
        ..hp = j['hp']
        ..level = j['level']
        ..cd = j['cd']
        ..blessing = j['blessing']
        ..worker = j['worker']
        ..lastBatch = switch (j['batch']) {
          [int amount, int day] => (amount: amount, day: day),
          _ => null,
        }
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
            charged: j['charged'] ?? false,
            execution: j['execution'] ?? false,
          );
    return shot..life = j['life'];
  }
}

/// The attack has already resolved. This carries the pose and impact through
/// animation and saves, even if that strike broke the equipped weapon.
class HeroStrike extends Shot {
  final String weapon;
  final int combo;
  final bool critical, charged, execution;
  bool get landed => combo != 0;
  bool get melee => type == 'hit' || type == 'void';
  // Presentation only. Health and rewards have already been resolved.
  double get contactFraction => melee ? .18 : .625;
  bool get heavy =>
      charged || execution || critical || combo == 3 || weapon == 'Martillo';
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
    this.charged = false,
    this.execution = false,
  }) : super.fromHero(type, x, y, tx, ty, seconds);

  @override
  Data toJson() => {
    ...super.toJson(),
    'weapon': weapon,
    'combo': combo,
    'critical': critical,
    if (charged) 'charged': true,
    if (execution) 'execution': true,
  };
}

/// A short visual echo, never a projectile. It cannot deal damage or award a
/// second kill. Storing coordinates instead of a Unit lets the target despawn.
class CombatImpact {
  const CombatImpact(
    this.x,
    this.y,
    this.time,
    this.room,
    this.damage, {
    this.critical = false,
    this.execution = false,
    this.hero = false,
    this.corpse,
    this.mirror = false,
    this.element = 'hit',
    this.boss = false,
    this.exposed = false,
    this.impulse = 0,
    this.delay = 0,
  });

  final double x, y, time;
  final int room, damage;
  final bool critical, execution, hero, mirror;
  final String element;
  final bool boss, exposed;
  final double impulse, delay;
  final String? corpse;
  static const lifetime = .72;
}
