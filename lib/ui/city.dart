import 'package:material_ui/material_ui.dart' hide Simulation;
import 'package:last_altar/game/simulation.dart';

import 'bronze.dart';
import 'city_history.dart';
import 'districts.dart';
import 'hud_kit.dart';
import 'relics.dart';
import 'venue.dart';

/// Growth and recovery are part of the shelter. The parent keeps its selected
/// resident, building and filters while the player compares investments.
class CityPanel extends StatefulWidget {
  const CityPanel({
    super.key,
    required this.sim,
    required this.close,
    this.locate,
    this.manage,
    this.trade,
    this.initialDistrict,
  });

  final Simulation sim;
  final VoidCallback close;
  final ValueChanged<Structure>? locate;
  final void Function(Structure?, Settler?)? manage;
  final VoidCallback? trade;
  final District? initialDistrict;

  @override
  State<CityPanel> createState() => _CityPanelState();
}

enum _CityPage { goals, services, districts }

class _CityPanelState extends State<CityPanel> {
  Simulation get sim => widget.sim;
  late District? district = widget.initialDistrict;
  late _CityPage page = district != null
      ? _CityPage.districts
      : sim.nextCityRank == null || sim.cityRepairs.isNotEmpty
      ? _CityPage.services
      : _CityPage.goals;
  int? selectedNeed;
  CityPolicy? draft;
  String? notice;
  List<CityMilestone>? memories;

  @override
  Widget build(BuildContext context) {
    if (memories case final views?) {
      return CityHistory(views, () => setState(() => memories = null));
    }
    final target = sim.nextCityRank;
    final repairs = sim.cityRepairs;
    return Column(
      children: [
        Row(
          children: [
            Expanded(flex: 5, child: _banner()),
            const SizedBox(width: 7),
            if (target != null)
              Expanded(
                flex: 3,
                child: HudAction(
                  'Metas',
                  Icons.auto_awesome,
                  () => setState(() => page = _CityPage.goals),
                  selected: page == _CityPage.goals,
                  emphasis: page == _CityPage.goals,
                ),
              ),
            Expanded(
              flex: 3,
              child: HudAction.illustrated(
                'Servicios',
                Sigil(repairs.isEmpty ? 'temple' : 'tools', size: 25),
                () => setState(() => page = _CityPage.services),
                selected: page == _CityPage.services,
                emphasis: page == _CityPage.services,
              ),
            ),
            Expanded(
              flex: 3,
              child: HudAction.illustrated(
                'Barrios',
                const Sigil('map', size: 25),
                () => setState(() => page = _CityPage.districts),
                selected: page == _CityPage.districts,
                emphasis: page == _CityPage.districts,
              ),
            ),
            const SizedBox(width: 7),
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
          child: page == _CityPage.districts
              ? DistrictsPanel(
                  sim: sim,
                  selected: district,
                  onSelect: (value) => setState(() => district = value),
                  locate: widget.locate,
                  manage: widget.manage,
                  trade: widget.trade,
                )
              : page == _CityPage.services || target == null
              ? _services(repairs, target)
              : _goals(target),
        ),
      ],
    );
  }

  Widget _banner() => SizedBox(
    height: 48,
    child: IllustratedPanel(
      Venue.world,
      banner: true,
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 7),
        child: Row(
          children: [
            const Sigil('wreath', size: 33),
            const SizedBox(width: 6),
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(sim.cityRank.label, style: hudTitle(22, hudCream)),
                      Text(
                        'Desde el día ${sim.citySince}',
                        style: hudLetter(12, hudGold, true),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _columns(Widget left, Widget right) => Row(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Expanded(flex: 40, child: left),
      const SizedBox(width: 10),
      Expanded(
        flex: 60,
        child: HudTablet(
          right,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        ),
      ),
    ],
  );

  Widget _goals(CityRank target) {
    final needs = sim.cityNeeds;
    final left = needs.where((n) => !n.met).length;
    final first = left > 0 ? needs.indexWhere((n) => !n.met) : null;
    final index = selectedNeed ?? first;
    final ready = left == 0 && sim.canManageVillage && draft != null;
    return _columns(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(5, 2, 4, 5),
            child: Text(
              'Requisitos · ${needs.length - left}/${needs.length}',
              style: hudTitle(18),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              key: ValueKey(target),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (i, need) in needs.indexed)
                    _need(need, i, i == index),
                ],
              ),
            ),
          ),
        ],
      ),
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: SingleChildScrollView(
              key: ValueKey((target, index)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Próximo rango · ${target.label}', style: hudTitle(20)),
                  const SizedBox(height: 3),
                  if (index != null)
                    Text(
                      needs[index].met
                          ? '${needs[index].label} · ${needs[index].current} en total. Objetivo cumplido.'
                          : needs[index].hint,
                      style: hudLetter(
                        13,
                        needs[index].met ? hudCyan : hudMuted,
                      ),
                    )
                  else
                    Text(
                      'Metas cumplidas. Elige una mejora.',
                      style: hudLetter(13, hudCyan, true),
                    ),
                  const SizedBox(height: 6),
                  for (final option in CityPolicy.values) _option(option),
                  if (!sim.canManageVillage)
                    Text(
                      'Solo puedes ascender de día, en el exterior.',
                      style: hudLetter(13, hudRose),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 4),
          HudAction.illustrated(
            'Mejorar a ${target.label}',
            const Sigil('wreath', size: 25),
            ready ? () => _confirm(target, draft!) : null,
            emphasis: ready,
          ),
        ],
      ),
    );
  }

  Widget _need(CityNeed need, int index, bool active) {
    final count = '${need.met ? need.target : need.current}/${need.target}';
    return HudAction(
      '${need.label} · $count${need.met ? ' · Cumplido' : ''}',
      Icons.info_outline,
      () => setState(() => selectedNeed = index),
      selected: active,
      height: 46,
      content: Row(
        children: [
          Sigil(need.icon, size: 26),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              need.label,
              style: hudLetter(13, active ? hudGold : hudCream, true),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 4),
          Text(count, style: hudLetter(13, need.met ? hudCyan : hudGold, true)),
          const SizedBox(width: 2),
          Icon(
            need.met ? Icons.check_rounded : Icons.chevron_right,
            color: need.met ? hudCyan : hudGold,
            size: 16,
          ),
        ],
      ),
    );
  }

  Widget _option(CityPolicy option) {
    final selected = draft == option;
    return Semantics(
      button: true,
      selected: selected,
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: BronzeButton(
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 46),
            child: Row(
              children: [
                _crest(option),
                const SizedBox(width: 7),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(option.label, style: hudLetter(14, hudGold, true)),
                      Text(option.benefit, style: hudLetter(12, hudCream)),
                    ],
                  ),
                ),
                Icon(
                  selected ? Icons.check_circle : Icons.radio_button_unchecked,
                  size: 18,
                  color: selected ? hudCyan : hudMuted,
                ),
              ],
            ),
          ),
          () => setState(() => draft = option),
          active: selected,
          inset: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        ),
      ),
    );
  }

  Sigil _crest(CityPolicy policy) =>
      Sigil(policy == CityPolicy.workshops ? 'tools' : 'wall', size: 30);

  Future<void> _confirm(CityRank target, CityPolicy choice) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        backgroundColor: hudInk.withAlpha(255),
        shape: const BeveledRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
          side: BorderSide(color: hudGold),
        ),
        constraints: const BoxConstraints(maxWidth: 500),
        insetPadding: const EdgeInsets.symmetric(horizontal: 26, vertical: 8),
        scrollable: true,
        title: Text('${target.label} · ${choice.label}', style: hudTitle(23)),
        content: Text(
          '${choice.benefit}\n\nEsta elección dura toda la campaña. No cuesta recursos.',
          style: hudLetter(15, hudCream),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: Text('Cancelar', style: hudLetter(14, hudMuted, true)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: Text('Confirmar', style: hudLetter(14, hudCyan, true)),
          ),
        ],
      ),
    );
    if (!mounted || yes != true) return;
    final advanced = sim.advanceCity(target, choice);
    setState(() {
      selectedNeed = null;
      draft = null;
      notice = advanced ? 'Nuevo rango · ${target.label}' : null;
      if (advanced || sim.cityRepairs.isNotEmpty) page = _CityPage.services;
    });
  }

  Widget _rank(CityRank rank, List<CityPolicy> choices) {
    final earned = rank.index <= choices.length;
    final next = rank.index == choices.length + 1;
    final selected = rank.index == choices.length;
    final choice = earned ? choices[rank.index - 1] : null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          if (choice != null)
            _crest(choice)
          else if (next)
            const Sigil('wreath', size: 30)
          else
            const SizedBox.square(
              dimension: 30,
              child: Icon(Icons.lock_outline, size: 15, color: hudMuted),
            ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              rank.label,
              style: hudLetter(
                14,
                selected
                    ? hudCyan
                    : next
                    ? hudGold
                    : earned
                    ? hudCream
                    : hudMuted,
                earned || next,
              ),
            ),
          ),
          if (earned || next) ...[
            const SizedBox(width: 4),
            Text(
              choice?.label ?? 'Siguiente',
              style: hudLetter(12, next ? hudGold : hudMuted),
            ),
          ],
        ],
      ),
    );
  }

  Widget _services(List<CityNeed> repairs, CityRank? next) {
    final choices = sim.cityChoices;
    final views = sim.cityMilestones;
    return _columns(
      SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Camino al reino', style: hudTitle(18)),
            const SizedBox(height: 5),
            if (views.isNotEmpty)
              HudAction(
                'Ver recuerdos',
                Icons.menu_book,
                () => setState(() => memories = views),
              ),
            for (final rank in CityRank.values.skip(1)) _rank(rank, choices),
          ],
        ),
      ),
      SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              notice ??
                  (next == null
                      ? 'Rango máximo'
                      : 'Próximo rango · ${next.label}'),
              style: hudTitle(20),
            ),
            const SizedBox(height: 5),
            if (repairs.isNotEmpty) ...[
              Text(
                'Recupera los servicios',
                style: hudLetter(14, hudRose, true),
              ),
              const SizedBox(height: 3),
              Text(
                'Conservas el rango y sus mejoras.',
                style: hudLetter(13, hudCream),
              ),
              for (final need in repairs) ...[
                const SizedBox(height: 8),
                Text(
                  '${need.label} · ${need.current}/${need.target}',
                  style: hudLetter(13, hudGold, true),
                ),
                Text(need.hint, style: hudLetter(13, hudMuted)),
              ],
              const Divider(height: 15, color: Color(0x596D819E)),
            ],
            if (choices.isEmpty)
              Text(
                'Cumple las metas de Aldea para activar tu primer servicio.',
                style: hudLetter(13, hudMuted),
              )
            else ...[
              Text('Beneficios activos', style: hudLetter(14, hudCyan, true)),
              if (sim.workshops > 0)
                _bonus(
                  CityPolicy.workshops,
                  sim.workshops,
                  'Espacio para ${sim.cityPantryBonus} raciones más y −${sim.cityWearReduction} % de desgaste por lote.',
                ),
              if (sim.bastions > 0)
                _bonus(
                  CityPolicy.bastions,
                  sim.bastions,
                  '−${sim.cityWallReduction} % de daño recibido por muros y puertas.',
                ),
              if (notice != null && next != null)
                Text(
                  'Próximo rango · ${next.label}',
                  style: hudLetter(13, hudGold, true),
                ),
              if (next == null)
                Text(
                  'El reino sigue en pie. Defiende el altar todas las noches que puedas.',
                  style: hudLetter(13, hudMuted),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _bonus(CityPolicy choice, int count, String description) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      children: [
        _crest(choice),
        const SizedBox(width: 7),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${choice.label} ×$count',
                style: hudLetter(14, hudGold, true),
              ),
              Text(description, style: hudLetter(13, hudCream)),
            ],
          ),
        ),
      ],
    ),
  );
}
