import 'package:material_ui/material_ui.dart' hide Simulation;
import 'package:last_altar/domain/workshop.dart';
import 'package:last_altar/game/simulation.dart';
import 'package:last_altar/render/scene.dart'
    show fortressPortrait, settlerPortrait;

import 'hud_kit.dart';
import 'relics.dart';

class DistrictsPanel extends StatelessWidget {
  const DistrictsPanel({
    super.key,
    required this.sim,
    required this.selected,
    required this.onSelect,
    this.locate,
    this.manage,
    this.trade,
  });

  final Simulation sim;
  final ValueChanged<Structure>? locate;
  final void Function(Structure?, Settler?)? manage;
  final VoidCallback? trade;

  final District? selected;
  final ValueChanged<District> onSelect;

  @override
  Widget build(BuildContext context) {
    final reports = sim.districts;
    final workshop = Workshop(sim);
    final current =
        reports[selected] ??
        reports.values.where((r) => r.warnings > 0).firstOrNull ??
        reports.values.where((r) => r.sites.isNotEmpty).firstOrNull ??
        reports[District.homes]!;
    final people = current.needs.entries.toList();
    final market = current.district == District.trade;
    final header = people.length + (market ? 1 : 0);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          flex: 35,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final rowHeight = (constraints.maxHeight / District.values.length)
                  .clamp(44.0, 60.0);
              return SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final r in reports.values)
                      _district(r, r == current, rowHeight, workshop),
                  ],
                ),
              );
            },
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 65,
          child: HudTablet(
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(_heading(current), style: hudTitle(18)),
                const Divider(color: Color(0x596D819E), height: 8),
                Expanded(
                  child: ListView.separated(
                    key: ValueKey(current.district),
                    itemCount:
                        header +
                        (current.sites.isEmpty ? 1 : current.sites.length),
                    separatorBuilder: (_, _) =>
                        const Divider(color: Color(0x596D819E), height: 10),
                    itemBuilder: (context, index) {
                      if (index < people.length) {
                        final issue = people[index];
                        return _resident(issue.key, issue.value);
                      }
                      if (index < header) return _trader(workshop);
                      if (current.sites.isEmpty)
                        return _empty(current.district);
                      return _site(current.sites[index - header]);
                    },
                  ),
                ),
              ],
            ),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          ),
        ),
      ],
    );
  }

  String _count(int n, String noun) => '$n $noun${n == 1 ? '' : 's'}';

  String _heading(DistrictReport r) => switch (r.district) {
    District.homes =>
      '${_count(sim.residents.length, 'habitante')} · ${sim.beds} camas',
    District.workshops => 'Puestos cubiertos · ${r.staffed}/${r.jobs}',
    District.crops => 'Despensa · ${sim.rations}/${sim.pantrySpace} raciones',
    District.trade => 'Caravana y tabernas',
    District.defense => 'Guardias disponibles · ${r.staffed}/${r.jobs}',
  };

  Widget _district(DistrictReport r, bool active, double height, Workshop w) {
    final (icon, metric) = switch (r.district) {
      District.homes => ('temple', '${sim.residents.length}/${sim.beds} camas'),
      District.workshops => ('tools', 'Turnos · ${r.staffed}/${r.jobs}'),
      District.crops => ('mill', 'Turnos · ${r.staffed}/${r.jobs}'),
      District.trade => (
        'market',
        w.trader ? 'Mercader presente' : 'Sin mercader',
      ),
      District.defense => (
        'shield',
        _count(r.sites.where((p) => p.building.defensive).length, 'defensa'),
      ),
    };
    final count = r.warnings;
    return HudAction(
      '${r.district.label} · $metric · ${_count(count, 'aviso')}',
      Icons.grid_view_rounded,
      () => onSelect(r.district),
      height: height,
      selected: active,
      content: Row(
        children: [
          Sigil(icon, size: 25),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    r.district.label,
                    style: hudLetter(14, active ? hudGold : hudCream, true),
                  ),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(metric, style: hudLetter(12, hudMuted)),
                ),
              ],
            ),
          ),
          if (count > 0) Text('! $count', style: hudLetter(13, hudRose, true)),
        ],
      ),
    );
  }

  Widget _empty(District d) {
    final text = switch (d) {
      District.homes =>
        'Construye una casa en Aldea para acoger a dos vecinos. Aquí también verás la enfermería.',
      District.workshops =>
        'Construye una mina, cantera, aserradero o prisma en Producción, o una herrería en Aldea.',
      District.crops =>
        'El huerto produce hierbas y la granja prepara raciones durante el día.',
      District.trade =>
        'Construye una taberna en Aldea y asigna a un vecino para que las raciones duren más.',
      District.defense =>
        'Levanta muros, torres y trampas. Un cuartel permite alistar a un vecino para la noche.',
    };
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(text, style: hudLetter(14, hudMuted)),
    );
  }

  Widget _trader(Workshop w) => Row(
    children: [
      MerchantArt(
        !w.trader
            ? 3
            : w.rareTrader
            ? 1
            : 0,
        40,
      ),
      const SizedBox(width: 8),
      Expanded(
        child: Text(
          !w.trader
              ? 'La caravana está ausente'
              : w.rareTrader
              ? 'Mercader de reliquias'
              : 'Mercader ambulante',
          style: hudLetter(14, hudGold, true),
        ),
      ),
      if (w.trader && trade != null)
        HudAction('Comerciar', Icons.storefront_outlined, trade),
    ],
  );

  Widget _resident(Settler who, String need) => Row(
    children: [
      settlerPortrait(who, size: 36),
      const SizedBox(width: 8),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(who.title, style: hudLetter(14, hudCream, true)),
            Text(need, style: hudLetter(13, hudRose)),
          ],
        ),
      ),
      if (manage != null)
        HudAction('Atender', Icons.person_outline, () => manage!(null, who)),
    ],
  );

  String _detail(DistrictSite row) {
    final b = row.building;
    final who = row.resident;
    if (b.type == 'house') {
      final names = row.occupants.map((person) => person.title).join(', ');
      return '${row.occupants.length}/${b.level + 1} camas${names.isEmpty ? '' : ' · $names'}';
    }
    if (row.vacant) {
      if (!b.factory) return 'Puesto libre · Asigna un vecino';
      return b.wear >= 1
          ? 'Puesto libre'
          : 'Puesto libre · Producción automática';
    }
    if (who != null) {
      if (!row.active) return '${who.title} · Turno suspendido';
      final activity = b.type == 'barracks'
          ? sim.guardStatus(who)
          : sim.postBenefit(b, who);
      return row.alerts.contains(activity)
          ? who.title
          : '${who.title} · $activity';
    }
    return '${b.hp.ceil()}/${b.maxHp.ceil()} de vida';
  }

  Widget _site(DistrictSite row) {
    final site = row.building;
    final production = site.factory ? sim.production(site) : null;
    final canLocate = locate != null && !sim.inDungeon;
    final canManage = manage != null && row.hasPost;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox.square(
          dimension: 38,
          child: fortressPortrait(
            sim.extra['style'] as int? ?? 0,
            sim.affinity,
            kind: site.type,
            level: site.level,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${buildingNames[site.type] ?? 'Edificio'} · Nv. ${site.level}',
                style: hudLetter(14, hudGold, true),
              ),
              Text('(${site.x}, ${site.y})', style: hudLetter(12, hudMuted)),
              if (row.hasPost || row.alerts.isEmpty || site.type == 'house')
                Text(
                  _detail(row),
                  style: hudLetter(13, row.active ? hudCyan : hudCream),
                ),
              for (final warning in row.alerts)
                Text(warning, style: hudLetter(13, hudRose, true)),
              if (production != null && site.wear < 1)
                Text(
                  production.pause ??
                      '${production.product} · ${production.amount} cada ${production.cycle.ceil()} s',
                  style: hudLetter(12, hudMuted),
                ),
            ],
          ),
        ),
        if (canLocate || canManage) ...[
          const SizedBox(width: 5),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (canLocate)
                HudAction('Ubicar', Icons.map_outlined, () => locate!(site)),
              if (canManage)
                HudAction(
                  'Gestionar',
                  Icons.person_outline,
                  () => manage!(site, row.resident),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
