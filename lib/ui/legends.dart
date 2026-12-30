part of 'explore.dart';

const _portraits = {
  'persephone': (Vision.persephone, 'Perséfone'),
  'athena': (Vision.athena, 'Atenea'),
  'hephaestus': (Vision.origin, 'Hefesto'),
  'styx': (Vision.threshold, 'Estigia'),
  'crete': (Vision.beast, 'Creta'),
  'titans': (Vision.incomplete, 'Titanes'),
  'olympus': (Vision.spark, 'Olimpo'),
};

/// The same screen is the map's field guide and the local interaction.
class _Legends extends StatefulWidget {
  const _Legends(this.sim, this.selected, this.close, this.onSeal, this.open);
  final Simulation sim;
  final String? selected;
  final VoidCallback close, onSeal;
  final ValueChanged<String>? open;

  @override
  State<_Legends> createState() => _LegendsState();
}

class _LegendsState extends State<_Legends> {
  Simulation get sim => widget.sim;
  late String id =
      widget.selected ??
      sim.latestLegend?.id ??
      sim.legendAt(sim.x.round(), sim.y.round())?.id ??
      legends.keys
          .where((k) => sim.legendKnown(k) && !sim.legendSolved(k))
          .firstOrNull ??
      legends.keys.where((k) => !sim.legendSolved(k)).firstOrNull ??
      legends.keys.first;
  String? feedback;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (_, size) {
      final compact = size.maxWidth < 690 || size.maxHeight < 290;
      final rowHeight = (size.maxHeight / legends.length).clamp(44.0, 60.0);
      final site = legends[id]!;
      final portrait = _portraits[id]!.$1;
      final local = sim.atLegend(id);
      final solved = sim.legendSolved(id);
      final forge = id == hephaestusVow.id && sim.hasAshQuest;
      final known = sim.legendKnown(id);
      final barrier = sim.legendBarrier(site);
      final fight = sim.fightingLegend(id);
      final step = sim.runeCount(id);
      return Row(
        children: [
          SizedBox(
            width: compact ? 148 : 183,
            child: ListView(
              primary: false,
              itemExtent: rowHeight,
              children: [
                for (final (key, (vision, name)) in _portraits.entries.map(
                  (e) => (e.key, e.value),
                ))
                  HudAction(
                    name,
                    Icons.menu_book,
                    () => setState(() {
                      id = key;
                      feedback = null;
                    }),
                    selected: id == key,
                    content: Row(
                      children: [
                        SizedBox.square(
                          dimension: rowHeight - 14,
                          child: VisionPortrait(vision),
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              name,
                              style: hudLetter(
                                compact ? 13 : 15,
                                id == key ? hudGold : hudCream,
                                true,
                              ),
                            ),
                          ),
                        ),
                        if (sim.legendSolved(key))
                          const Icon(Icons.check, size: 16, color: hudCyan)
                        else if (sim.legendKnown(key))
                          const Icon(
                            Icons.place_outlined,
                            size: 15,
                            color: hudGold,
                          )
                        else
                          const Text('?', style: TextStyle(color: hudMuted)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(width: compact ? 8 : 15),
          Expanded(
            child: HudTablet(
              background: const Color(0xEA0B1427),
              padding: EdgeInsets.all(compact ? 9 : 14),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      key: ValueKey(id),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: compact ? 70 : 112,
                                height: compact ? 70 : 112,
                                decoration: BoxDecoration(
                                  gradient: RadialGradient(
                                    colors: [
                                      portrait.color.withValues(alpha: .42),
                                      const Color(0x00071020),
                                    ],
                                  ),
                                ),
                                child: VisionPortrait(
                                  portrait,
                                  key: ValueKey(portrait),
                                  illuminated: true,
                                ),
                              ),
                              SizedBox(width: compact ? 9 : 15),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        site.title,
                                        style: hudTitle(compact ? 19 : 24),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      solved
                                          ? 'Sello recuperado'
                                          : local
                                          ? 'Estás en este lugar'
                                          : known
                                          ? 'Descubierto en el mapa'
                                          : sim.legendBearing(id),
                                      style: hudLetter(
                                        compact ? 12 : 14,
                                        hudCyan,
                                        true,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Plano de ${site.formula.name} · ${site.prize} ×1${id == 'olympus' ? ' · Esencia divina ×1' : ''}',
                                      style: hudLetter(
                                        compact ? 12 : 14,
                                        hudGold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 7),
                          if (forge && !solved) ForgeProgress(sim),
                          if (forge && solved)
                            Text(
                              'Has recuperado el sello. Ya puedes grabar Yunque en un arma con los materiales de la receta.',
                              style: hudLetter(14, hudCream),
                            )
                          else if (!forge && (!local || solved || !compact))
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Text(
                                site.story,
                                style: hudLetter(compact ? 13 : 15, hudMuted),
                              ),
                            ),
                          if (forge && !solved)
                            Text(
                              local
                                  ? 'Ofrenda · ${site.payment}'
                                  : hephaestusVow.hint,
                              style: hudLetter(14, hudCream),
                            )
                          else if (!solved)
                            Text(
                              !local
                                  ? known
                                        ? 'Viaja al lugar para afrontar la prueba.'
                                        : 'Sigue la pista por el terreno explorado. Podrás retomarla al llegar.'
                                  : site.clue,
                              style: hudLetter(compact ? 14 : 16, hudCream),
                            ),
                          if (local && !solved && site.code.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 7),
                              child: Row(
                                children: [
                                  for (final (i, slot)
                                      in site.code.indexed) ...[
                                    if (i > 0)
                                      const Icon(
                                        Icons.chevron_right,
                                        size: 19,
                                        color: hudMuted,
                                      ),
                                    Expanded(
                                      child: DecoratedBox(
                                        decoration: BoxDecoration(
                                          color: i < step
                                              ? const Color(0x2940C5B5)
                                              : const Color(0x4000040F),
                                          border: Border.all(
                                            color: i < step
                                                ? hudCyan
                                                : const Color(0x6655738C),
                                          ),
                                        ),
                                        child: SizedBox(
                                          height: 25,
                                          child: Center(
                                            child: i < step
                                                ? Text(
                                                    site.runes[slot],
                                                    style: hudLetter(
                                                      13,
                                                      hudCyan,
                                                      true,
                                                    ),
                                                  )
                                                : Icon(
                                                    Icons.diamond_outlined,
                                                    size: 15,
                                                    color: i == step
                                                        ? hudGold
                                                        : hudMuted,
                                                  ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          if (local &&
                              !solved &&
                              !forge &&
                              site.offer.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 7),
                              child: Text(
                                site.payment,
                                style: hudLetter(14, hudGold, true),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  if (feedback != null ||
                      local && !solved && !fight && barrier != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        feedback ?? barrier!,
                        style: hudLetter(13, hudRose, true),
                      ),
                    ),
                  const SizedBox(height: 5),
                  if (forge && solved && widget.open != null)
                    HudAction(
                      'Ver Yunque',
                      Icons.auto_awesome,
                      () => widget.open!('anvil'),
                      emphasis: true,
                    )
                  else if (solved || fight)
                    HudAction(
                      fight ? 'Volver al combate' : 'Continuar',
                      Icons.check,
                      widget.close,
                      emphasis: true,
                    )
                  else if (forge &&
                      local &&
                      barrier != null &&
                      sim.pinnedVow != hephaestusVow)
                    HudAction(
                      sim.pinnedVow == null
                          ? 'Fijar encargo'
                          : 'Fijar este encargo',
                      Icons.push_pin_outlined,
                      () {
                        sim.pinVow(hephaestusVow);
                        widget.close();
                      },
                      emphasis: true,
                    )
                  else if (!local)
                    HudAction(
                      known ? 'Ir al lugar' : 'Seguir pista',
                      Icons.near_me_outlined,
                      () {
                        if (sim.followLegend(id)) {
                          widget.close();
                        } else {
                          setState(
                            () => feedback =
                                'Camino bloqueado. Explora otra ruta.',
                          );
                        }
                      },
                      emphasis: true,
                    )
                  else if (site.code.isNotEmpty)
                    Row(
                      children: [
                        for (final (i, name) in site.runes.indexed)
                          Expanded(
                            child: HudAction(
                              name,
                              Icons.auto_awesome,
                              barrier == null ? () => _invoke(rune: i) : null,
                              content: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  name,
                                  style: hudLetter(15, hudGold, true),
                                ),
                              ),
                            ),
                          ),
                      ],
                    )
                  else
                    HudAction(
                      site.guardian == null ? 'Entregar ofrenda' : 'Desafiar',
                      site.guardian == null
                          ? Icons.local_fire_department_outlined
                          : Icons.shield_outlined,
                      barrier == null ? () => _invoke() : null,
                      emphasis: barrier == null,
                    ),
                ],
              ),
            ),
          ),
        ],
      );
    },
  );

  void _invoke({int? rune}) {
    final ok = sim.invokeLegend(id, rune: rune);
    if (sim.legendSolved(id)) widget.onSeal();
    if (sim.fightingLegend(id) || sim.choices.isNotEmpty) {
      widget.close();
      return;
    }
    setState(() => feedback = ok ? null : sim.message);
  }
}
