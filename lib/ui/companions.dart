part of 'explore.dart';

class _Companions extends StatefulWidget {
  const _Companions(this.sim, this.close);
  final Simulation sim;
  final VoidCallback close;
  @override
  State<_Companions> createState() => _CompanionsState();
}

class _CompanionsState extends State<_Companions> {
  Simulation get sim => widget.sim;
  late final bool _canVisitShrine = sim.canVisit('shrine');
  Unit? selected;
  String note = '';
  bool bonding = false;
  late bool visiting =
      sim.shrines > 0 && !sim.inDungeon && sim.extra['companionChange'] == null;

  Future<void> _name(Unit pet) async {
    var value = pet.bond?.name ?? '';
    final name = await showDialog<String>(
      context: context,
      builder: (dialog) => AlertDialog(
        scrollable: true,
        title: Text('Nombre · ${pet.species}', style: hudTitle(21)),
        content: TextFormField(
          initialValue: value,
          autofocus: true,
          maxLength: 14,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(hintText: pet.species),
          onChanged: (text) => value = text,
          onFieldSubmitted: (text) => Navigator.pop(dialog, text),
        ),
        actions: [
          HudAction('Cancelar', Icons.close, () => Navigator.pop(dialog)),
          HudAction(
            'Guardar',
            Icons.check,
            () => Navigator.pop(dialog, value),
            emphasis: true,
          ),
        ],
      ),
    );
    if (mounted && name != null) {
      _act(
        () => sim.renamePet(pet, name),
        'Elige un nombre de hasta 14 letras.',
      );
    }
  }

  void _act(bool Function() action, String failure) {
    final ok = action();
    setState(() => note = ok ? '' : failure);
  }

  @override
  Widget build(BuildContext context) {
    final pets = sim.pets;
    final count = pets.where((p) => p.active).length;
    final pet = pets.contains(selected)
        ? selected
        : pets.where((p) => p.active).firstOrNull ?? pets.firstOrNull;
    final guards = sim.garrison.toList();
    final hasGroup = pet != null || guards.isNotEmpty;
    return LayoutBuilder(
      builder: (context, box) {
        final compact = box.maxWidth < 730 || box.maxHeight < 305;
        final ride = sim.canRide && !sim.inDungeon
            ? HudAction.illustrated(
                sim.mounted ? 'Desmontar' : 'Montar',
                SizedBox.square(
                  dimension: compact ? 31 : 38,
                  child: petPortrait('horse', sim.affinity),
                ),
                () => setState(sim.ride),
                selected: sim.mounted,
                tooltip: compact || box.maxWidth < 890,
                height: compact ? 40 : 44,
              )
            : null;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: 37,
              child: HudTablet(
                padding: EdgeInsets.all(compact ? 8 : 13),
                bonding && pet != null
                    ? SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: _gift(pet, compact),
                        ),
                      )
                    : !hasGroup || visiting
                    ? _shrine(compact, ride, hasGroup)
                    : _group(compact, ride, guards, pet),
              ),
            ),
            SizedBox(width: compact ? 9 : 16),
            Expanded(
              flex: 63,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: _title('paw', 'Contigo', '$count / 2'),
                        ),
                      ),
                      if (pet != null)
                        Flexible(
                          child: HudAction.illustrated(
                            bonding ? 'Órdenes' : 'Vínculo · ${sim.trust(pet)}',
                            Sigil(bonding ? 'shield' : 'heart', size: 21),
                            () => setState(() {
                              bonding = !bonding;
                              note = '';
                            }),
                            selected: bonding,
                            height: 40,
                          ),
                        ),
                      const SizedBox(width: 5),
                      const ResourceArt('herb'),
                      const SizedBox(width: 4),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 48),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '${sim.resources['herb'] ?? 0}',
                            style: hudLetter(14, hudCyan, true),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (note.isNotEmpty)
                    Text(
                      note,
                      style: hudLetter(13, hudRose, true),
                      semanticsLabel: note,
                    ),
                  const SizedBox(height: 4),
                  Expanded(
                    child: pet == null ? _empty() : _roster(pet, compact),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _title(String symbol, String name, String count) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Sigil(symbol, size: 28),
      const SizedBox(width: 5),
      Flexible(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(name, style: hudTitle(19)),
        ),
      ),
      const SizedBox(width: 7),
      Text(count, style: hudLetter(15, hudCyan, true)),
    ],
  );

  Widget _portrait(String kind, double size, {bool wild = false}) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      gradient: RadialGradient(
        colors: [
          wild ? const Color(0x956E5439) : const Color(0xA6366478),
          const Color(0x00478996),
        ],
      ),
    ),
    child: petPortrait(kind, wild ? 0 : sim.affinity),
  );

  Widget _shrine(
    bool compact,
    Widget? ride,
    bool hasGroup,
  ) => SingleChildScrollView(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: hasGroup
                  ? HudAction(
                      'Ver grupo',
                      Icons.pets,
                      () => setState(() {
                        visiting = false;
                        note = '';
                      }),
                    )
                  : _title('temple', 'Santuarios', '${sim.shrines}'),
            ),
            if (ride != null) ride,
          ],
        ),
        const SizedBox(height: 4),
        if (sim.inDungeon)
          Text(
            'Regresa al exterior para buscar un santuario.',
            style: hudLetter(14),
          )
        else if (sim.shrines > 0)
          ..._encounter(compact)
        else ...[
          Center(child: Sigil('paw', size: compact ? 40 : 72)),
          Text(
            _canVisitShrine
                ? 'Cada santuario permite un vínculo y se renueva en cuatro días.'
                : 'Busca huellas al explorar. Los santuarios se renuevan en cuatro días.',
            style: hudLetter(compact ? 13 : 15, hudMuted),
            textAlign: TextAlign.center,
          ),
          if (_canVisitShrine) _visit(),
        ],
      ],
    ),
  );

  Widget _visit() => HudAction('Ir al santuario', Icons.near_me_outlined, () {
    if (sim.visit('shrine')) widget.close();
  }, emphasis: true);

  Widget _group(bool compact, Widget? ride, List<Unit> guards, Unit? pet) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!sim.inDungeon &&
              (sim.shrines > 0 || _canVisitShrine || ride != null))
            Row(
              children: [
                Expanded(
                  child: sim.shrines > 0
                      ? HudAction(
                          'Santuario · ${sim.shrines}',
                          Icons.temple_buddhist,
                          () => setState(() {
                            visiting = true;
                            note = '';
                          }),
                          emphasis: true,
                        )
                      : _canVisitShrine
                      ? _visit()
                      : Text('Montura', style: hudLetter(13, hudMuted)),
                ),
                if (ride != null) ride,
              ],
            ),
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                for (final slot in CompanionSlot.values)
                  _member(sim.escort(slot), pet, slot.label, compact),
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 5, 0, 2),
                  child: Text(
                    'Guarnición · ${guards.length}',
                    style: hudLetter(13, hudGold, true),
                  ),
                ),
                if (guards.isEmpty || sim.inDungeon)
                  Text(
                    sim.inDungeon
                        ? 'El exterior está en pausa.'
                        : 'Las reservas defienden el altar.',
                    style: hudLetter(12, hudMuted),
                  ),
                for (final guard in guards)
                  _member(guard, pet, guard.slot.label, compact),
              ],
            ),
          ),
        ],
      );

  Widget _member(Unit? member, Unit? selectedPet, String place, bool compact) {
    final current = member != null && selectedPet == member;
    final ready = member != null && (!sim.inDungeon || member.active);
    return HudAction(
      '$place · ${member?.title ?? 'Libre'}',
      Icons.pets,
      ready
          ? () => setState(() {
              selected = member;
              note = '';
            })
          : null,
      height: compact ? 47 : 57,
      selected: current,
      content: Row(
        children: [
          if (member != null)
            _portrait(member.type, compact ? 36 : 43)
          else
            SizedBox.square(
              dimension: compact ? 36 : 43,
              child: Icon(
                place == CompanionSlot.air.label ? Icons.air : Icons.pets,
                color: hudMuted,
                size: 18,
              ),
            ),
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(place, style: hudLetter(11, current ? hudGold : hudMuted)),
                Text(
                  member?.title ?? 'Libre',
                  style: hudLetter(13, current ? hudGold : hudCream, true),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (member != null && !member.active) const Sigil('shield', size: 19),
        ],
      ),
    );
  }

  Widget _empty() => Center(
    child: SingleChildScrollView(
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              children: [
                _portrait('wolf', 96, wild: true),
                _portrait('phoenix', 124, wild: true),
                _portrait('lion', 96, wild: true),
              ],
            ),
          ),
          Text(
            sim.inDungeon
                ? 'Has entrado sin compañía.'
                : 'Una plaza de tierra y otra de aire.',
            style: hudLetter(15, hudCream, true),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            sim.inDungeon
                ? 'Elige tu pareja al volver al exterior.'
                : 'Rescata o desafía a una criatura. Ofrece el tributo y elige su nombre y sus órdenes.',
            style: hudLetter(13, hudMuted),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    ),
  );

  List<Widget> _encounter(bool compact) {
    final kind = sim.wildKind;
    final (key, amount, label) = sim.offering;
    return [
      Row(
        children: [
          _portrait(kind, compact ? 56 : 94, wild: true),
          const SizedBox(width: 5),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${Unit.names[kind]} · ${CompanionSlot.of(kind).label}',
                  style: hudLetter(compact ? 15 : 18, hudCream, true),
                ),
                Text(
                  sim.challengeActive
                      ? 'En combate'
                      : sim.trusted
                      ? 'Confía en ti'
                      : 'Sin vínculo',
                  style: hudLetter(13, hudCyan),
                ),
              ],
            ),
          ),
        ],
      ),
      if (sim.challengeActive)
        Text(
          'Supera el desafío en el mundo antes de ofrecer tu tributo.',
          style: hudLetter(14),
        )
      else if (sim.trusted) ...[
        Row(
          children: [
            ResourceArt(key),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                'Ofrenda · $amount $label. Tienes ${sim.resources[key] ?? 0}.',
                style: hudLetter(13),
              ),
            ),
          ],
        ),
        HudAction.illustrated(
          'Domesticar',
          const Sigil('paw', size: 23),
          () => _act(() {
            if (!sim.tame()) return false;
            selected = sim.pets.last;
            visiting = false;
            return true;
          }, 'Te faltan materiales para la ofrenda.'),
          emphasis: true,
        ),
        Text(
          sim.escort(CompanionSlot.of(kind)) == null
              ? 'Al unirse te seguirá. Pulsa Poner nombre para darle un apodo.'
              : 'Su plaza ya está ocupada. Defenderá el altar hasta que elijas el relevo.',
          style: hudLetter(12, hudMuted),
        ),
      ] else ...[
        Text(
          'Tras el rescate o el combate, ofrece $amount $label.',
          style: hudLetter(compact ? 13 : 14, hudMuted),
        ),
        const SizedBox(height: 4),
        HudAction.illustrated(
          'Rescatar · 2 hierbas',
          const ResourceArt('herb'),
          () => _act(sim.rescue, 'Necesitas 2 hierbas.'),
          emphasis: true,
        ),
        HudAction.illustrated('Desafiar', const Sigil('shield', size: 23), () {
          if (sim.challenge()) widget.close();
        }),
      ],
    ];
  }

  String _orderTip(Unit pet) {
    final range = sim
        .companionRange(pet)
        .toString()
        .replaceFirst(RegExp(r'\.0$'), '')
        .replaceAll('.', ',');
    return switch (pet.order) {
      'Atacar' =>
        'Busca rivales a $range casillas. Pulsa Seguir para cancelar.',
      'Defender' =>
        sim.inDungeon
            ? 'Te protege a $range casillas en la sala. Pulsa Seguir para cancelar.'
            : 'Vigila hasta $range casillas desde su puesto en el altar. Pulsa Seguir para llamarlo.',
      'Permanecer' =>
        'Mantiene su posición y ataca a $range casillas. Pulsa Seguir para llamarlo.',
      _ =>
        'Te acompaña y busca amenazas a $range casillas. Elige otra orden para cambiar su conducta.',
    };
  }

  Widget _roster(Unit pet, bool compact) {
    final previous = sim.escort(pet.slot);
    final change = sim.extra['companionChange'] as String?;
    final named = pet.bond?.name.isNotEmpty == true;
    const orders = {
      'Seguir': 'paw',
      'Atacar': 'helmet',
      'Defender': 'shield',
      'Permanecer': 'tower',
    };
    void order(String value) => _act(() {
      if (!sim.assign(pet, value)) return false;
      // Keep the same target even when it was selected by default.
      selected = pet;
      return true;
    }, 'Orden no disponible en este momento.');
    return SingleChildScrollView(
      key: ValueKey((pet, bonding)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (change != null)
            Row(
              children: [
                Expanded(
                  child: Text(change, style: hudLetter(13, hudGold, true)),
                ),
                HudAction(
                  'Entendido',
                  Icons.check,
                  () => setState(() {
                    sim.extra.remove('companionChange');
                    if (sim.message == change) sim.dismissNotice();
                  }),
                  tooltip: true,
                ),
              ],
            ),
          if (bonding)
            ..._training(pet)
          else ...[
            HudTablet(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
              Row(
                children: [
                  _portrait(pet.type, compact ? 68 : 96),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          pet.title,
                          style: hudLetter(compact ? 16 : 19, hudCream, true),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          '${pet.slot.label} · ${pet.active ? pet.order : 'Defiende el altar'}',
                          style: hudLetter(13, hudGold, true),
                        ),
                        const SizedBox(height: 5),
                        HudMeter(pet.hp, pet.maxHp, hudCyan, height: 7),
                        const SizedBox(height: 3),
                        Text(
                          '${pet.hp.ceil()} / ${pet.maxHp.ceil()} de vida',
                          style: hudLetter(12, hudMuted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 3),
                  HudAction(
                    'Cambiar nombre',
                    Icons.edit,
                    () => _name(pet),
                    tooltip: true,
                  ),
                  HudAction.illustrated(
                    'Curar · 1 hierba',
                    const Sigil('heart', size: 24),
                    pet.hp < pet.maxHp
                        ? () =>
                              _act(() => sim.tend(pet), 'Te falta una hierba.')
                        : null,
                    tooltip: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            if (pet.active) ...[
              Row(
                children: [
                  for (final entry in orders.entries)
                    Expanded(
                      child: HudAction.illustrated(
                        entry.key,
                        Sigil(entry.value, size: compact ? 17 : 22),
                        () => order(entry.key),
                        selected: entry.key == pet.order,
                        emphasis: entry.key == pet.order,
                        height: compact ? 40 : 44,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(_orderTip(pet), style: hudLetter(13)),
              if (!sim.inDungeon)
                HudAction.illustrated(
                  'Enviar a la guarnición',
                  const Sigil('altar', size: 22),
                  () => order('Guarnición'),
                ),
            ] else ...[
              Text(
                previous == null
                    ? 'La plaza de ${pet.slot.label.toLowerCase()} está libre. Puedes llevarte a ${pet.title}.'
                    : 'Si eliges a ${pet.title}, ${previous.title} regresa a defender el altar.',
                style: hudLetter(14, hudCream),
              ),
              const SizedBox(height: 6),
              HudAction.illustrated(
                'Elegir · ${pet.slot.label}',
                const Sigil('paw', size: 23),
                () => order('Seguir'),
                emphasis: true,
              ),
            ],
            if (!named) HudAction('Poner nombre', Icons.edit, () => _name(pet)),
            const SizedBox(height: 4),
            Text(
              'Las bajas son definitivas. La montura solo sirve para viajar.',
              style: hudLetter(12, hudMuted),
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _gift(Unit pet, bool compact) {
    final gift = sim.gift(pet);
    final available = sim.callUnavailable(pet);
    final trust = sim.trust(pet);
    final passive = trust >= BondActions.passiveTrust;
    final damage = switch (sim.companionElement(pet)) {
      'fire' => 'Fuego',
      'divine' => 'Divino',
      'void' => 'Vacío',
      _ => 'Físico',
    };
    return [
      Row(
        children: [
          if (!compact) _portrait(pet.type, 78),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  pet.title,
                  style: hudLetter(16, hudCream, true),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Vínculo · $trust / ${BondActions.maxTrust}',
                    style: hudLetter(13, hudGold, true),
                  ),
                ),
                const SizedBox(height: 4),
                HudMeter(trust, BondActions.maxTrust, hudGold, height: 7),
              ],
            ),
          ),
          HudAction(
            'Cambiar nombre',
            Icons.edit,
            () => _name(pet),
            tooltip: true,
          ),
        ],
      ),
      const SizedBox(height: 6),
      Text(gift.call, style: hudTitle(compact ? 19 : 23)),
      const SizedBox(height: 4),
      Text(gift.effect, style: hudLetter(13)),
      const SizedBox(height: 4),
      HudAction.illustrated(
        'Activar · ${BondActions.callCost} energía',
        const Sigil('star', size: 22),
        available == null
            ? () {
                if (sim.callPet(pet)) widget.close();
              }
            : null,
        emphasis: available == null,
      ),
      Text(
        available ?? 'Recarga · ${BondActions.callDelay.round()} s',
        style: hudLetter(12, available == null ? hudCyan : hudMuted),
      ),
      const Divider(height: 16),
      Text(
        passive
            ? 'Pasiva desbloqueada'
            : 'Pasiva · Vínculo ${BondActions.passiveTrust}',
        style: hudLetter(13, passive ? hudCyan : hudGold, true),
      ),
      const SizedBox(height: 4),
      Text(gift.passive, style: hudLetter(13)),
      const SizedBox(height: 7),
      Text(
        'Llamada · Vínculo ${BondActions.activeTrust}',
        style: hudLetter(13, hudGold, true),
      ),
      Text(
        'Llévalo contigo a un máximo de ${BondActions.callRadius} casillas. La llamada se recarga en ${BondActions.callDelay.round()} s.',
        style: hudLetter(12, hudMuted),
      ),
      const SizedBox(height: 7),
      Text(
        'Afinidad ${sim.affinity} · $damage',
        style: hudLetter(13, hudGold, true),
      ),
      Text(
        pet.type == 'phoenix'
            ? 'Su aspecto cambia con tu afinidad. El fénix siempre ataca con fuego.'
            : 'Al alcanzar +${BondActions.elementThreshold} o −${BondActions.elementThreshold} cambia de aspecto. Sus golpes pasan a ser divinos o del Vacío, respectivamente.',
        style: hudLetter(12, hudMuted),
      ),
    ];
  }

  List<Widget> _training(Unit pet) {
    final trust = sim.trust(pet);
    final ready = !sim.night && !sim.inDungeon;
    final armor = pet.bond?.armor == true;
    final charm = pet.bond?.charm == true;
    return [
      if (ready)
        Text(
          trust < BondActions.maxTrust
              ? 'Cuidados y entrenamiento'
              : 'Vínculo máximo',
          style: hudLetter(14, hudGold, true),
        ),
      if (!ready)
        Text(
          'Entrena y equipa de día, en el exterior.',
          style: hudLetter(13, hudMuted),
        ),
      if (trust < BondActions.maxTrust) ...[
        Row(
          children: [
            Expanded(
              child: HudAction.illustrated(
                pet.bond?.lastCare == sim.day ? 'Ya comió' : 'Alimentar · 1',
                const ResourceArt('herb', size: 21),
                sim.canFeed(pet)
                    ? () => _act(() => sim.feedPet(pet), 'Te falta una hierba.')
                    : null,
              ),
            ),
            Expanded(
              child: HudAction.illustrated(
                pet.bond?.lastTraining == sim.day
                    ? 'Ya entrenó'
                    : 'Entrenar · 3',
                const ResourceArt('gold', size: 21),
                sim.canTrain(pet)
                    ? () => _act(() => sim.trainPet(pet), 'Necesitas 3 de oro.')
                    : null,
              ),
            ),
          ],
        ),
        Text(
          'Por día · curar o alimentar +1, entrenar +2.',
          style: hudLetter(12, hudMuted),
        ),
      ],
      const SizedBox(height: 6),
      Text(
        'Equipo · Coraza +25 de vida · Amuleto +10 % de daño',
        style: hudLetter(13, hudGold, true),
      ),
      HudAction.illustrated(
        armor
            ? 'Coraza equipada · +25 de vida'
            : 'Coraza · 4 hierro y 6 madera',
        const Sigil('shield', size: 22),
        !ready || armor
            ? null
            : () => _act(
                () => sim.equipPet(pet, armor: true),
                'Necesitas 4 de hierro y 6 de madera.',
              ),
        selected: armor,
        height: 40,
      ),
      HudAction.illustrated(
        charm
            ? 'Amuleto equipado · +10 % de daño'
            : 'Amuleto · 6 oro y 2 cristales',
        const Sigil('star', size: 22),
        !ready || charm
            ? null
            : () => _act(
                () => sim.equipPet(pet, armor: false),
                'Necesitas 6 de oro y 2 cristales.',
              ),
        selected: charm,
        height: 40,
      ),
    ];
  }
}
