import '../game/simulation.dart';

/// One automatic invitation per in-game day. Reading the journal manually
/// still lets a player catch up on chapters that were postponed.
bool hasNewChapter(Simulation sim) =>
    sim.extra['journalDay'] != sim.day && Chronicle(sim).current != null;

enum Gift {
  firstStone('12 de piedra'),
  firstCamp('8 de madera y 2 de hierro'),
  firstGems('2 cristales mágicos'),
  firstMedicine('4 hierbas medicinales'),
  firstShadow('1 fragmento del Vacío'),
  stone('30 de piedra'),
  camp('24 de madera y 8 de hierro'),
  medicine('12 hierbas medicinales'),
  gold('45 de oro'),
  light('3 esencias divinas'),
  shadow('3 fragmentos del Vacío'),
  gems('6 cristales mágicos'),
  vitality('+12 de vida máxima'),
  energy('+12 de energía máxima'),
  flame('+120 de salud máxima del altar'),
  tempest('Definitiva cargada'),
  challenge('Invoca al Vacío en el altar'),
  prison('+50 % de salud máxima del altar'),
  vessel('+50 % de vida máxima'),
  accord('+25 % de vida, energía y salud máxima del altar');

  final String description;
  const Gift(this.description);
}

class Decision {
  final String title, aftermath;
  final Gift gift;
  final int affinity;
  final String? counsel;
  const Decision(
    this.title,
    this.aftermath,
    this.gift, [
    this.affinity = 0,
    this.counsel,
  ]);

  String effect(int current) {
    final reward = counsel == null
        ? gift.description
        : '${gift.description} · $counsel';
    if (affinity == 0) return reward;
    if (current.abs() == 100) return '$reward · Senda sellada';
    final delta = (current + affinity).clamp(-100, 100) - current;
    return '$reward · ${delta > 0 ? '+' : ''}$delta de afinidad';
  }
}

class Chapter {
  final String id, title, voice, body;
  final int day;
  final List<Decision> options;
  // Only the second encounter with Athena has two possible arrivals.
  final bool? athenaAllied;
  const Chapter(
    this.id,
    this.day,
    this.title,
    this.voice,
    this.body,
    this.options, {
    this.athenaAllied,
  });
}

/// The narrative uses stable ids instead of indices. The exact reading, effect
/// and choice are recorded at the moment of commitment, even for branching
/// scenes. Restoring a campaign cannot reapply a reward.
class Chronicle {
  Chronicle(this.sim);
  final Simulation sim;

  // The campaign ticker polls for invitations. Do not recreate the narrative
  // each frame between two milestones. Expando releases ended campaigns.
  static final _nextDay = Expando<int>();

  List<Data> get entries =>
      (sim.extra['chronicle'] as List? ?? const []).cast<Data>();
  bool selected(String id, int option) =>
      entries.any((e) => e['id'] == id && e['option'] == option);
  String? get ending => sim.extra['ending'] as String?;

  Chapter? get current {
    if (sim.day < (_nextDay[sim] ?? 0) ||
        sim.over ||
        sim.night ||
        sim.inDungeon ||
        sim.respawn > 0 ||
        sim.choices.isNotEmpty ||
        sim.bossAlive ||
        ending != null)
      return null;
    final complete = {for (final e in entries) e['id']};
    for (final chapter in _pages()) {
      if (chapter.day > sim.day) {
        _nextDay[sim] = chapter.day;
        break;
      }
      if (!complete.contains(chapter.id)) return chapter;
    }
    return null;
  }

  void postpone() {
    if (current != null) sim.extra['journalDay'] = sim.day;
  }

  bool choose(String id, int option) {
    final chapter = current;
    if (chapter == null ||
        chapter.id != id ||
        option < 0 ||
        option >= chapter.options.length)
      return false;
    final pick = chapter.options[option];
    final effect = pick.effect(sim.affinity);
    sim.changeAffinity(pick.affinity);
    _apply(pick.gift);
    sim.extra['journalDay'] = sim.day;
    sim.extra['chronicle'] = [
      ...entries,
      <String, dynamic>{
        'id': chapter.id,
        'day': sim.day,
        'voice': chapter.voice,
        if (chapter.athenaAllied != null) 'athenaAllied': chapter.athenaAllied,
        'title': chapter.title,
        'body': chapter.body,
        'option': option,
        'decision': pick.title,
        'result': pick.aftermath,
        'effect': effect,
        'affinity': sim.affinity,
      },
    ];
    if (chapter.id == 'dawn') {
      sim.extra['ending'] = pick.title;
    }
    sim.message = effect;
    return true;
  }

  void _apply(Gift gift) {
    void life(double bonus) {
      sim.maxHp += bonus;
      sim.hp += bonus;
    }

    void flame(double bonus) {
      sim.altarMax += bonus;
      sim.altarHp += bonus;
    }

    void energy(double bonus) {
      sim.maxEnergy += bonus;
      sim.energy += bonus;
    }

    switch (gift) {
      case Gift.firstStone:
        sim.gain('stone', 12);
      case Gift.firstCamp:
        sim.gain('wood', 8);
        sim.gain('iron', 2);
      case Gift.firstGems:
        sim.gain('crystal', 2);
      case Gift.firstMedicine:
        sim.gain('herb', 4);
      case Gift.firstShadow:
        sim.gain('void', 1);
      case Gift.stone:
        sim.gain('stone', 30);
      case Gift.camp:
        sim.gain('wood', 24);
        sim.gain('iron', 8);
      case Gift.gold:
        sim.gain('gold', 45);
      case Gift.medicine:
        sim.gain('herb', 12);
      case Gift.light:
        sim.gain('divine', 3);
      case Gift.shadow:
        sim.gain('void', 3);
      case Gift.gems:
        sim.gain('crystal', 6);
      case Gift.vitality:
        life(12);
      case Gift.energy:
        energy(12);
      case Gift.flame:
        flame(120);
      case Gift.tempest:
        sim.ultimate = 100;
      case Gift.challenge:
        sim.summonVoid();
      case Gift.prison:
        flame(sim.altarMax * .5);
      case Gift.vessel:
        life(sim.maxHp * .5);
      case Gift.accord:
        flame(sim.altarMax * .25);
        life(sim.maxHp * .25);
        energy(sim.maxEnergy * .25);
    }
  }

  Iterable<Chapter> _pages() sync* {
    final name = (sim.extra['name'] as String? ?? '').trim();
    final who = name.isEmpty ? 'Guardián' : name;
    yield Chapter(
      'spark',
      1,
      'La última chispa',
      'Zeus',
      'Tu nombre, $who, está tallado en un templo vacío. Bajo el techo roto yace Zeus. «Algo más antiguo que el cielo atravesó el Olimpo. Toma esta chispa. Mientras arda, podrás volver de la muerte». Su último aliento enciende el altar.',
      const [
        Decision(
          'Jurar protección a los mortales',
          'Detrás del altar encuentras las herramientas de quienes levantaron el templo.',
          Gift.firstCamp,
          10,
        ),
        Decision(
          'Preguntar qué teme un dios',
          'Una voz responde desde la herida de Zeus. «Encontrar a quien nos hizo».',
          Gift.firstGems,
          -10,
        ),
        Decision(
          'Estudiar las defensas del templo',
          'Sigues los surcos de las murallas derruidas y recuperas sus bloques.',
          Gift.firstStone,
        ),
      ],
    );
    yield const Chapter(
      'oracle',
      2,
      'El canto del pozo',
      'Melia · Oráculo ciego',
      'Una anciana escucha la lluvia en un pozo seco. «Los Devastadores abren las grietas. El Vacío llama por ellas. Y tu llama les enseña el camino». Sobre el brocal deja dos cuencos.',
      [
        Decision(
          'Llevar agua a los heridos',
          'Melia te guía hasta un manantial donde aún crecen plantas medicinales.',
          Gift.firstMedicine,
          10,
        ),
        Decision(
          'Beber de las sombras',
          'Por un instante ves con sus ojos. Bajo cada aldea hay una boca esperando el anochecer.',
          Gift.firstShadow,
          -10,
          'Melia anticipa 0,15 s los ataques de los dioses y el Vacío',
        ),
      ],
    );
    final welcome = sim.affinity < 0
        ? 'El sacerdote esconde a los niños al ver las marcas de tu piel.'
        : 'El sacerdote permite que los niños se acerquen a la llama.';
    yield Chapter(
      'priest',
      4,
      'La fila de nombres',
      'Tirón · Sacerdote sin templo',
      '$welcome Tirón abre un registro del Olimpo. Junto a cada difunto aparece el poder que los dioses extrajeron de su alma. «Anoche encontré el nombre de mi hija».',
      const [
        Decision(
          'Leer los nombres en voz alta',
          'Al escuchar su nombre, algunas almas abandonan el mármol. Tirón se queda a cuidar la llama.',
          Gift.light,
          12,
        ),
        Decision(
          'Guardar el registro',
          'Tirón deja el sacerdocio. Aprendes a recoger el último latido de un alma.',
          Gift.energy,
          -12,
        ),
      ],
    );
    yield const Chapter(
      'keeper',
      6,
      'La guardia anterior',
      'Calístrato · Espíritu del altar',
      'El espectro de un guerrero te muestra el corazón del altar. Dentro duerme el último fragmento puro de un dios incompleto. Los demás están dispersos entre todos los seres vivos. «Si la llama se apaga, la última chispa creará otra realidad. Aquí ya no quedará nadie».',
      [
        Decision(
          'Reforzar la cámara del alma',
          'Las manos de Calístrato atraviesan las tuyas. Por un instante recuerdas otra vida.',
          Gift.flame,
          10,
        ),
        Decision(
          'Escuchar el fragmento',
          'El fragmento late al mismo ritmo que tu corazón. Algo en la oscuridad lo reconoce como suyo.',
          Gift.vitality,
          -10,
        ),
      ],
    );
    yield const Chapter(
      'guest',
      9,
      'El mercader de sal',
      'Ión · Viajero',
      'Ión conoce una senda oculta hasta las aldeas. Trae sal, tablas y una cometa para cada niño. Solo pide una copia de los sellos de la entrada para poder volver antes del alba.',
      [
        Decision(
          'Entregarle los sellos',
          'Los carros cruzan la puerta. El hambre da una tregua a los refugiados.',
          Gift.camp,
          8,
        ),
        Decision(
          'Comerciar fuera de las murallas',
          'Ión te paga con monedas de un reino que los mapas no mencionan.',
          Gift.gold,
        ),
      ],
    );
    yield const Chapter(
      'athena',
      13,
      'El casco vacío',
      'Atenea',
      'Tras una puerta de bronce encuentras a Atenea escondida entre estatuas. «El día en que descubrimos a nuestros creadores, los Custodios nos ofrecieron guardar su obra. A los Devastadores les bastaría un golpe para abrirla».',
      [
        Decision(
          'Aceptar su bendición',
          'Atenea te cede la égida. A cambio, le prometes mantener cerrada la prisión.',
          Gift.vitality,
          12,
          '0,25 s más para responder a Medusa y al eco de Zeus',
        ),
        Decision(
          'Rechazar el juramento',
          'Atenea retira su mano. «Cuando abras la puerta, nos encontraremos otra vez».',
          Gift.gems,
          -12,
        ),
      ],
    );
    final warned = selected('spark', 1);
    yield Chapter(
      'zeus',
      18,
      'El trueno en la ceniza',
      'La chispa de Zeus',
      '${warned ? 'Reconoces la voz que habló en la herida.' : 'Oyes a Zeus en el chasquido de la leña.'} «Conocía al Vacío mucho antes de levantar el Olimpo. Lo oculté durante milenios. Si los mortales sabían que vivían en su prisión, ¿cuántos habrían obedecido?»',
      const [
        Decision(
          'Exigir que confiese ante la aldea',
          'Al amanecer, el trueno habla con voz humana. Nadie se arrodilla.',
          Gift.light,
          8,
        ),
        Decision(
          'Tomar su memoria',
          'Recuerdas cómo Zeus selló bajo el mar el primer mapa de la prisión.',
          Gift.energy,
          -10,
        ),
      ],
    );
    yield const Chapter(
      'origin',
      23,
      'Alguien escribió tu nombre',
      'La cámara de mármol',
      'La inscripción del templo continúa bajo el suelo. Las letras narran cómo los Custodios te formaron en secreto y te escondieron entre los mortales. El último verso pide que entregues tu cuerpo cuando la prisión comience a abrirse.',
      [
        Decision(
          'Conservar la inscripción',
          'Haces un calco. Algún día querrás interrogar a los Custodios.',
          Gift.stone,
          8,
        ),
        Decision(
          'Borrar el último verso',
          'El mármol sangra por donde pasas el cincel. Desde hoy nadie podrá pronunciar la orden.',
          Gift.shadow,
          -12,
        ),
      ],
    );
    final betrayed = selected('guest', 0);
    yield Chapter(
      'traitor',
      28,
      'Sal en las cerraduras',
      'Ión · Devastador',
      '${betrayed ? 'Ión ha grabado los sellos en la cara oculta de las cometas. Cada una abre una grieta.' : 'Ión dibuja una grieta con la sal que vendió al campamento. Las puertas resisten.'} «Cada día que salvas este mundo, condenas a los que mueren sosteniéndolo».',
      [
        const Decision(
          'Salvar a los que aún están dentro',
          'Calístrato retiene la grieta hasta que cruza la última familia.',
          Gift.medicine,
          12,
        ),
        Decision(
          'Seguir a Ión al otro lado',
          betrayed
              ? 'Le arrebatas los sellos. Tras la grieta descubres un cementerio de universos.'
              : 'Las monedas de Ión encajan en la puerta de un universo que ya desapareció.',
          Gift.gems,
          -10,
        ),
      ],
    );
    final animal = sim.pets.firstOrNull?.title;
    yield Chapter(
      'beast',
      35,
      'La senda de las huellas',
      'Melia',
      '${animal == null ? 'Un aullido llega desde un santuario.' : 'Tu compañero, $animal, deja una presa a los pies de Melia.'} «Las criaturas también llevan fragmentos dentro. Puedes acercarte con alimento, curar sus heridas o probar tu fuerza. Algunas te seguirán incluso al otro lado de la muerte del sol».',
      const [
        Decision(
          'Preparar refugio para las criaturas',
          'La aldea reúne hierbas para atender a los animales heridos.',
          Gift.medicine,
          8,
        ),
        Decision(
          'Aprender el lenguaje de sus sueños',
          'Por una noche corres en un cuerpo que tiene garras.',
          Gift.energy,
          -8,
        ),
      ],
    );
    yield const Chapter(
      'otherworlds',
      42,
      'Las cenizas del cielo',
      'Un Custodio',
      'Una mano más grande que la montaña baja hasta el altar. En sus uñas hay ciudades en miniatura. «Destruimos todos esos mundos para sostener el tuyo. ¿Cuántos más debemos gastar por una sola llama?»',
      [
        Decision(
          'Pedir el fin de los sacrificios',
          'La mano se abre. Los últimos habitantes de aquellas ciudades caen como lluvia de oro.',
          Gift.gold,
          12,
          'Los Custodios acortan las grietas del Vacío en 1 s',
        ),
        Decision(
          'Aceptar la carga de otro universo',
          'El peso de un sol extinguido te dobla las rodillas. Su fuego fortalece el altar.',
          Gift.flame,
          -12,
        ),
      ],
    );
    yield const Chapter(
      'eclipse',
      50,
      'El día que no volverá',
      'Perséfone',
      'Perséfone clava una espada en la mesa. «Hades ya no reconoce mi voz. Cree que el altar alimenta al Vacío y viene a romperlo. Durante el eclipse la noche parecerá eterna».',
      [
        Decision(
          'Cargar la chispa para la batalla',
          'La energía de Zeus enciende tu arma. El horizonte se cierra.',
          Gift.tempest,
        ),
        Decision(
          'Pedir refugio para las almas',
          'Perséfone arranca una hoja dorada del último olivo.',
          Gift.light,
          10,
        ),
      ],
    );
    final allied = selected('athena', 0) && sim.affinity >= 0;
    yield Chapter(
      'turn',
      55,
      'La deuda de Atenea',
      'Atenea',
      allied
          ? 'La diosa llega sin casco. «Has cumplido tu palabra. Te ayudaré a sellar las grietas, pero guarda fuerzas para cuando vengan mis hermanos».'
          : 'La lanza de Atenea atraviesa un muro. «Vi tu mano junto a la cerradura. Destruiré el altar antes de verte abrirla».',
      [
        Decision(
          allied ? 'Recibir a sus guardianes' : 'Negociar una tregua',
          allied
              ? 'Los guardianes reparan la cámara y desaparecen con el alba.'
              : 'Entregas a Atenea el registro de los muertos. Baja la lanza y retira su ejército.',
          allied ? Gift.flame : Gift.light,
          10,
        ),
        const Decision(
          'Quedarte con la lanza',
          'La diosa se retira. Juras no volver a obedecer al Olimpo.',
          Gift.shadow,
          -12,
        ),
      ],
      athenaAllied: allied,
    );
    yield Chapter(
      'return',
      65,
      'El peso de un rayo',
      'Zeus',
      'Tu chispa ha acumulado la fuerza de ${sim.kills} enemigos caídos. Del fuego emerge una mano de carne y hueso. «Préstame un cuerpo y caminaré contigo una vez más».',
      const [
        Decision(
          'Permitir que vuelva Zeus',
          'Zeus vuelve a pisar la tierra. Entrega su primer rayo a unos campesinos para encender el horno.',
          Gift.flame,
          12,
          '0,55 s más para contraatacar al eco de Zeus',
        ),
        Decision(
          'Guardar el rayo en tu pecho',
          'La silueta se desvanece. El trueno, ahora, obedece a tus dedos.',
          Gift.energy,
          -12,
        ),
      ],
    );
    final sea = sim.victoriesAgainst('poseidon') > 0
        ? 'Las aguas de Poseidón se retiran. En cada charco el reflejo de Ión sigue mirándote.'
        : 'Ión se quita la máscara humana. Miles de ojos cubren el cielo.';
    yield Chapter(
      'devastator',
      78,
      'El rostro de la prisión',
      'Ión',
      '$sea «Los Custodios encerraron al Vacío con un dios a medio hacer. Cada criatura que nace lleva una astilla de esa cerradura. El Vacío busca la que aún cree suya».',
      const [
        Decision(
          'Resistir su mirada',
          'Las puertas se cierran. Por fin puedes distinguir el llanto del dios de la voz del Vacío.',
          Gift.vitality,
          8,
        ),
        Decision(
          'Mirar detrás de sus ojos',
          'Ves el instante anterior a la creación. Allí ya ardía la llama.',
          Gift.shadow,
          -10,
          '0,4 s más para contraatacar a Hades y al Vacío',
        ),
      ],
    );
    yield const Chapter(
      'abyss',
      90,
      'Un nombre para la nada',
      'Melia',
      'La oráculo te entrega una tablilla húmeda. «Si lees el nombre, una manifestación del Vacío podrá entrar. Aparecerá junto al altar en pleno día. Prepárate antes de llamarla».',
      [
        Decision(
          'Pronunciar el nombre',
          'La tablilla se parte. El suelo tiembla. Vuelve a la fortaleza.',
          Gift.challenge,
        ),
        Decision(
          'Enterrar la tablilla',
          'La grieta se cierra sobre el nombre. El corazón del altar sigue latiendo.',
          Gift.stone,
          6,
        ),
      ],
    );
    final vanquished = (sim.extra['abyssKills'] as int? ?? 0) > 0;
    yield Chapter(
      'threshold',
      100,
      'La última vigilia',
      'Calístrato',
      '${vanquished ? 'La máscara del Vacío se ha roto, pero sigue mirando desde el cielo.' : 'La puerta continúa cerrada.'} «Cronos viene a cobrar el último siglo de noches. Si sobrevives, el alba te encontrará ante la cerradura».',
      const [
        Decision(
          'Preparar la defensa',
          'Una fila de antiguos guardianes canta tu nombre.',
          Gift.flame,
        ),
        Decision(
          'Despertar la tormenta',
          'Un rayo cae sobre tus manos abiertas.',
          Gift.tempest,
        ),
      ],
    );
    final light = sim.affinity >= 40;
    final dark = sim.affinity <= -40;
    final zeus = selected('return', 0);
    final priest = selected('priest', 0);
    final key = vanquished || selected('origin', 1);
    final guide = zeus
        ? 'Zeus sostiene la llama sobre sus palmas. «En la noche 150 oirás mi voz. Será un eco de lo que fui. Ponte bajo el rayo y bloquéalo».'
        : 'El último trueno se apaga en tu pecho. En el cielo queda el eco de Zeus. Llegará la noche 150.';
    final outcome = light
        ? 'Los refugiados rodean el altar y esperan tu bendición.'
        : dark
        ? 'Tu sombra se inclina sobre la cerradura y susurra tu nombre.'
        : 'En el espejo del altar aún reconoces tu rostro humano.';
    yield Chapter(
      'dawn',
      101,
      'La centésima aurora',
      'El dios incompleto',
      '$guide $outcome «Elige qué sostendrá esta realidad». Tu decisión será permanente en esta campaña. Las noches continuarán.',
      [
        if (!dark)
          Decision(
            zeus ? 'El pacto del trueno' : 'La llama de los mortales',
            priest
                ? 'Cada alma nombrada por Tirón se vuelve una piedra del nuevo sello. Las ciudades regresan. Sigues de guardia.'
                : 'Conservas la prisión. El altar ya no exige almas, pero nadie recuerda el nombre de los ausentes.',
            Gift.prison,
          ),
        if (!light)
          Decision(
            key ? 'La corona del Vacío' : 'El corazón prestado',
            key
                ? 'Llevas la cerradura dentro del pecho. El Vacío conoce tu nombre y te buscará cada noche.'
                : 'El fragmento entra en tu sangre. La prisión respira contigo y vuelve a temblar cada noche.',
            Gift.vessel,
          ),
        Decision(
          vanquished ? 'La puerta sin dueño' : 'El juramento compartido',
          vanquished
              ? 'Los mortales reparten la llave entre todos los pueblos. Los Custodios se marchan. Cada noche tendrás que sostener la frontera.'
              : 'Los vivos aceptan cargar juntos con la prisión. La primera generación libre nace al amanecer. La siguiente noche ya se acerca.',
          Gift.accord,
        ),
      ],
    );
  }
}
