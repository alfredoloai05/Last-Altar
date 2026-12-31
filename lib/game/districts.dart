part of 'simulation.dart';

/// Districts describe what the player built. They never impose zoning or
/// persist a second copy of beds, jobs, wall connections or guard duty.
enum District {
  homes('Viviendas'),
  workshops('Talleres'),
  crops('Cultivos'),
  trade('Comercio'),
  defense('Defensa');

  const District(this.label);
  final String label;

  static District? of(Structure site) => switch (site.type) {
    'house' || 'clinic' => homes,
    'garden' || 'farm' => crops,
    'tavern' => trade,
    'barracks' => defense,
    _ when site.defensive => defense,
    'forge' => workshops,
    _ when site.factory => workshops,
    _ => null,
  };
}

/// One row per surviving building. Vacancies are opportunities, not faults:
/// automatic production still works without a specialist.
class DistrictSite {
  const DistrictSite(
    this.building,
    this.resident,
    this.active,
    this.alerts,
    this.occupants,
  );
  final Structure building;
  final Settler? resident;
  final bool active;
  final List<Settler> occupants;
  final List<String> alerts;
  bool get hasPost => workplaces.containsKey(building.type);
  bool get vacant => hasPost && resident == null;
  int get _priority => alerts.isNotEmpty
      ? 0
      : vacant
      ? 1
      : 2;
}

class DistrictReport {
  DistrictReport(this.district);
  final District district;
  final sites = <DistrictSite>[];
  // People without a roof or meal still need help after their post is lost.
  final needs = <Settler, String>{};
  int get jobs => sites.where((e) => e.hasPost).length;
  int get staffed => sites.where((e) => e.active).length;
  int get warnings =>
      needs.length + sites.where((e) => e.alerts.isNotEmpty).length;
}

extension DistrictOverview on Simulation {
  Map<District, DistrictReport> get districts {
    final reports = {for (final d in District.values) d: DistrictReport(d)};
    final capacity = beds;
    final assigned = <Settler>{};
    final people = residents;
    final byBed = {for (final who in people) assignedBed(who)!: who};
    var bed = 0;
    for (final site in structures) {
      if (site.hp <= 0) continue;
      final district = District.of(site);
      if (district == null) continue;
      final who = workerAt(site);
      if (who != null) assigned.add(who);
      final alerts = [
        if (site.wear >= 1) 'Repara para reanudar la producción',
        if (site.hp < site.maxHp)
          'Reparación · ${site.hp.ceil()}/${site.maxHp.ceil()} de vida',
        if (who != null) ...[
          if (guardWounded(who)) guardStatus(who),
          if (!sheltered(who))
            'Sin cama'
          else if (!nourished(who))
            'Sin comida',
          if (site.type == 'barracks' && _duties[who]?.blocked == true && night)
            'Sin paso · Revisa los muros',
        ],
      ];
      // Assign in structure order, just as on the street, before ordering
      // damaged buildings first. Never save a separate address.
      final occupants = site.type == 'house'
          ? [
              for (int i = 0; i <= site.level; i++)
                if (byBed[++bed] case final person?) person,
            ]
          : const <Settler>[];
      reports[district]!.sites.add(
        DistrictSite(
          site,
          who,
          shift(site, capacity: capacity) > 0,
          alerts,
          occupants,
        ),
      );
    }
    for (final who in people) {
      final needs = reports[District.homes]!.needs;
      if (!sheltered(who)) {
        needs[who] = 'Sin cama · Construye o mejora una casa';
      } else if (!nourished(who)) {
        needs[who] = 'Sin comida · Sirve una ración o una hierba';
      }
      if (guardWounded(who) && !assigned.contains(who)) {
        reports[District.defense]!.needs[who] = guardStatus(who);
      }
    }
    for (final report in reports.values) {
      report.sites.sort((a, b) {
        final order = a._priority.compareTo(b._priority);
        if (order != 0) return order;
        final p = a.building, q = b.building;
        // Lead with the weakest damaged wall even in a long enclosure.
        final health = (p.hp * q.maxHp).compareTo(q.hp * p.maxHp);
        if (health != 0) return health;
        final row = (p.x + p.y).compareTo(q.x + q.y);
        return row != 0 ? row : p.x.compareTo(q.x);
      });
    }
    return reports;
  }
}
