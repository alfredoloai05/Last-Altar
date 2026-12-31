part of 'hero_sheet.dart';

/// All the extra information lives in the existing forge pane. Keep the
/// combat HUD free of additional permanent controls.
extension _ForgeBook on _HeroSheetState {
  String get _tideBonus =>
      'Marea · ${w.value('forgeSet')}/3 en uso\n2 piezas · Esquivar a la perfección devuelve 6 de energía.\n3 piezas · Agua + rayo pasa del 30 % al 50 % de daño adicional.';

  Widget _book() => Column(
    children: [
      Row(
        children: [
          HudAction(
            'Volver a la forja',
            Icons.arrow_back,
            () => _selectPage(null),
            tooltip: true,
          ),
          for (final (i, title) in ['Reacciones', 'La Marea', 'Duelo'].indexed)
            Expanded(
              child: HudAction(
                title,
                [
                  Icons.bolt,
                  Icons.shield_outlined,
                  Icons.sports_martial_arts,
                ][i],
                () => _selectPage(i),
                selected: book == i,
                emphasis: book == i,
              ),
            ),
        ],
      ),
      const SizedBox(height: 6),
      Expanded(
        child: switch (book) {
          0 => _reactions(),
          1 => _relics(),
          _ => _duelGuide(),
        },
      ),
    ],
  );

  Widget _layout(List<Widget> catalog, List<Widget> details, Key key) => Row(
    children: [
      Expanded(
        flex: 39,
        child: ListView(key: ValueKey(book), children: catalog),
      ),
      const SizedBox(width: 9),
      Expanded(
        flex: 61,
        child: HudTablet(
          background: _inset,
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          _column(details, key: key),
        ),
      ),
    ],
  );

  Widget _reactions() {
    final r = Reaction.values[reactionIndex];
    final count = sim.reactionsMade(r);
    final pinned = sim.pinnedReaction == r;
    return _layout(
      [
        _fit(
          Text(
            'Descubiertas · ${sim.discoveredReactions}/${Reaction.values.length}',
            style: hudLetter(13, hudCyan, true),
          ),
        ),
        for (final mix in Reaction.values)
          HudAction(
            mix.pair,
            mix == sim.pinnedReaction
                ? Icons.push_pin
                : sim.reactionsMade(mix) > 0
                ? Icons.check_circle_outline
                : Icons.help_outline,
            () => _selectPage(0, entry: mix.index),
            selected: mix == r,
            height: 46,
          ),
      ],
      [
        Text(r.pair, style: hudLetter(13, hudCyan, true)),
        Text(
          count > 0 ? r.title : 'Reacción por descubrir',
          style: hudTitle(22),
        ),
        const SizedBox(height: 6),
        Text(r.hint, style: hudLetter(14)),
        if (count > 0) ...[
          Text('${r.reward} · ${count} ×', style: hudLetter(13, hudGold)),
          const SizedBox(height: 6),
          HudAction(
            pinned ? 'Desfijar receta' : 'Fijar receta',
            Icons.push_pin,
            () => _run(() {
              sim.pinReaction(pinned ? null : r);
              return pinned
                  ? 'Receta retirada'
                  : 'Visible en Alquimia y Hechizos';
            }),
            height: 44,
            emphasis: pinned,
          ),
        ],
      ],
      ValueKey(r),
    );
  }

  Widget _relics() {
    final piece = TidePiece.values[tideIndex];
    final lock = w.tideLock(piece);
    final item = w.bag.indexWhere((e) => TidePiece.of(e) == piece);
    final known = sim.legendSolved('hephaestus');
    return _layout(
      [
        for (final p in TidePiece.values)
          HudAction.illustrated(
            known ? p.title : 'Plano · Día ${p.day}',
            known ? ItemArt(p.base, size: 38) : const Sigil('book', size: 31),
            () => _selectPage(1, entry: p.index),
            selected: p == piece,
            height: 56,
          ),
      ],
      [
        Text(
          known
              ? '${ranks[piece.rank]} · Día ${piece.day}'
              : 'Colección sellada',
          style: hudLetter(13, hudCyan, true),
        ),
        Text(known ? piece.title : 'El yunque perdido', style: hudTitle(23)),
        const SizedBox(height: 6),
        if (!known)
          Text(
            'Sigue el encargo de Hefesto en Objetivos. Extrae hierro en Ceniza y restaura la fragua para leer estos tres planos.',
            style: hudLetter(14),
          )
        else ...[
          Text(piece.story, style: hudLetter(14)),
          const SizedBox(height: 6),
          if (item >= 0)
            HudAction(
              'Ver en Equipo',
              Icons.shield_outlined,
              () => _open(1, item: item),
            )
          else ...[
            _cost(piece.price),
            HudAction(
              lock ?? 'Forjar ${piece.title}',
              Icons.hardware_outlined,
              lock != null ? null : () => _run(() => w.forgeTide(piece)),
              height: 44,
              emphasis: lock == null,
            ),
            ..._sourcing(piece.price),
          ],
          const SizedBox(height: 6),
          Text(_tideBonus, style: hudLetter(13, hudCyan)),
        ],
      ],
      ValueKey(piece),
    );
  }

  List<Widget> _sourcing(Map<String, int> price) => [
    for (final e in price.entries)
      if (sim.stock(e.key) < e.value) ...[
        const SizedBox(height: 7),
        Text(
          '${sim.ingredientName(e.key)} · ${ingredientSources[e.key]}',
          style: hudLetter(13, hudMuted),
        ),
        if (sim.depositFor(e.key) != null && !sim.inDungeon)
          HudAction(
            'Buscar ${sim.ingredientName(e.key).toLowerCase()}',
            Icons.map_outlined,
            () {
              if (sim.seekMaterial(e.key)) {
                widget.close();
              } else {
                _run(() => 'Explora para localizar un depósito accesible.');
              }
            },
            height: 44,
          ),
      ],
  ];

  Widget _duelGuide() => _column([
    Text('Esquiva y responde', style: hudTitle(22)),
    Text(
      'Desliza el escudo justo al recibir el golpe. Tienes 1,8 s para pulsar Atacar e infligir un 35 % más de daño. Puedes activar una pausa breve en Ajustes.',
      style: hudLetter(14),
    ),
    const SizedBox(height: 7),
    Text(
      'Esquivas perfectas · ${w.value('perfectDodges')}     Interrupciones · ${w.value('interruptions')}',
      style: hudLetter(13, hudCyan, true),
    ),
    const Divider(color: _metal),
    Text('Desde el día 5', style: hudTitle(20)),
    Text(
      'El círculo marca dónde caerá el golpe. Una carga o una réplica a tiempo lo interrumpe. Usa Céfiro para librarte de las raíces o del desarme.',
      style: hudLetter(14),
    ),
    for (final type in ['golem', 'warlock', 'harpy', 'sapper'])
      Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Text(
          '${Unit.names[type]} · ${Threat.of(type)!.label} · ${Threat.of(type)!.hint}',
          style: hudLetter(13, Color(Threat.of(type)!.color), true),
        ),
      ),
  ], key: const ValueKey('duel-guide'));
}
