import 'package:material_ui/material_ui.dart' hide Simulation;
import '../domain/workshop.dart';
import '../game/simulation.dart';
import 'kit.dart';
import 'bronze.dart';
import 'relics.dart';
import 'venue.dart';

class Market extends StatefulWidget {
  const Market(this.sim, this.ritual, this.close, {super.key, this.onRefuge});
  final Simulation sim;
  final bool ritual;
  final VoidCallback close;
  final VoidCallback? onRefuge;
  @override
  State<Market> createState() => _MarketState();
}

class _MarketState extends State<Market> {
  late final w = Workshop(widget.sim);
  late final bool _canVisitVillage = !w.s.night && w.s.canVisit('village');
  String notice = '';
  int? confirm;
  int tab = 0;
  void run(String result) {
    setState(() {
      notice = result;
      confirm = null;
    });
    if (w.s.choices.isNotEmpty || w.s.showingBoss) widget.close();
  }

  @override
  Widget build(BuildContext context) {
    final ritual = widget.ritual;
    final rare = w.rareTrader;
    return Tablet(
      ritual
          ? 'El precio del Vacío'
          : w.trader && rare
          ? 'El mercader de reliquias'
          : 'La caravana',
      widget.close,
      Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: 32,
            child: _portrait(
              ritual
                  ? 2
                  : !w.trader
                  ? 3
                  : rare
                  ? 1
                  : 0,
            ),
          ),
          const VerticalDivider(width: 24, color: Color(0x887e6a44)),
          Expanded(
            flex: 68,
            child: ritual
                ? _pacts()
                : w.trader
                ? _trade()
                : Center(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('El campamento está vacío', style: book(22)),
                          const SizedBox(height: 10),
                          Text(
                            w.s.inDungeon
                                ? 'Regresa al exterior para comerciar.'
                                : w.s.night
                                ? 'El mercado cierra de noche. Vuelve al amanecer.'
                                : 'Visita una aldea para abrir una ruta de comercio diurna.',
                            style: small,
                          ),
                          if (_canVisitVillage) ...[
                            const SizedBox(height: 10),
                            Rune(
                              'Ir a la aldea',
                              () {
                                if (w.s.visit('village')) widget.close();
                              },
                              icon: Icons.near_me_outlined,
                              lit: true,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
          ),
        ],
      ),
      width: 840,
      footer: notice.isEmpty
          ? null
          : Semantics(
              liveRegion: true,
              child: Text(
                notice,
                style: small.copyWith(color: gold),
                textAlign: TextAlign.center,
              ),
            ),
    );
  }

  Widget _portrait(int id) {
    final s = w.s;
    return Column(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: Stack(
              fit: StackFit.expand,
              children: [
                (id == 2
                        ? Venue.runes
                        : id == 3
                        ? Venue.world
                        : Venue.market)
                    .illustration(focus: const Alignment(.52, 0)),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0x15051224),
                        Color(0x22051224),
                        Color(0xeb081120),
                      ],
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.bottomCenter,
                  child: FractionallySizedBox(
                    heightFactor: .86,
                    child: FittedBox(
                      fit: BoxFit.contain,
                      child: MerchantArt(id, 320),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            [
              'Mercader',
              'Mercader de reliquias',
              'Sacerdote del Vacío',
              'Campamento',
            ][id],
            style: book(21),
          ),
        ),
        const Divider(height: 14, color: Color(0x887e6a44)),
        if (widget.ritual) ...[
          _amount(const Sigil('ritual', size: 22), 'Pactos', w.value('pacts')),
          _amount(
            ResourceArt(s.affinity < 0 ? 'void' : 'divine', size: 22),
            'Afinidad',
            s.affinity,
          ),
          _amount(
            const Sigil('heart', size: 22),
            'Vida máxima',
            s.maxHp.floor(),
          ),
        ] else ...[
          _amount(
            const ResourceArt('gold', size: 22),
            'Oro',
            s.resources['gold']!,
          ),
          _amount(
            const Sigil('bag', size: 22),
            'Mochila',
            '${w.bag.length} / ${w.space}',
          ),
          if (widget.onRefuge != null &&
              s.canManageVillage &&
              s.refugees.isNotEmpty)
            Rune(
              'Refugio · ${s.refugees.length}',
              widget.onRefuge,
              art: const Sigil('temple', size: 22),
              lit: true,
            ),
        ],
      ],
    );
  }

  Widget _amount(Widget glyph, String name, Object value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(
      children: [
        glyph,
        const SizedBox(width: 6),
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(name, style: small),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          '$value',
          style: small.copyWith(color: pearl, fontWeight: FontWeight.w700),
        ),
      ],
    ),
  );

  Widget _trade() {
    final stock = w.offers;
    final bought = w.d['purchase'] == w.s.day;
    final delivered = w.d['errand'] == w.s.day;
    const tabs = [
      ('market', 'Comprar'),
      ('bag', 'Vender'),
      ('scroll', 'Encargo'),
    ];
    return Column(
      children: [
        Row(
          children: [
            for (final (i, t) in tabs.indexed)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Rune(
                    t.$2,
                    () => setState(() {
                      tab = i;
                      notice = '';
                    }),
                    art: Sigil(t.$1, size: 23),
                    lit: tab == i,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Expanded(
          child: SingleChildScrollView(
            key: ValueKey(tab),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (tab == 0) ...[
                  for (final (i, offer) in stock.indexed)
                    _row(
                      ResourceArt(offer.$1, size: 44),
                      '${resourcesEs[offer.$1]} × ${offer.$2}',
                      'En almacén · ${w.s.resources[offer.$1]}',
                      _price(offer.$3, () => run(w.buy(i))),
                    ),
                  _row(
                    const Sigil('chest', size: 44),
                    'Pieza ${ranks[w.pieceRank].toLowerCase()}',
                    'Una pieza sorpresa por visita',
                    bought
                        ? const Rune('Agotada', null)
                        : _price(w.piecePrice, () => run(w.buy(3))),
                  ),
                ] else if (tab == 1) ...[
                  if (w.bag.isEmpty)
                    const Text(
                      'Aún no tienes piezas que vender.',
                      style: small,
                    ),
                  for (final e in w.bag)
                    _row(
                      ItemArt(e['id'], size: 44),
                      classes[e['id']],
                      '${ranks[e['rank']]} · Potencia +${e['power']}',
                      e['equipped'] == true
                          ? const Rune('En uso', null)
                          : _price(
                              7 + 9 * (e['rank'] as int),
                              () => run(w.sell(e)),
                              sell: true,
                            ),
                    ),
                ] else ...[
                  _row(
                    const Sigil('temple', size: 44),
                    'Encargo de la aldea',
                    'Entrega 5 hierbas y 3 de hierro.',
                    Rune(
                      delivered ? 'Hecho' : 'Entregar',
                      delivered ? null : () => run(w.errand()),
                      lit: !delivered,
                    ),
                  ),
                  _amount(
                    const ResourceArt('herb'),
                    'Hierbas',
                    "${w.s.resources['herb']} / 5",
                  ),
                  _amount(
                    const ResourceArt('iron'),
                    'Hierro',
                    "${w.s.resources['iron']} / 3",
                  ),
                  const SizedBox(height: 10),
                  Text('Recompensa', style: book(19)),
                  const Text(
                    '28 de oro, 1 esencia y 20 de experiencia.',
                    style: small,
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _price(int coins, VoidCallback trade, {bool sell = false}) => Rune(
    '${sell ? "Vender · " : ""}$coins de oro',
    trade,
    art: const ResourceArt('gold', size: 21),
    width: sell ? 155 : 115,
  );

  Widget _pacts() {
    const offerings = [
      Sigil('heart', size: 34),
      ResourceArt('wood', size: 34),
      Sigil('star', size: 34),
      ResourceArt('divine', size: 34),
      Sigil('altar', size: 34),
      Sigil('shield', size: 34),
      ItemArt(9, size: 34),
    ];
    final nextBoss = (w.value('pacts') + 1) % 3 == 0;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '+4 de daño   ·   +2 fragmentos del Vacío',
            style: book(19, const Color(0xffffd5a1)),
          ),
          const Text(
            'Pierdes 12 de afinidad, o 20 si ofreces divinidad. Las pérdidas duran toda la campaña.',
            style: small,
          ),
          Text(
            nextBoss
                ? 'El próximo pacto invocará a un jefe.'
                : 'Cada tercer pacto invoca a un jefe.',
            style: small.copyWith(
              color: nextBoss
                  ? const Color(0xffff9489)
                  : const Color(0xffdeb4ff),
            ),
          ),
          const SizedBox(height: 4),
          for (final (i, label) in sacrifices.indexed) ...[
            _row(
              offerings[i],
              label,
              switch (i) {
                6 => 'La primera pieza disponible sin equipar',
                5 => 'Hasta tres veces por campaña',
                _ => '',
              },
              confirm == i
                  ? null
                  : Rune(
                      'Ofrecer',
                      () => setState(() {
                        confirm = i;
                        notice = '';
                      }),
                    ),
            ),
            if (confirm == i)
              Row(
                children: [
                  Expanded(
                    child: Rune(
                      'Cancelar',
                      () => setState(() => confirm = null),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Rune(
                      'Confirmar',
                      () => run(
                        w.offer(i)
                            ? 'El Vacío ha aceptado tu ofrenda'
                            : 'No puedes hacer esa ofrenda ahora',
                      ),
                      lit: true,
                    ),
                  ),
                ],
              ),
          ],
        ],
      ),
    );
  }

  Widget _row(Widget art, String title, String info, Widget? action) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Bronze(
      Row(
        children: [
          art,
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: pearl,
                    fontSize: 15,
                  ),
                ),
                if (info.isNotEmpty) Text(info, style: small),
              ],
            ),
          ),
          if (action != null) ...[const SizedBox(width: 6), action],
        ],
      ),
      inset: const EdgeInsets.symmetric(vertical: 7, horizontal: 9),
      tint: const Color(0xff0c192e),
    ),
  );
}
