import 'package:material_ui/material_ui.dart' hide Simulation;
import 'package:last_altar/game/simulation.dart';
import 'package:last_altar/render/scene.dart' show settlerPortrait;

import 'hud_kit.dart';
import 'relics.dart';

/// The two tabs have independent drafts. Neither switching guards nor
/// inspecting a gate changes the orders in the simulation.
class GuardOrders extends StatefulWidget {
  const GuardOrders({
    super.key,
    required this.sim,
    required this.initial,
    required this.close,
  });

  final Simulation sim;
  final Settler initial;
  final VoidCallback close;

  @override
  State<GuardOrders> createState() => _GuardOrdersState();
}

class _GuardOrdersState extends State<GuardOrders> {
  Simulation get sim => widget.sim;
  bool training = false;
  late Settler who;
  late GuardRole role;
  late int destination;
  late int squad;
  late GuardOrder order;
  (int, int)? gate;
  String? error;

  @override
  void initState() {
    super.initState();
    _inspect(widget.initial);
    _review(destination);
  }

  void _inspect(Settler member) {
    who = member;
    role = sim.guardRole(member);
    destination = sim.guardSquad(member);
    error = null;
  }

  void _review(int group) {
    squad = group;
    order = sim.squadOrder(group);
    gate = sim.squadGate(group);
    error = null;
  }

  void _selectOrder(GuardOrder next) => setState(() {
    error = null;
    order = next;
    if (next == GuardOrder.patrol && sim.guardGates.length == 1) {
      gate = sim.guardGates.single;
    }
  });

  void _apply() => setState(() {
    if (training) {
      if (!sim.organizeGuard(who, role: role, squad: destination)) {
        error =
            'Revisa la situación de ${who.title} antes de cambiar su formación.';
        return;
      }
      _inspect(who);
      _review(destination);
    } else if (sim.commandSquad(
      squad,
      order,
      gate: order == GuardOrder.patrol ? gate : null,
    )) {
      _review(squad);
    } else {
      error = 'No se pudo dar la orden. Revisa la escuadra y su destino.';
    }
  });

  @override
  Widget build(BuildContext context) {
    final members = sim.squadMembers(squad);
    final people = training
        ? sim.residents.where(sim.mobilized).toList()
        : members.toList();
    final ready = members.where(sim.guardReady).length;
    if (people.remove(widget.initial)) people.insert(0, widget.initial);
    return Column(
      children: [
        Row(
          children: [
            const Sigil('horn', size: 33),
            const SizedBox(width: 6),
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text('Guardia nocturna', style: hudTitle(23)),
                ),
              ),
            ),
            HudAction(
              'Órdenes',
              Icons.castle_outlined,
              () => setState(() {
                training = false;
                error = null;
              }),
              selected: !training,
              emphasis: !training,
            ),
            HudAction(
              'Formación',
              Icons.person_outline,
              () => setState(() {
                training = true;
                error = null;
              }),
              selected: training,
              emphasis: training,
            ),
            const SizedBox(width: 6),
            HudAction(
              'Volver al refugio',
              Icons.arrow_back,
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
                flex: 36,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!training)
                      _numbers(squad, (i) => setState(() => _review(i))),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 5, 0, 5),
                      child: Text(
                        training
                            ? 'Elige un guardia'
                            : 'Escuadra $squad · $ready/${members.length} en servicio',
                        style: hudLetter(13, hudGold, true),
                      ),
                    ),
                    Expanded(
                      child: people.isEmpty
                          ? Padding(
                              padding: const EdgeInsets.all(5),
                              child: Text(
                                'Añade guardias desde Formación.',
                                style: hudLetter(13, hudMuted),
                              ),
                            )
                          : ListView(
                              key: ValueKey((squad, training)),
                              children: [
                                for (final member in people) _member(member),
                              ],
                            ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                flex: 64,
                child: HudTablet(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 7,
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          key: ValueKey(training ? who : squad),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: training ? _formation() : _orders(),
                          ),
                        ),
                      ),
                      if (error != null)
                        Text(error!, style: hudLetter(12, hudRose)),
                      const SizedBox(height: 4),
                      _confirm(members),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _confirm(List<Settler> members) {
    final saved = training
        ? sim.guardSquad(who) == destination && sim.guardRole(who) == role
        : sim.squadOrder(squad) == order &&
              (order != GuardOrder.patrol || gate == sim.squadGate(squad));
    final allowed = training
        ? sim.canManageVillage && !sim.guardWounded(who)
        : sim.canCommandGuards &&
              members.isNotEmpty &&
              (order != GuardOrder.patrol || sim.guardGates.contains(gate));
    return HudAction(
      training
          ? saved
                ? 'Formación actual'
                : 'Guardar formación'
          : saved && members.isNotEmpty
          ? 'Orden vigente'
          : 'Aplicar a la escuadra $squad',
      Icons.check,
      !saved && allowed ? _apply : null,
      emphasis: !saved && allowed,
    );
  }

  Widget _member(Settler member) {
    final ready = sim.guardReady(member);
    final grouping = training ? ' · E${sim.guardSquad(member)}' : '';
    return HudAction(
      '${member.title} · ${sim.guardRole(member).label}$grouping · ${sim.guardStatus(member)}',
      Icons.person_outline,
      () => setState(() {
        training = true;
        _inspect(member);
      }),
      height: 59,
      selected: training && member == who,
      content: Row(
        children: [
          settlerPortrait(member, size: 36),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        member.title,
                        style: hudLetter(14, hudCream, true),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (training)
                      Text(
                        'E${sim.guardSquad(member)}',
                        style: hudLetter(12, hudGold, true),
                      ),
                  ],
                ),
                Text(
                  sim.guardRole(member).label,
                  style: hudLetter(12, hudMuted),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  sim.guardStatus(member),
                  style: hudLetter(
                    12,
                    ready && !sim.guardRisk(member) ? hudCyan : hudRose,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _numbers(int selected, ValueChanged<int>? onSelect) => Row(
    children: [
      for (int i = 1; i <= 3; i++)
        Expanded(
          child: HudAction(
            'Escuadra $i',
            Icons.shield_outlined,
            onSelect == null ? null : () => onSelect(i),
            selected: selected == i,
            emphasis: selected == i,
            content: Text(
              '$i',
              style: hudLetter(15, selected == i ? hudInk : hudCream, true),
            ),
          ),
        ),
    ],
  );

  String _current(int index) {
    final current = sim.squadOrder(index);
    final target = sim.squadGate(index);
    final location = current == GuardOrder.patrol && target != null
        ? ' · ${target.$1}, ${target.$2}'
        : '';
    return '${current.label}$location';
  }

  List<Widget> _orders() {
    final gates = sim.guardGates;
    return [
      Text('Orden vigente · ${_current(squad)}', style: hudTitle(18)),
      const SizedBox(height: 5),
      Row(
        children: [
          for (final value in GuardOrder.values)
            Expanded(
              child: HudAction.illustrated(
                value.label,
                Sigil(switch (value) {
                  GuardOrder.hold => 'tower',
                  GuardOrder.patrol => 'wall',
                  GuardOrder.rally => 'altar',
                }, size: 23),
                () => _selectOrder(value),
                selected: value == order,
                emphasis: value == order,
              ),
            ),
        ],
      ),
      const SizedBox(height: 5),
      Text(order.description, style: hudLetter(13, hudCream)),
      if (order == GuardOrder.patrol) ...[
        const SizedBox(height: 5),
        if (gates.isEmpty)
          Text(
            'Coloca una puerta desde Construir → Muros → Puerta.',
            style: hudLetter(13, hudRose, true),
          )
        else ...[
          Text('Acceso a proteger', style: hudLetter(13, hudGold, true)),
          Wrap(
            children: [
              for (final point in gates)
                HudAction(
                  'Puerta · ${point.$1}, ${point.$2}',
                  Icons.fence,
                  () => setState(() {
                    gate = point;
                    error = null;
                  }),
                  selected: point == gate,
                  emphasis: point == gate,
                ),
            ],
          ),
        ],
      ],
      const SizedBox(height: 5),
      Text(
        !sim.canCommandGuards
            ? 'Da las órdenes en el exterior cuando la guardia esté disponible.'
            : sim.night
            ? 'La escuadra actuará al reanudar la partida.'
            : 'La escuadra se desplegará al anochecer.',
        style: hudLetter(12, hudMuted),
      ),
    ];
  }

  List<Widget> _formation() {
    final wounded = sim.guardWounded(who);
    final canEdit = sim.canManageVillage && !wounded;
    return [
      Text(
        '${who.title} · ${wounded ? sim.guardRole(who).label : sim.guardStatus(who)}',
        style: hudTitle(18),
      ),
      const SizedBox(height: 5),
      if (wounded)
        GuardCare(
          sim: sim,
          who: who,
          refresh: () => setState(() {
            error = null;
          }),
        )
      else ...[
        HudMeter(
          sim.guardHealth(who),
          sim.guardMaxHealth(who),
          hudCyan,
          height: 6,
        ),
        if (!canEdit)
          Text(
            'Cambia la formación de día, en el exterior.',
            style: hudLetter(13, hudRose),
          ),
      ],
      const SizedBox(height: 5),
      Row(
        children: [
          for (final value in GuardRole.values)
            Expanded(
              child: HudAction.illustrated(
                value.label,
                switch (value) {
                  GuardRole.archer => const ItemArt(4, size: 23),
                  GuardRole.infantry => const ItemArt(3, size: 23),
                  GuardRole.guardian => const Sigil('shield', size: 23),
                },
                canEdit
                    ? () => setState(() {
                        role = value;
                        error = null;
                      })
                    : null,
                selected: value == role,
                emphasis: value == role,
              ),
            ),
        ],
      ),
      const SizedBox(height: 4),
      Text(role.description, style: hudLetter(13, hudCream)),
      const SizedBox(height: 7),
      Text(
        'Escuadra $destination · ${_current(destination)}',
        style: hudLetter(13, hudGold, true),
      ),
      _numbers(
        destination,
        canEdit
            ? (i) => setState(() {
                destination = i;
                error = null;
              })
            : null,
      ),
    ];
  }
}

/// Both the medical decision and the cost of treatment are available from
/// the resident's record, even after they leave their military post.
class GuardCare extends StatelessWidget {
  const GuardCare({
    super.key,
    required this.sim,
    required this.who,
    required this.refresh,
  });
  final Simulation sim;
  final Settler who;
  final VoidCallback refresh;

  Future<void> _confirmReturn(BuildContext context) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        backgroundColor: hudInk.withAlpha(255),
        shape: const BeveledRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
          side: BorderSide(color: hudGold),
        ),
        constraints: const BoxConstraints(maxWidth: 520),
        insetPadding: const EdgeInsets.symmetric(horizontal: 30, vertical: 8),
        scrollable: true,
        title: Text(
          'Confirmar el regreso de ${who.title}',
          style: hudTitle(21),
        ),
        content: Text(
          '${who.title} volverá a luchar con hasta el 50 % de su vida. Si cae otra vez sin curarse, morirá definitivamente en esta campaña.',
          style: hudLetter(15, hudCream),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: Text(
              'Mantener en reposo',
              style: hudLetter(14, hudCyan, true),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(
              'Sí, arriesgar su vida',
              style: hudLetter(14, hudRose, true),
            ),
          ),
        ],
      ),
    );
    if (yes == true && context.mounted && sim.returnWounded(who)) refresh();
  }

  @override
  Widget build(BuildContext context) {
    final risk = sim.guardRisk(who);
    final herbs = sim.resources['herb'] ?? 0;
    final canReturn =
        sim.canCommandGuards &&
        sim.sheltered(who) &&
        sim.nourished(who) &&
        (sim.workplace(who)?.wear ?? 1) < 1;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            risk
                ? '${sim.guardHealth(who).ceil()}/${sim.guardMaxHealth(who).toInt()} de vida · Si vuelve a caer sin curarse, morirá definitivamente.'
                : '${sim.guardStatus(who)}. Con la enfermería atendida se recupera al amanecer.',
            style: hudLetter(13, risk ? hudRose : hudGold, true),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: HudAction(
                  'Curar · 2 hierbas',
                  Icons.favorite_outline,
                  sim.canCommandGuards && herbs >= 2
                      ? () {
                          if (sim.treatGuard(who)) refresh();
                        }
                      : null,
                  emphasis: true,
                ),
              ),
              if (sim.night && sim.mobilized(who))
                Expanded(
                  child: risk
                      ? HudAction(
                          'Retirar del frente',
                          Icons.shield_outlined,
                          sim.canCommandGuards
                              ? () {
                                  if (sim.withdrawWounded(who)) refresh();
                                }
                              : null,
                        )
                      : HudAction(
                          'Volver al frente',
                          Icons.warning_amber,
                          canReturn ? () => _confirmReturn(context) : null,
                        ),
                ),
            ],
          ),
          if (herbs < 2)
            Text(
              'Hierbas disponibles · $herbs/2',
              style: hudLetter(12, hudRose),
            ),
          if (sim.night && sim.mobilized(who) && !risk && !canReturn)
            Text(
              'Para volver necesita cama, comida y un cuartel operativo.',
              style: hudLetter(12, hudRose),
            ),
        ],
      ),
    );
  }
}
