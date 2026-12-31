import 'package:material_ui/material_ui.dart';
import 'package:last_altar/game/simulation.dart' show CityMilestone, CityPolicy;
import 'package:last_altar/render/scene.dart' show cityPlan;

import 'hud_kit.dart';
import 'relics.dart';

/// A read-only album of earned ranks. There is no second simulation to save.
class CityHistory extends StatefulWidget {
  const CityHistory(this.views, this.close, {super.key});
  final List<CityMilestone> views;
  final VoidCallback close;

  @override
  State<CityHistory> createState() => _CityHistoryState();
}

class _CityHistoryState extends State<CityHistory> {
  late int index = widget.views.length - 1;
  int? reference;

  VoidCallback? _browse(int direction) {
    var next = index + direction;
    if (next == reference) next += direction;
    if (next < 0 || next >= widget.views.length) return null;
    return () => setState(() => index = next);
  }

  Widget _paired(CityMilestone view, CityMilestone other) => Expanded(
    child: Column(
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            '${view.rank.label}  ·  Día ${view.day}',
            style: hudTitle(19),
          ),
        ),
        Expanded(child: cityPlan(view, match: other)),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            '${view.population} habitantes · ${view.buildings} estructuras',
            style: hudLetter(13),
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final view = widget.views[index];
    const side = 2 * CityMilestone.radius + 1;
    final total = widget.views.length;
    final outside = view.buildings - view.sites.length;
    final affinity = switch (view.affinity.sign) {
      1 => 'Divinidad · ${view.affinity}',
      -1 => 'Corrupción · ${view.affinity.abs()}',
      _ => 'Afinidad neutral',
    };
    return Column(
      children: [
        Row(
          children: [
            const Sigil('book', size: 32),
            const SizedBox(width: 8),
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text('Memoria del altar', style: hudTitle(23)),
                ),
              ),
            ),
            if (total > 1) ...[
              HudAction(
                reference == null ? 'Comparar planos' : 'Ver un plano',
                reference == null ? Icons.compare : Icons.close_fullscreen,
                () => setState(() {
                  if (reference == null) {
                    reference = index;
                    index = index == 0 ? total - 1 : 0;
                  } else {
                    index = reference!;
                    reference = null;
                  }
                }),
                tooltip: true,
              ),
              HudAction(
                'Ascenso anterior',
                Icons.chevron_left,
                _browse(-1),
                tooltip: true,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  '${index + 1} / $total',
                  style: hudLetter(14, hudCream, true),
                ),
              ),
              HudAction(
                'Ascenso siguiente',
                Icons.chevron_right,
                _browse(1),
                tooltip: true,
              ),
              const SizedBox(width: 10),
            ],
            HudAction(
              'Volver a Servicios',
              Icons.arrow_back,
              widget.close,
              tooltip: true,
            ),
          ],
        ),
        const Divider(height: 12, color: Color(0x596D819E)),
        if (reference case final left?)
          Expanded(
            child: InteractiveViewer(
              maxScale: 4,
              child: Row(
                children: [
                  _paired(widget.views[left], view),
                  const VerticalDivider(color: hudMuted),
                  _paired(view, widget.views[left]),
                ],
              ),
            ),
          )
        else
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: 62,
                  child: HudTablet(
                    DecoratedBox(
                      decoration: const BoxDecoration(
                        gradient: RadialGradient(
                          radius: .85,
                          colors: [Color(0xff283e55), Color(0xff0a1427)],
                        ),
                      ),
                      child: Column(
                        children: [
                          Expanded(
                            child: Semantics(
                              image: true,
                              label:
                                  'Plano de ${view.rank.label} con ${view.sites.length} estructuras',
                              child: InteractiveViewer(
                                key: ValueKey(view),
                                maxScale: 4,
                                child: cityPlan(view),
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 5,
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                'Entorno del altar · $side × $side   ·   Pellizca para ampliar',
                                style: hudLetter(12, hudMuted),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    padding: const EdgeInsets.all(3),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 38,
                  child: SingleChildScrollView(
                    key: ValueKey(index),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Día ${view.day}',
                          style: hudLetter(14, hudCyan, true),
                        ),
                        const SizedBox(height: 4),
                        Text(view.rank.label, style: hudTitle(24, hudCream)),
                        const SizedBox(height: 5),
                        Text(
                          '${view.population} habitantes · ${view.buildings} estructuras',
                          style: hudLetter(13),
                        ),
                        if (outside > 0)
                          Text(
                            '$outside fuera del plano',
                            style: hudLetter(12, hudMuted),
                          ),
                        const Divider(height: 17, color: Color(0x596D819E)),
                        Row(
                          children: [
                            Sigil(
                              view.policy == CityPolicy.workshops
                                  ? 'tools'
                                  : 'wall',
                              size: 29,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                view.policy.label,
                                style: hudTitle(18),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          view.policy.benefit,
                          style: hudLetter(13, hudMuted),
                        ),
                        const SizedBox(height: 11),
                        Text(
                          affinity,
                          style: hudLetter(
                            13,
                            view.affinity < 0 ? hudTwilight : hudGold,
                            true,
                          ),
                        ),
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
}
