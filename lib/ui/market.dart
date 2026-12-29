import 'package:material_ui/material_ui.dart' hide Simulation;
import '../domain/workshop.dart';
import '../game/simulation.dart';
import 'kit.dart';

class Market extends StatefulWidget {
  const Market(this.sim, this.ritual, this.close, {super.key});
  final Simulation sim;
  final bool ritual;
  final VoidCallback close;
  @override
  State<Market> createState() => _MarketState();
}

class _MarketState extends State<Market> {
  late final w = Workshop(widget.sim);
  String notice = '';
  int? confirm;
  void run(String result) {
    setState(() {
      notice = result;
      confirm = null;
    });
    if (w.s.choices.isNotEmpty || w.s.showingBoss) widget.close();
  }

  @override
  Widget build(BuildContext context) {
    final s = w.s;
    final stock = w.offers;
    final rare = w.rareTrader;
    final r = widget.ritual;
    return Tablet(
      r
          ? 'El precio del Vacío'
          : rare
          ? 'El mercader de reliquias'
          : 'La caravana',
      widget.close,
      SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (r) ...[
              Text(
                'Pactos · ${w.value("pacts")}      Afinidad · ${s.affinity}      Vida máxima · ${s.maxHp.floor()}',
                style: book(18),
              ),
              const Text(
                'Cada pacto otorga 4 de daño y 2 fragmentos del Vacío. Pierdes 12 de afinidad, o 20 al ofrendar divinidad. Cada tercer pacto atrae a un jefe. Las pérdidas duran toda la campaña.',
                style: small,
              ),
              for (int i = 0; i < sacrifices.length; i++)
                ListEntry(
                  sacrifices[i],
                  i == 6
                      ? 'La primera pieza disponible sin equipar'
                      : i == 5
                      ? 'Hasta tres veces por campaña'
                      : '',
                  confirm == i
                      ? Wrap(
                          spacing: 5,
                          children: [
                            Rune(
                              'Cancelar',
                              () => setState(() => confirm = null),
                            ),
                            Rune(
                              'Confirmar',
                              () => run(
                                w.offer(i)
                                    ? 'El Vacío ha aceptado tu ofrenda'
                                    : 'No puedes hacer esa ofrenda ahora',
                              ),
                              lit: true,
                            ),
                          ],
                        )
                      : Rune('Ofrecer', () => setState(() => confirm = i)),
                ),
            ] else if (!w.trader) ...[
              const Text(
                'El campamento está vacío. Los mercaderes llegan algunos días. Visita una aldea para abrir una ruta de comercio diurna.',
                style: small,
              ),
            ] else ...[
              Text(
                'Oro · ${s.resources["gold"]}      Mochila · ${w.bag.length} / ${w.space}',
                style: book(19),
              ),
              for (int i = 0; i < stock.length; i++)
                ListEntry(
                  '${resourcesEs[stock[i].$1]} × ${stock[i].$2}',
                  'En almacén · ${s.resources[stock[i].$1]}',
                  Rune('${stock[i].$3} de oro', () => run(w.buy(i))),
                ),
              ListEntry(
                rare ? 'Pieza legendaria' : 'Pieza rara',
                'Una pieza sorpresa por visita',
                Rune(
                  w.d['purchase'] == s.day
                      ? 'Agotada'
                      : '${rare ? 140 : 42} de oro',
                  w.d['purchase'] == s.day ? null : () => run(w.buy(3)),
                ),
              ),
              ListEntry(
                'Encargo de la aldea',
                'Entrega 5 hierbas y 3 de hierro por 28 de oro, 1 esencia y 20 de experiencia.',
                Rune(
                  w.d['errand'] == s.day ? 'Hecho' : 'Entregar',
                  w.d['errand'] == s.day ? null : () => run(w.errand()),
                ),
              ),
              Text('Vender equipo', style: book(20)),
              if (w.bag.isEmpty)
                const Text('Aún no tienes piezas que vender.', style: small),
              for (final e in w.bag)
                ListEntry(
                  classes[e['id']],
                  ranks[e['rank']],
                  Rune(
                    e['equipped']
                        ? 'En uso'
                        : 'Vender · ${7 + 9 * e['rank']} de oro',
                    e['equipped'] ? null : () => run(w.sell(e)),
                  ),
                ),
            ],
          ],
        ),
      ),
      footer: notice.isEmpty
          ? null
          : Text(notice, style: const TextStyle(color: gold)),
    );
  }
}
