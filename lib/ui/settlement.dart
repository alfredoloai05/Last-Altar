import 'package:material_ui/material_ui.dart' hide Simulation;
import 'package:last_altar/game/simulation.dart';
import 'package:last_altar/render/scene.dart'
    show settlerPortrait, fortressPortrait;

import 'city.dart';
import 'guard_orders.dart';
import 'hud_kit.dart';
import 'relics.dart';

enum _Roster {
  all('Todos', Icons.grid_view_rounded),
  free('Libres', Icons.person_outline),
  civilian('Civiles', Icons.agriculture),
  guard('Guardia', Icons.castle_outlined),
  needs('Ayuda', Icons.favorite_outline);

  const _Roster(this.label, this.icon);
  final String label;
  final IconData icon;
}

class SettlementPanel extends StatefulWidget {
  const SettlementPanel({
    super.key,
    required this.sim,
    required this.close,
    this.buildHouse,
    this.initialResident,
    this.initialPost,
    this.initialGrowth = false,
    this.initialDistrict,
    this.locate,
    this.trade,
  });

  final Simulation sim;
  final VoidCallback close;
  final VoidCallback? buildHouse;
  final Settler? initialResident;
  final Structure? initialPost;
  final bool initialGrowth;
  final District? initialDistrict;
  final ValueChanged<Structure>? locate;
  final VoidCallback? trade;

  @override
  State<SettlementPanel> createState() => _SettlementState();
}

class _SettlementState extends State<SettlementPanel> {
  Simulation get sim => widget.sim;
  late final bool _canVisit = sim.canVisit('village');
  late Structure? post = widget.initialPost;
  late Settler? selected =
      widget.initialResident ?? (post == null ? null : _suggest(post!));
  late Settler? pinned = selected;
  _Roster filter = _Roster.all;
  Settler? commander;
  late bool growth = widget.initialGrowth;

  Settler? _suggest(Structure building, [List<Settler>? candidates]) {
    final assigned = sim.workerAt(building);
    final people = candidates ?? sim.residents;
    if (people.contains(assigned)) return assigned;
    final available = people.where(
      (who) => sim.missingShiftNeed(who) == null && sim.workplace(who) == null,
    );
    return available
            .where((who) => who.specialties.contains(building.type))
            .firstOrNull ??
        available.firstOrNull ??
        people.firstOrNull ??
        sim.refugees.firstOrNull;
  }

  Map<_Roster, List<Settler>> _groups(List<Settler> people) {
    final groups = {for (final key in _Roster.values) key: <Settler>[]};
    for (final who in people) {
      groups[_Roster.all]!.add(who);
      groups[sim.mobilized(who) ? _Roster.guard : _Roster.civilian]!.add(who);
      if (sim.missingShiftNeed(who) != null) {
        groups[_Roster.needs]!.add(who);
      } else if (sim.workplace(who) == null) {
        groups[_Roster.free]!.add(who);
      }
    }
    return groups;
  }

  void _filter(_Roster group, List<Settler> people) => setState(() {
    plans = false;
    filter = group;
    final building = post;
    final assigned = building == null ? null : sim.workerAt(building);
    if (assigned != null && !people.contains(assigned)) post = null;
    if (!people.contains(selected)) {
      selected = post == null ? people.first : _suggest(post!, people);
    }
    pinned = selected;
  });

  void _visitPost(Structure building, [Settler? who]) => setState(() {
    post = building;
    final group = _groups(sim.residents)[filter]!;
    if (!group.contains(selected)) filter = _Roster.all;
    selected =
        who ??
        sim.workerAt(building) ??
        _suggest(building, filter == _Roster.all ? null : group);
    if (!group.contains(selected)) filter = _Roster.all;
    pinned = selected;
    plans = false;
  });

  bool plans = false;

  void _select(Settler who) => setState(() {
    if (filter != _Roster.all &&
        !_groups(sim.residents)[filter]!.contains(selected)) {
      filter = _Roster.all;
      pinned = selected;
    }
    selected = who;
    plans = false;
  });

  @override
  Widget build(BuildContext context) {
    final residents = sim.residents;
    final groups = _groups(residents);
    // A successful shift or meal can move the selected resident out of the
    // current list. Keep their record open, with the whole roster visible.
    final visible = groups[filter]!.contains(selected) ? filter : _Roster.all;
    final waiting = visible == _Roster.all ? sim.refugees : <Settler>[];
    final shown = groups[visible]!;
    final first = filter == visible ? pinned : selected;
    if (first != null && shown.remove(first)) shown.insert(0, first);
    final who = selected ?? waiting.firstOrNull ?? residents.firstOrNull;
    final canVisitGuard =
        sim.canCommandGuards &&
        !plans &&
        who != null &&
        (sim.mobilized(who) || sim.guardWounded(who));
    return ColoredBox(
      color: const Color(0xBE040818),
      child: SafeArea(
        minimum: const EdgeInsets.all(6),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 950, maxHeight: 575),
            child: HudTablet(
              highlight: true,
              background: hudInk,
              padding: const EdgeInsets.all(10),
              commander != null || growth
                  ? _subpanel()
                  : Column(
                      children: [
                        Row(
                          children: [
                            const Sigil('temple', size: 35),
                            const SizedBox(width: 7),
                            Expanded(child: _heading()),
                            HudAction.illustrated(
                              'Progreso',
                              const Sigil('wreath', size: 25),
                              () => setState(() => growth = true),
                              emphasis: sim.cityReady,
                            ),
                            const SizedBox(width: 12),
                            _stat(
                              'Camas',
                              '${residents.length}/${sim.beds}',
                              sim.beds < residents.length,
                            ),
                            const SizedBox(width: 14),
                            _stat(
                              'Raciones',
                              '${sim.rations}/${sim.pantrySpace}',
                              false,
                            ),
                            const SizedBox(width: 10),
                            HudAction(
                              'Cerrar',
                              Icons.close,
                              widget.close,
                              tooltip: true,
                            ),
                          ],
                        ),
                        const Divider(height: 10, color: Color(0x596D819E)),
                        if (residents.length >= 4) ...[
                          Row(
                            children: [
                              for (final group in _Roster.values)
                                Expanded(
                                  child: HudAction(
                                    '${group.label} · ${groups[group]!.length}',
                                    group.icon,
                                    groups[group]!.isEmpty
                                        ? null
                                        : () => _filter(group, groups[group]!),
                                    selected: visible == group,
                                    emphasis: visible == group,
                                    height: 40,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 4),
                        ],
                        Expanded(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                flex: 34,
                                child: SingleChildScrollView(
                                  key: ValueKey((visible, first)),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      HudAction(
                                        'Edificios',
                                        Icons.construction,
                                        () => setState(() => plans = !plans),
                                        selected: plans,
                                      ),
                                      if (waiting.isNotEmpty)
                                        _caption('Solicitan refugio'),
                                      for (final s in waiting)
                                        _face(s, !plans && s == who),
                                      if (shown.isNotEmpty)
                                        _caption('Habitantes'),
                                      for (final s in shown)
                                        _face(s, !plans && s == who),
                                      if (who == null) ...[
                                        const SizedBox(height: 14),
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            for (final person in [
                                              Settler.irene,
                                              Settler.doros,
                                              Settler.thais,
                                            ])
                                              settlerPortrait(person, size: 41),
                                          ],
                                        ),
                                        const SizedBox(height: 9),
                                        Text(
                                          'Aún no hay habitantes',
                                          style: hudLetter(13, hudMuted),
                                          textAlign: TextAlign.center,
                                        ),
                                      ],
                                      const SizedBox(height: 8),
                                      if (_canVisit && sim.canManageVillage)
                                        HudAction(
                                          'Ir a la aldea',
                                          Icons.near_me_outlined,
                                          () {
                                            if (sim.visit('village'))
                                              widget.close();
                                          },
                                          emphasis: who == null,
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                flex: 66,
                                child: HudTablet(
                                  padding: const EdgeInsets.fromLTRB(
                                    12,
                                    10,
                                    12,
                                    10,
                                  ),
                                  SingleChildScrollView(
                                    key: ValueKey((
                                      plans,
                                      who,
                                      post,
                                      post?.worker,
                                    )),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        if (!sim.canManageVillage &&
                                            !canVisitGuard)
                                          _hint(
                                            'Gestiona el refugio de día, en el exterior.',
                                            warn: true,
                                          ),
                                        if (plans)
                                          ..._plans()
                                        else if (post case final building?)
                                          ..._postDetails(building, who)
                                        else if (who == null)
                                          ..._intro()
                                        else
                                          ..._details(
                                            who,
                                            compact: residents.length >= 4,
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }

  void _manage(Structure? building, Settler? who) {
    growth = false;
    filter = _Roster.all;
    if (building != null) {
      _visitPost(building, who);
    } else if (who != null) {
      post = null;
      pinned = who;
      _select(who);
    }
  }

  Widget _subpanel() => growth
      ? CityPanel(
          sim: sim,
          close: () => setState(() => growth = false),
          locate: widget.locate,
          initialDistrict: widget.initialDistrict,
          manage: _manage,
          trade: widget.trade,
        )
      : GuardOrders(
          sim: sim,
          initial: commander!,
          close: () => setState(() => commander = null),
        );

  Widget _heading() => Align(
    alignment: Alignment.centerLeft,
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Refugio', style: hudTitle(22)),
          Text(sim.cityRank.label, style: hudLetter(12, hudCyan, true)),
        ],
      ),
    ),
  );

  Widget _stat(String caption, String value, bool danger) => Column(
    children: [
      Text(caption, style: hudLetter(11, hudMuted)),
      Text(value, style: hudLetter(15, danger ? hudRose : hudCyan, true)),
    ],
  );

  Widget _hint(String text, {bool warn = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Text(text, style: hudLetter(13, warn ? hudRose : hudMuted)),
  );

  Widget _caption(String value) => Padding(
    padding: const EdgeInsets.fromLTRB(3, 9, 3, 4),
    child: Text(value, style: hudTitle(17)),
  );

  Widget _face(Settler s, bool active) {
    final job = sim.workplace(s);
    final need = sim.rescued(s) && sim.missingShiftNeed(s) != null;
    return HudAction(
      s.title,
      Icons.person_outline,
      () => _select(s),
      selected: active,
      height: 54,
      content: Row(
        children: [
          settlerPortrait(s, size: 35),
          const SizedBox(width: 7),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.title, style: hudLetter(14, hudCream, true)),
                Text(
                  sim.guardRisk(s)
                      ? 'En riesgo'
                      : sim.guardWounded(s)
                      ? 'En reposo'
                      : need
                      ? 'Necesita ayuda'
                      : workplaces[job?.type] ?? s.profession,
                  style: hudLetter(
                    12,
                    need || sim.guardRisk(s) ? hudRose : hudMuted,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (active) const Icon(Icons.chevron_right, color: hudGold, size: 17),
        ],
      ),
    );
  }

  Widget _build() => widget.buildHouse == null || sim.inDungeon
      ? _hint('Elige Construir → Aldea para colocar un edificio.')
      : HudAction(
          'Construir en la aldea',
          Icons.construction,
          widget.buildHouse,
          emphasis: true,
        );

  Widget _orders(Settler who) => HudAction.illustrated(
    'Órdenes de escuadra',
    const Sigil('horn', size: 28),
    () => setState(() => commander = who),
    emphasis: true,
  );

  Widget _care(Settler who) =>
      GuardCare(sim: sim, who: who, refresh: () => setState(() {}));

  Widget _building(String kind, {int level = 1}) => SizedBox.square(
    dimension: 39,
    child: fortressPortrait(
      sim.extra['style'] as int? ?? 0,
      sim.affinity,
      kind: kind,
      level: level,
    ),
  );

  List<Widget> _intro() => [
    Text('Un hogar junto a la llama', style: hudTitle(21)),
    _hint(
      'Visita una aldea de día para encontrar supervivientes. Si tienes casa, también llegarán viajeros los días 3, 6, 9…',
    ),
    _hint(
      'Una casa da dos camas. Acoger a alguien cuesta 2 hierbas y 4 de oro e incluye comida para dos días.',
    ),
    _build(),
    _caption('Cada oficio cuenta'),
    _hint(
      'Tus edificios de producción siguen funcionando solos. Un ayudante acelera el trabajo un 10 % y un especialista un 25 %.',
    ),
  ];

  List<Widget> _plans() => [
    Text('Edificios de la aldea', style: hudTitle(21)),
    _build(),
    for (final building in sim.structures)
      if (building.hp > 0 && workplaces.containsKey(building.type))
        HudAction(
          '${workplaces[building.type]} · ${building.x}, ${building.y}',
          Icons.person_outline,
          () => _visitPost(building),
        ),
    for (final entry in villagePlans.entries) ...[
      const SizedBox(height: 8),
      Row(
        children: [
          _building(entry.key),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              entry.value.title,
              style: hudLetter(14, hudCream, true),
            ),
          ),
          Text(
            sim.day < entry.value.day
                ? 'Día ${entry.value.day}'
                : 'En pie · ${sim.structures.where((s) => s.hp > 0 && s.type == entry.key).length}',
            style: hudLetter(
              12,
              sim.day < entry.value.day ? hudMuted : hudCyan,
            ),
          ),
        ],
      ),
      _hint(
        '${entry.value.benefit}${const {'house', 'farm'}.contains(entry.key) ? '.' : ' con personal.'}',
      ),
    ],
    _hint(
      'La granja da una ración por nivel cada 60 s de día antes de mejoras. Cada amanecer se sirve primero a quien más tiempo lleva sin comer.',
    ),
    _hint(
      'Solo cuenta la mejor enfermería y la mejor herrería. Un taller detenido requiere reparación manual.',
    ),
  ];

  List<Widget> _needs(Settler who) {
    final joined = sim.rescued(who);
    final home = sim.sheltered(who);
    final fed = sim.nourished(who);
    final space = sim.beds > sim.residents.length;
    final gold = sim.resources['gold'] ?? 0;
    final herbs = sim.resources['herb'] ?? 0;
    final canPay = gold >= 4 && herbs >= 2;
    return [
      if (!joined) ...[
        _hint('El viaje incluye comida para hoy y mañana.'),
        if (!space) ...[
          _hint('Necesitas una cama. Construye o mejora una casa.', warn: true),
          _build(),
        ] else ...[
          _hint('Tienes $herbs hierbas y $gold de oro.', warn: !canPay),
          HudAction(
            'Acoger · 2 hierbas y 4 de oro',
            Icons.person_add,
            canPay && sim.canManageVillage
                ? () {
                    if (sim.welcome(who)) _select(who);
                  }
                : null,
            emphasis: canPay && sim.canManageVillage,
          ),
        ],
      ] else if (!home) ...[
        _hint(
          'Sin cama. Recuperará su puesto cuando reconstruyas la casa.',
          warn: true,
        ),
        _build(),
      ] else if (!fed) ...[
        _hint('Sin comida. Descansará hasta recibir una ración.', warn: true),
        HudAction(
          sim.rations > 0 ? 'Servir una ración' : 'Preparar comida · 1 hierba',
          Icons.agriculture,
          sim.canManageVillage && (sim.rations > 0 || herbs > 0)
              ? () => setState(() {
                  sim.serveMeal(who);
                })
              : null,
        ),
      ],
    ];
  }

  String _seconds(double seconds) => seconds
      .toStringAsFixed(1)
      .replaceFirst(RegExp(r'\.0$'), '')
      .replaceAll('.', ',');

  Widget _production(Structure building) {
    final report = sim.production(building);
    final last = building.lastBatch;
    final worker = sim.workerAt(building);
    final issue = worker == null ? null : sim.missingShiftNeed(worker);
    final next =
        report.pause ??
        'Próximo lote · ${report.product} ×${report.amount} en ${report.remaining.ceil()} s de día';
    return HudTablet(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            next,
            style: hudLetter(
              14,
              report.pause == null ? hudCyan : hudGold,
              true,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            last == null
                ? building.wear == 0
                      ? 'Aún no ha entregado su primer lote.'
                      : 'Sin entregas registradas.'
                : 'Última entrega · ${report.product} ×${last.amount} · Día ${last.day}',
            style: hudLetter(13),
          ),
          if (issue != null)
            Text(
              '${worker!.title} · $issue. El edificio conserva su ritmo base.',
              style: hudLetter(13, hudGold),
            ),
        ],
      ),
    );
  }

  String _loss(Structure previous, Settler who) {
    final place = '${workplaces[previous.type]} (${previous.x}, ${previous.y})';
    if (sim.shift(previous) == 0) return 'Dejará su puesto en $place.';
    if (previous.factory) {
      final current = sim.production(previous);
      return '$place perderá el bono de +${current.bonus} %. '
          'Cada lote pasará de ${_seconds(current.cycle)} a '
          '${_seconds(sim.baseProductionCycle(previous))} s de día.';
    }
    if (previous.type == 'barracks') {
      return '$place se quedará sin guardia nocturna.';
    }
    return '$place perderá este beneficio al cambiar de puesto. '
        '${sim.postBenefit(previous, who)}.';
  }

  List<Widget> _postDetails(Structure building, Settler? who) {
    final job = sim.workerAt(building);
    final previous = who == null ? null : sim.workplace(who);
    final vacant = job == null;
    final military = building.type == 'barracks';
    final returning = !military && previous?.type == 'barracks';
    final present = sim.structures.contains(building) && building.hp > 0;
    final operating = present && building.wear < 1;
    final preview = building.factory && vacant && who != null
        ? sim.production(building, preview: who)
        : null;
    return [
      Row(
        children: [
          _building(building.type, level: building.level),
          const SizedBox(width: 7),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${workplaces[building.type]} · Nv. ${building.level}',
                  style: hudTitle(19),
                ),
                Text(
                  'Posición ${building.x}, ${building.y} · ${job?.title ?? 'Puesto libre'}',
                  style: hudLetter(12, hudMuted),
                ),
              ],
            ),
          ),
          HudAction(
            'Volver',
            Icons.arrow_back,
            () => setState(() => post = null),
          ),
        ],
      ),
      const SizedBox(height: 5),
      if (building.factory) _production(building),
      if (military)
        _hint(
          'Guardia nocturna · En armas ${sim.residents.where(sim.mobilized).length} de ${sim.residents.length}. '
          'Un puesto por cuartel.',
        ),
      if (military && present && job != null) ...[
        if (sim.guardWounded(job)) _care(job),
        _orders(job),
      ],
      if (!present)
        _hint(
          'El puesto ya no está aquí. Vuelve a seleccionarlo en el mapa.',
          warn: true,
        )
      else if (job != null && job != who) ...[
        _hint(
          'Antes de asignar este puesto, selecciona a ${job.title} y deja el puesto.',
        ),
        HudAction(
          'Ver a ${job.title}',
          Icons.person_outline,
          () => _select(job),
        ),
      ] else if (who == null) ...[
        _hint(
          'Busca a alguien en una aldea de día. Necesitarás una cama, dos hierbas y cuatro de oro.',
        ),
        if (sim.beds == 0) _build(),
      ] else ...[
        const SizedBox(height: 5),
        Row(
          children: [
            settlerPortrait(who, size: 46),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${who.title} · ${who.specialties.contains(building.type) ? 'Especialista' : 'Ayudante'}',
                    style: hudLetter(15, hudCream, true),
                  ),
                  Text(
                    sim.postBenefit(building, who),
                    style: hudLetter(13, hudGold, true),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (vacant && sim.guardWounded(who)) _care(who),
        if (!sim.rescued(who) || sim.missingShiftNeed(who) != null)
          ..._needs(who)
        else if (!operating)
          _hint(
            'Repara el edificio desde el mapa para reanudar el trabajo.',
            warn: true,
          )
        else if (vacant) ...[
          if (preview != null)
            _hint(
              'Tiempo por lote · ${_seconds(sim.production(building).cycle)} s sin personal · ${_seconds(preview.cycle)} s con ${who.title}.',
            ),
          if (previous != null) _hint(_loss(previous, who), warn: true),
          HudAction(
            military
                ? 'Movilizar a ${who.title}'
                : returning
                ? 'Devolver a ${who.title} al trabajo'
                : 'Asignar a ${who.title}',
            military ? Icons.shield_outlined : Icons.check,
            sim.canManageVillage
                ? () => setState(() {
                    sim.setWork(who, building);
                  })
                : null,
            emphasis: sim.canManageVillage,
          ),
        ],
        if (job == who)
          HudAction(
            military ? 'Retirar de la guardia' : 'Dejar el puesto',
            Icons.close,
            sim.canManageVillage
                ? () => setState(() {
                    sim.setWork(who, null);
                  })
                : null,
          ),
        if (sim.sheltered(who) && sim.nourished(who))
          _hint('Cama y comida hasta el día ${sim.fedThrough(who)} incluido.'),
        if (building.factory)
          _hint(
            'El edificio produce de día aunque estés lejos. Sin cama o comida solo se pierde el aporte del habitante.',
          ),
      ],
    ];
  }

  List<Widget> _details(Settler who, {required bool compact}) {
    final joined = sim.rescued(who);
    final home = sim.sheltered(who);
    final fed = sim.nourished(who);
    final job = sim.workplace(who);
    final open = sim.structures
        .where(
          (s) =>
              s.hp > 0 &&
              s.worker == null &&
              s.wear < 1 &&
              workplaces.containsKey(s.type),
        )
        .toList();
    open.sort(
      (a, b) => (who.specialties.contains(b.type) ? 1 : 0).compareTo(
        who.specialties.contains(a.type) ? 1 : 0,
      ),
    );
    return [
      Row(
        children: [
          settlerPortrait(who, size: compact ? 46 : 55),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${who.title} · ${who.profession}', style: hudTitle(20)),
                Text('«${who.story}»', style: hudLetter(13, hudCream)),
              ],
            ),
          ),
        ],
      ),
      SizedBox(height: compact ? 4 : 7),
      if (job?.type == 'barracks') _orders(who),
      if (sim.guardWounded(who)) _care(who),
      Wrap(
        spacing: 14,
        runSpacing: 3,
        children: [
          Text(
            'Especialidad · ${who.specialties.map((key) => workplaces[key]!).join(' y ')}',
            style: hudLetter(13, hudCyan, true),
          ),
          if (compact && home && fed)
            Text(
              'Cama y comida hasta el día ${sim.fedThrough(who)}',
              style: hudLetter(13, hudMuted),
            ),
        ],
      ),
      if (!joined || !home || !fed || sim.guardWounded(who)) ...[
        ..._needs(who),
        if (job != null && job.factory) _production(job),
        if (job?.type == 'barracks' && sim.canManageVillage)
          HudAction(
            'Retirar de la guardia',
            Icons.close,
            () => setState(() => sim.setWork(who, null)),
          ),
      ] else ...[
        if (!compact)
          _hint(
            'Con cama y comida hasta el día ${sim.fedThrough(who)} incluido.',
          ),
        if (job != null) ...[
          Row(
            children: [
              _building(job.type, level: job.level),
              const SizedBox(width: 7),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _caption('${workplaces[job.type]} · ${job.x}, ${job.y}'),
                    _hint(
                      job.wear >= 1
                          ? 'Repara el taller para reanudar el trabajo.'
                          : sim.postBenefit(job, who),
                      warn: job.wear >= 1,
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (job.factory) _production(job),
          HudAction(
            job.type == 'barracks'
                ? 'Retirar de la guardia'
                : 'Dejar el puesto',
            Icons.close,
            sim.canManageVillage
                ? () => setState(() {
                    sim.setWork(who, null);
                  })
                : null,
          ),
        ],
        if (who == Settler.doros &&
            job == null &&
            !sim.structures.any((s) => s.type == 'mine' && s.hp > 0))
          _hint(
            'Abre Construir → Producción → Mina. La mina extrae hierro de día. Doros acelera la extracción un 25 %.',
          ),
        if (open.isEmpty && job == null) ...[
          _hint(
            'Sin puestos libres. Construye un edificio de producción o una granja.',
          ),
          _build(),
        ],
        if (open.isNotEmpty)
          _caption(job == null ? 'Asignar puesto' : 'Cambiar de puesto'),
        if (open.isNotEmpty && sim.extra['lesson:job'] != true)
          _hint(
            'Elige un edificio para revisar el beneficio y confirmar el turno.',
          ),
        for (final s in open)
          HudAction(
            '${workplaces[s.type]} · ${s.x}, ${s.y}',
            Icons.construction,
            () => _visitPost(s, who),
            height: 56,
            content: Row(
              children: [
                _building(s.type, level: s.level),
                const SizedBox(width: 6),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '${workplaces[s.type]} · ${s.x}, ${s.y}',
                        style: hudLetter(14, hudCream, true),
                      ),
                      Text(
                        sim.postBenefit(s, who),
                        style: hudLetter(12, hudCyan),
                        maxLines: 2,
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, size: 18, color: hudGold),
              ],
            ),
          ),
      ],
    ];
  }
}
