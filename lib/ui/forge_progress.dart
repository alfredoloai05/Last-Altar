import 'package:material_ui/material_ui.dart' hide Simulation;

import '../game/simulation.dart';
import 'hud_kit.dart';
import 'relics.dart';

/// Mining is a permanent milestone. The offering is today's actual stock.
class ForgeProgress extends StatelessWidget {
  const ForgeProgress(this.sim, {super.key});
  final Simulation sim;

  @override
  Widget build(BuildContext context) {
    final forge = legends[hephaestusVow.id]!;
    final known = sim.legendKnown(forge.id);
    final here = sim.atLegend(forge.id);
    final total = sim.vowTotal(hephaestusVow);
    Widget detail(String label, Widget value) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: hudLetter(12, hudMuted)),
        const SizedBox(height: 3),
        value,
      ],
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: HudTablet(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        background: const Color(0xee0a1629),
        SizedBox(
          width: double.infinity,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 6,
            children: [
              detail(
                'Extraído en Ceniza',
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${sim.ashIron}/$total',
                      style: hudLetter(14, hudCream, true),
                    ),
                    const SizedBox(width: 7),
                    SizedBox(
                      width: 60,
                      child: HudMeter(
                        sim.ashIron.toDouble(),
                        total.toDouble(),
                        hudCyan,
                      ),
                    ),
                  ],
                ),
              ),
              detail(
                'En el almacén',
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final e in forge.offer.entries) ...[
                      ResourceArt(e.key, size: 20),
                      const SizedBox(width: 3),
                      Text(
                        '×${sim.stock(e.key)}',
                        style: hudLetter(
                          14,
                          sim.stock(e.key) >= e.value ? hudCyan : hudGold,
                          true,
                        ),
                      ),
                      if (e.key == 'iron') const SizedBox(width: 8),
                    ],
                  ],
                ),
              ),
              detail(
                'Fragua de Hefesto',
                Text(
                  here
                      ? 'Aquí'
                      : known
                      ? 'Localizada'
                      : 'Por localizar',
                  style: hudLetter(13, here || known ? hudCyan : hudGold, true),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
