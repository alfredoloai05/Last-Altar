part of 'simulation.dart';

/// Ranks are earned in this order, never inferred from the campaign clock.
/// Each floor includes the previous infrastructure and service requirements.
enum CityRank {
  camp('Campamento'),
  village('Aldea', people: 2, trades: 1, defenses: 1, goals: 1),
  fort(
    'Fuerte',
    people: 4,
    trades: 2,
    defenses: 3,
    guards: 1,
    goals: 4,
    bosses: 1,
  ),
  town(
    'Villa amurallada',
    people: 6,
    trades: 2,
    defenses: 6,
    guards: 2,
    walls: 4,
    goals: 5,
    bosses: 2,
    decisions: 2,
  ),
  city(
    'Ciudad',
    people: 9,
    trades: 3,
    defenses: 9,
    guards: 3,
    walls: 6,
    goals: 6,
    bosses: 4,
    decisions: 4,
    seals: 1,
  ),
  sanctuary(
    'Santuario',
    people: 12,
    trades: 4,
    defenses: 12,
    guards: 3,
    walls: 8,
    goals: 8,
    bosses: 8,
    decisions: 7,
    seals: 3,
  ),
  kingdom(
    'Reino',
    people: 16,
    trades: 5,
    defenses: 16,
    guards: 4,
    walls: 10,
    goals: 10,
    bosses: 12,
    decisions: 10,
    seals: 5,
  );

  const CityRank(
    this.label, {
    this.people = 0,
    this.trades = 0,
    this.defenses = 0,
    this.guards = 0,
    this.walls = 0,
    this.goals = 0,
    this.bosses = 0,
    this.decisions = 0,
    this.seals = 0,
  });
  final String label;
  final int people,
      trades,
      defenses,
      guards,
      walls,
      goals,
      bosses,
      decisions,
      seals;
}

enum CityPolicy {
  workshops('Talleres'),
  bastions('Baluartes');

  const CityPolicy(this.label);
  final String label;
  static const pantry = 2, wear = 5, walls = 3;
  String get benefit => switch (this) {
    workshops =>
      'Despensa para $pantry raciones más y −$wear % de desgaste por lote.',
    bastions => '−$walls % de daño recibido por muros y puertas.',
  };
}

class CityNeed {
  const CityNeed(this.label, this.hint, this.icon, this.current, this.target);
  final String label, hint, icon;
  final int current, target;
  bool get met => current >= target;
}

/// A foundation plan keeps values, never references to live buildings.
typedef CitySite = ({String type, int x, int y, int level});

class CityMilestone {
  const CityMilestone._({
    required this.rank,
    required this.policy,
    required this.day,
    required this.population,
    required this.buildings,
    required this.affinity,
    required this.style,
    required this.sites,
  });

  static const radius = 8;
  static const _capacity = (2 * radius + 1) * (2 * radius + 1);
  final CityRank rank;
  final CityPolicy policy;
  final int day, population, buildings, affinity, style;
  // Only the plan is cropped. Population and building counts are citywide.
  final List<CitySite> sites;

  // A missing or damaged plan should never affect the charter or fabricate
  // an earlier layout using this campaign's current buildings.
  static CityMilestone? _read(CityRank rank, CityPolicy policy, Object? data) {
    if (data case {
      'day': int day,
      'population': int population,
      'buildings': int buildings,
      'affinity': int affinity,
      'style': int style,
      'sites': List rows,
    }) {
      if (day < 1 ||
          population < 0 ||
          population > Settler.values.length ||
          affinity.abs() > 100 ||
          buildings < rows.length ||
          rows.length > _capacity) {
        return null;
      }
      final occupied = <Cell>{};
      final sites = <CitySite>[];
      for (final row in rows) {
        if (row case [String type, int x, int y, int level]) {
          if (x.abs() > radius ||
              y.abs() > radius ||
              !buildingNames.containsKey(type) ||
              (type == 'altar') != (x == 0 && y == 0) ||
              !occupied.add((x, y)) ||
              level < 1 ||
              level > (type == 'altar' ? 10 : 5)) {
            return null;
          }
          sites.add((type: type, x: x, y: y, level: level));
        } else {
          return null;
        }
      }
      if (occupied.contains((0, 0))) {
        return CityMilestone._(
          rank: rank,
          policy: policy,
          day: day,
          population: population,
          buildings: buildings,
          affinity: affinity,
          style: style,
          sites: List.unmodifiable(sites),
        );
      }
    }
    return null;
  }
}

extension CityGrowth on Simulation {
  // A single, ordered receipt per promotion. Bonuses derive from the same
  // receipts on every load, so reopening a slot cannot reapply a reward.
  List<CityPolicy> get cityChoices {
    final raw = extra['cityCharter'];
    if (raw is! List) return const [];
    final result = <CityPolicy>[];
    for (final item in raw.take(CityRank.values.length - 1)) {
      final policy = CityPolicy.values
          .where((policy) => policy.name == item)
          .firstOrNull;
      if (policy == null) break;
      result.add(policy);
    }
    return List.unmodifiable(result);
  }

  CityRank get cityRank => CityRank.values[cityChoices.length];
  CityRank? get nextCityRank {
    final next = cityRank.index + 1;
    return next < CityRank.values.length ? CityRank.values[next] : null;
  }

  int get citySince => extra['citySince'] as int? ?? 1;

  /// Only actual snapshots, oldest first. Earlier saves may have choices
  /// without any plan. The ordered charter remains the sole rank authority.
  List<CityMilestone> get cityMilestones {
    final views = extra['cityViews'];
    if (views is! Map) return const [];
    final result = <CityMilestone>[];
    for (final (index, policy) in cityChoices.indexed) {
      final rank = CityRank.values[index + 1];
      final view = CityMilestone._read(rank, policy, views[rank.name]);
      if (view != null && view.day <= day) result.add(view);
    }
    return List.unmodifiable(result);
  }

  void _recordCityView(CityRank rank) {
    final nearby = <Cell, Structure>{};
    int count = 0;
    for (final b in structures) {
      if (b.hp <= 0) continue;
      count++;
      if (b.x.abs() <= CityMilestone.radius &&
          b.y.abs() <= CityMilestone.radius) {
        nearby[(b.x, b.y)] = b;
      }
    }
    // Isometric depth first, independent of construction or chunk load order.
    final ordered = nearby.values.toList()
      ..sort((a, b) {
        final depth = (a.x + a.y).compareTo(b.x + b.y);
        return depth != 0 ? depth : a.x.compareTo(b.x);
      });
    final old = extra['cityViews'];
    extra['cityViews'] = {
      if (old is Map)
        for (final prior in CityRank.values.skip(1).take(rank.index - 1))
          if (old.containsKey(prior.name)) prior.name: old[prior.name],
      rank.name: {
        'day': day,
        'population': residents.length,
        'buildings': count,
        'affinity': affinity,
        'style': extra['style'] ?? 0,
        'sites': [
          for (final b in ordered) [b.type, b.x, b.y, b.level],
        ],
      },
    };
  }

  // Damage and production use this path during simulation, without building
  // the menu list on every strike. Even edited data is capped at six ranks.
  int _policyCount(CityPolicy policy) {
    final raw = extra['cityCharter'];
    if (raw is! List) return 0;
    int total = 0;
    for (int i = 0; i < raw.length && i < CityRank.values.length - 1; i++) {
      final value = raw[i];
      if (value != CityPolicy.workshops.name &&
          value != CityPolicy.bastions.name)
        break;
      if (value == policy.name) total++;
    }
    return total;
  }

  int get workshops => _policyCount(CityPolicy.workshops);
  int get bastions => _policyCount(CityPolicy.bastions);
  int get cityPantryBonus => workshops * CityPolicy.pantry;
  int get cityWearReduction => workshops * CityPolicy.wear;
  int get cityWallReduction => bastions * CityPolicy.walls;

  List<CityNeed> get cityNeeds {
    final next = nextCityRank;
    return next == null ? const [] : _requirements(next);
  }

  List<CityNeed> get cityRepairs => cityRank == CityRank.camp
      ? const []
      : _requirements(
          cityRank,
          servicesOnly: true,
        ).where((need) => !need.met).toList(growable: false);

  bool get cityReady {
    final needs = cityNeeds;
    return needs.isNotEmpty && needs.every((n) => n.met);
  }

  List<CityNeed> _requirements(CityRank rank, {bool servicesOnly = false}) {
    final capacity = beds;
    final population = residents;
    final shelteredPeople = population
        .where((who) => (_entry(who)!['bed'] as int) <= capacity)
        .toList();
    final housed = shelteredPeople.where(nourished).length;
    final trades = <String>{};
    final idle = <String, Structure>{};
    int defenses = 0, guards = 0, walls = 0, gates = 0;
    for (final building in structures) {
      if (building.hp <= 0) continue;
      if (building.defensive) defenses++;
      if (building.type == 'wall') walls++;
      if (building.type == 'gate') gates++;
      if (building.worker == null) continue;
      if (shift(building, capacity: capacity) == 0) {
        if (building.factory) idle[building.type] = building;
        continue;
      }
      if (building.factory) trades.add(building.type);
      if (building.type == 'barracks') guards++;
    }

    final populationTip = switch (housed) {
      _ when capacity < rank.people =>
        'Construye o mejora casas desde la sección Aldea.',
      _ when housed < shelteredPeople.length =>
        'Sirve comida en Refugio o prepara raciones en la granja.',
      _ when refugees.isNotEmpty =>
        'Acoge a los viajeros que esperan en Refugio.',
      _ => 'Busca supervivientes en aldeas o espera a que lleguen viajeros.',
    };
    final stopped = idle.values
        .where((post) => !trades.contains(post.type))
        .firstOrNull;
    final shifts = stopped != null && trades.length < rank.trades
        ? _resumeTrade(stopped)
        : 'Asigna vecinos a edificios productivos de distinto tipo. Dos minas cuentan como un oficio.';
    return [
      CityNeed(
        'Vecinos con cama y comida',
        populationTip,
        'temple',
        housed,
        rank.people,
      ),
      CityNeed(
        'Oficios productivos',
        shifts,
        'mill',
        trades.length,
        rank.trades,
      ),
      CityNeed(
        'Defensas en pie',
        'Construye torres, trampas, muros o puertas.',
        'tower',
        defenses,
        rank.defenses,
      ),
      if (rank.guards > 0)
        CityNeed(
          'Guardias disponibles',
          'Asigna un vecino por cuartel. Revisa heridas, camas y comida.',
          'shield',
          guards,
          rank.guards,
        ),
      if (rank.walls > 0) ...[
        CityNeed(
          'Tramos de muralla',
          'Elige Muros en el menú de construcción.',
          'wall',
          walls,
          rank.walls,
        ),
        CityNeed(
          'Acceso con puerta',
          'Coloca una puerta para que la guardia pueda patrullar.',
          'helmet',
          gates,
          1,
        ),
      ],
      if (!servicesOnly) ...[
        CityNeed(
          'Objetivos logrados',
          'Consulta los objetivos del diario. Puedes reclamar el premio después.',
          'trophy',
          objectives.where(earned).length,
          rank.goals,
        ),
        if (rank.bosses > 0)
          CityNeed(
            'Jefes derrotados',
            'Sobrevive al asedio y derrota al jefe. El primero llega en la noche 5.',
            'horn',
            bosses,
            rank.bosses,
          ),
        if (rank.decisions > 0)
          CityNeed(
            'Decisiones de historia',
            'Abre Presente en el diario y decide el destino de los personajes.',
            'book',
            (extra['chronicle'] as List? ?? const [])
                .whereType<Map>()
                .map((e) => e['id'])
                .whereType<String>()
                .toSet()
                .length,
            rank.decisions,
          ),
        if (rank.seals > 0)
          CityNeed(
            'Sellos recuperados',
            'Sigue las pistas de las leyendas para obtener sellos.',
            'wreath',
            sealsFound,
            rank.seals,
          ),
      ],
    ];
  }

  String _resumeTrade(Structure post) {
    final who = workerAt(post)!;
    final name = workplaces[post.type]!;
    final issue = switch (post) {
      _ when post.wear >= 1 => 'Repara el edificio para reanudar el turno.',
      _ when !sheltered(who) =>
        'Recupera una cama para ${who.title}. Conserva su puesto.',
      _ when !nourished(who) =>
        'Sirve comida a ${who.title} para reanudar el turno.',
      _ => 'Atiende a ${who.title} en el refugio.',
    };
    return '$name · $issue';
  }

  /// Always re-check the exact rank shown in the confirmation dialog. A stale
  /// tap must neither skip a rank nor decide for a different promotion.
  bool advanceCity(CityRank target, CityPolicy choice) {
    if (!canManageVillage ||
        altarHp <= 0 ||
        nextCityRank != target ||
        !cityReady)
      return false;
    extra['cityCharter'] = [
      for (final selected in cityChoices) selected.name,
      choice.name,
    ];
    extra['citySince'] = day;
    _recordCityView(target);
    recordMilestone(
      'El refugio alcanzó el rango de ${target.label} · ${choice.label}.',
    );
    message = '${target.label} · ${choice.label} en servicio.';
    return true;
  }
}
