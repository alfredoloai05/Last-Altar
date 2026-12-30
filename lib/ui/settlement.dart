import 'package:material_ui/material_ui.dart' hide Simulation;
import 'package:last_altar/game/simulation.dart';
import 'package:last_altar/render/scene.dart'
    show settlerPortrait, fortressPortrait;

import 'hud_kit.dart';
import 'relics.dart';

class SettlementPanel extends StatefulWidget {
  const SettlementPanel({
    super.key,
    required this.sim,
    required this.close,
    this.buildHouse,
    this.initialResident,
  });

  final Simulation sim;
  final VoidCallback close;
  final VoidCallback? buildHouse;
  final Settler? initialResident;

  @override
  State<SettlementPanel> createState() => _SettlementState();
}

class _SettlementState extends State<SettlementPanel> {
  Simulation get sim => widget.sim;
  late final bool _canVisit = sim.canVisit('village');
  late Settler? selected = widget.initialResident;
  bool plans = false;

  void _select(Settler who) => setState(() {
    selected = who;
    plans = false;
  });

  @override
  Widget build(BuildContext context) {
    final waiting = sim.refugees;
    final residents = sim.residents;
    final who = selected ?? waiting.firstOrNull ?? residents.firstOrNull;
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
              Column(
                children: [
                  Row(
                    children: [
                      const Sigil('temple', size: 35),
                      const SizedBox(width: 7),
                      Expanded(child: Text('Refugio', style: hudTitle(25))),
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
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          flex: 34,
                          child: SingleChildScrollView(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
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
                                if (residents.isNotEmpty)
                                  _caption('Habitantes'),
                                for (final s in residents)
                                  _face(s, !plans && s == who),
                                if (who == null) ...[
                                  const SizedBox(height: 14),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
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
                                      if (sim.visit('village')) widget.close();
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
                            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                            SingleChildScrollView(
                              key: ValueKey((plans, who)),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  if (!sim.canManageVillage)
                                    _hint(
                                      'Gestiona el refugio de día, en el exterior.',
                                      warn: true,
                                    ),
                                  if (plans)
                                    ..._plans()
                                  else if (who == null)
                                    ..._intro()
                                  else
                                    ..._details(who),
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
    final need = sim.rescued(s) && (!sim.nourished(s) || !sim.sheltered(s));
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
                  need
                      ? 'Necesita ayuda'
                      : workplaces[job?.type] ?? s.profession,
                  style: hudLetter(12, need ? hudRose : hudMuted),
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

  List<Widget> _details(Settler who) {
    final joined = sim.rescued(who);
    final home = sim.sheltered(who);
    final fed = sim.nourished(who);
    final job = sim.workplace(who);
    final space = sim.beds > sim.residents.length;
    final gold = sim.resources['gold'] ?? 0;
    final herbs = sim.resources['herb'] ?? 0;
    final canPay = gold >= 4 && herbs >= 2;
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
          settlerPortrait(who, size: 55),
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
      const SizedBox(height: 7),
      Text(
        'Especialidad · ${who.specialties.map((key) => workplaces[key]!).join(' y ')}',
        style: hudLetter(13, hudCyan, true),
      ),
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
      ] else ...[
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
          HudAction(
            'Dejar el puesto',
            Icons.close,
            sim.canManageVillage
                ? () => setState(() {
                    sim.setWork(who, null);
                  })
                : null,
          ),
        ],
        if (open.isEmpty && job == null) ...[
          _hint(
            'Sin puestos libres. Construye un edificio de producción o una granja.',
          ),
          _build(),
        ],
        if (open.isNotEmpty)
          _caption(job == null ? 'Asignar puesto' : 'Cambiar de puesto'),
        for (final s in open)
          HudAction(
            '${workplaces[s.type]} · ${s.x}, ${s.y}',
            Icons.construction,
            sim.canManageVillage
                ? () => setState(() {
                    sim.setWork(who, s);
                  })
                : null,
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
