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
  String note = '';
  void _act(bool Function() action, String failure) {
    final ok = action();
    setState(() => note = ok ? '' : failure);
  }

  @override
  Widget build(BuildContext context) {
    final pets = sim.pets;
    final count = pets.where((p) => p.active).length;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          flex: 4,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Santuarios   ·   ${sim.shrines}', style: hudTitle(20)),
                const SizedBox(height: 4),
                if (sim.inDungeon)
                  Text(
                    'Regresa al exterior para domesticar o cambiar la guarnición.',
                    style: hudLetter(14),
                  )
                else if (sim.shrines == 0)
                  Text(
                    'Busca las huellas en el mapa. Cada santuario permite formar un vínculo y se renueva en cuatro días.',
                    style: hudLetter(14),
                  )
                else
                  ..._encounter(),
                if (sim.canRide && !sim.inDungeon)
                  HudAction.illustrated(
                    sim.mounted ? 'Desmontar' : 'Montar',
                    SizedBox.square(
                      dimension: 34,
                      child: petPortrait('horse', sim.affinity),
                    ),
                    () => setState(sim.ride),
                  ),
                if (note.isNotEmpty)
                  Text(note, style: hudLetter(13, hudRose, true)),
                const SizedBox(height: 8),
                Text(
                  'Hierbas disponibles   ${sim.resources['herb'] ?? 0}',
                  style: hudLetter(13, hudCyan, true),
                ),
                const SizedBox(height: 5),
                Text(
                  'Cada baja es definitiva. La guarnición permanece defendiendo el altar.',
                  style: hudLetter(13, hudMuted),
                ),
              ],
            ),
          ),
        ),
        const VerticalDivider(width: 22, color: Color(0x90665A32)),
        Expanded(
          flex: 6,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Grupo activo   $count / 3', style: hudTitle(20)),
              const SizedBox(height: 6),
              Expanded(
                child: pets.isEmpty
                    ? Center(
                        child: Text(
                          'Aún no te acompaña ninguna criatura.',
                          style: hudLetter(15, hudMuted),
                          textAlign: TextAlign.center,
                        ),
                      )
                    : ListView.separated(
                        itemCount: pets.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (_, i) => _pet(pets[i]),
                      ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _encounter() {
    final kind = sim.wildKind;
    final (key, amount, label) = sim.offering;
    return [
      Row(
        children: [
          SizedBox.square(dimension: 52, child: petPortrait(kind, 0)),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              Unit.names[kind]!,
              style: hudLetter(17, hudCream, true),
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
        Text(
          'Confía en ti. Ofrécele $amount $label. Tienes ${sim.resources[key] ?? 0}.',
          style: hudLetter(14),
        ),
        HudAction(
          'Domesticar',
          Icons.pets,
          () => _act(sim.tame, 'Te faltan materiales para la ofrenda.'),
          emphasis: true,
        ),
      ] else ...[
        Text(
          'Gana su confianza curando sus heridas o venciéndole en combate.',
          style: hudLetter(14),
        ),
        HudAction(
          'Rescatar · 2 hierbas',
          Icons.healing,
          () => _act(sim.rescue, 'Necesitas 2 hierbas.'),
          emphasis: true,
        ),
        HudAction('Desafiar', Icons.shield_outlined, () {
          if (sim.challenge()) widget.close();
        }),
      ],
    ];
  }

  Widget _pet(Unit pet) {
    final status = pet.active ? pet.order : 'Guarnición';
    return HudTablet(
      padding: const EdgeInsets.all(7),
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              SizedBox.square(
                dimension: 48,
                child: petPortrait(pet.type, sim.affinity),
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      '${pet.title} · $status',
                      style: hudLetter(14, hudCream, true),
                    ),
                    const SizedBox(height: 5),
                    HudMeter(pet.hp, pet.maxHp, hudCyan, height: 7),
                    const SizedBox(height: 3),
                    Text(
                      '${pet.hp.ceil()} / ${pet.maxHp.ceil()}',
                      style: hudLetter(11, hudMuted),
                    ),
                  ],
                ),
              ),
              HudAction(
                'Curar · 1 hierba',
                Icons.healing,
                pet.hp < pet.maxHp
                    ? () => _act(() => sim.tend(pet), 'Te falta una hierba.')
                    : null,
                tooltip: true,
              ),
            ],
          ),
          Wrap(
            children: [
              for (final order in [
                'Seguir',
                'Atacar',
                'Defender',
                'Permanecer',
                if (!sim.inDungeon) 'Guarnición',
              ])
                HudAction(
                  order,
                  switch (order) {
                    'Seguir' => Icons.directions_walk,
                    'Atacar' => Icons.flash_on,
                    'Defender' => Icons.shield_outlined,
                    'Permanecer' => Icons.pin_drop_outlined,
                    _ => Icons.castle,
                  },
                  () => _act(
                    () => sim.assign(pet, order),
                    'Envía primero otra criatura a la guarnición.',
                  ),
                  selected: status == order,
                  emphasis: status == order,
                  height: 38,
                ),
            ],
          ),
        ],
      ),
    );
  }
}
