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
    final pet = pets.contains(selected) ? selected : pets.firstOrNull;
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
                SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (bonding && pet != null)
                        ..._gift(pet, compact)
                      else ...[
                        Row(
                          children: [
                            Expanded(
                              child: _title(
                                'temple',
                                'Santuarios',
                                '${sim.shrines}',
                              ),
                            ),
                            if (ride != null) ride,
                          ],
                        ),
                        const SizedBox(height: 4),
                        if (sim.inDungeon)
                          Text(
                            'Regresa al exterior para domesticar o cambiar la guarnición.',
                            style: hudLetter(14),
                          )
                        else if (sim.shrines == 0) ...[
                          Center(child: Sigil('paw', size: compact ? 40 : 72)),
                          Text(
                            _canVisitShrine
                                ? 'Cada santuario permite un vínculo y se renueva en cuatro días.'
                                : 'Explora el terreno en busca de huellas. Los santuarios se renuevan en cuatro días.',
                            style: hudLetter(compact ? 13 : 15, hudMuted),
                            textAlign: TextAlign.center,
                          ),
                          if (_canVisitShrine) ...[
                            const SizedBox(height: 5),
                            HudAction(
                              'Ir al santuario',
                              Icons.near_me_outlined,
                              () {
                                if (sim.visit('shrine')) widget.close();
                              },
                              emphasis: true,
                            ),
                          ],
                        ] else
                          ..._encounter(compact),
                      ],
                    ],
                  ),
                ),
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
                          child: _title(
                            'paw',
                            compact ? 'Grupo' : 'Grupo activo',
                            '$count / 3',
                          ),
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
                    child: pet == null ? _empty() : _roster(pets, pet, compact),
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
            'Aún no te acompaña ninguna criatura.',
            style: hudLetter(15, hudCream, true),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            'Gana su confianza y ofrece un tributo en el santuario.',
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
                  Unit.names[kind]!,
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
            return true;
          }, 'Te faltan materiales para la ofrenda.'),
          emphasis: true,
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

  Widget _roster(List<Unit> pets, Unit pet, bool compact) {
    final status = pet.active ? pet.order : 'Guarnición';
    final orders = {
      'Seguir': 'paw',
      'Atacar': 'helmet',
      'Defender': 'shield',
      'Permanecer': 'tower',
      if (!sim.inDungeon) 'Guarnición': 'altar',
    };
    return SingleChildScrollView(
      key: ValueKey(bonding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (pets.length > 1)
            SizedBox(
              height: compact ? 47 : 68,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: pets.length,
                itemBuilder: (_, i) {
                  final member = pets[i];
                  final side = compact ? 43.0 : 62.0;
                  final order = member.active ? member.order : 'Guarnición';
                  return Padding(
                    padding: const EdgeInsets.only(right: 5, bottom: 4),
                    child: HudAction.illustrated(
                      '${member.title} · $order',
                      Stack(
                        children: [
                          SizedBox.square(
                            dimension: compact ? side : side - 8,
                            child: petPortrait(member.type, sim.affinity),
                          ),
                          if (!member.active)
                            const Positioned(
                              right: 0,
                              bottom: 0,
                              child: Sigil('shield', size: 19),
                            ),
                        ],
                      ),
                      () => setState(() {
                        selected = member;
                        note = '';
                      }),
                      height: side,
                      tooltip: compact,
                      selected: member == pet,
                      emphasis: member == pet,
                    ),
                  );
                },
              ),
            ),
          if (bonding)
            ..._training(pet)
          else ...[
            HudTablet(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
              Row(
                children: [
                  _portrait(pet.type, compact ? 66 : 136),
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
                        Text(status, style: hudLetter(13, hudGold, true)),
                        const SizedBox(height: 6),
                        HudMeter(pet.hp, pet.maxHp, hudCyan, height: 8),
                        const SizedBox(height: 3),
                        Text(
                          '${pet.hp.ceil()} / ${pet.maxHp.ceil()} de vida',
                          style: hudLetter(12, hudMuted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 7),
                  HudAction.illustrated(
                    'Curar · 1 hierba',
                    const Sigil('heart', size: 26),
                    pet.hp < pet.maxHp
                        ? () =>
                              _act(() => sim.tend(pet), 'Te falta una hierba.')
                        : null,
                    tooltip: compact,
                  ),
                ],
              ),
            ),
            SizedBox(height: compact ? 4 : 8),
            LayoutBuilder(
              builder: (_, box) {
                final columns = box.maxWidth >= orders.length * 111
                    ? orders.length
                    : 3;
                return Wrap(
                  children: [
                    for (final entry in orders.entries)
                      SizedBox(
                        width: box.maxWidth / columns,
                        child: HudAction.illustrated(
                          entry.key,
                          Sigil(entry.value, size: 23),
                          () => _act(
                            () => sim.assign(pet, entry.key),
                            'Envía primero otra criatura a la guarnición.',
                          ),
                          selected: entry.key == status,
                          emphasis: entry.key == status,
                          height: compact ? 38 : 43,
                        ),
                      ),
                  ],
                );
              },
            ),
            const SizedBox(height: 4),
            Text(
              'Cada baja es definitiva. La guarnición permanece defendiendo el altar.',
              style: hudLetter(13, hudMuted),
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
