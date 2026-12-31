part of 'simulation.dart';

/// These keys are shared by construction, the shelter, and the renderer.
const villagePlans = {
  'house': (title: 'Casa', day: 1, benefit: '2 camas y una más por mejora'),
  'farm': (title: 'Granja', day: 2, benefit: 'Cultiva raciones de día'),
  'clinic': (title: 'Enfermería', day: 3, benefit: 'Cura al grupo al amanecer'),
  'forge': (title: 'Herrería', day: 4, benefit: 'Reduce el desgaste al alba'),
  'tavern': (title: 'Taberna', day: 4, benefit: 'Estira las raciones al alba'),
  'barracks': (title: 'Cuartel', day: 6, benefit: 'Aloja un guardia nocturno'),
};

final workplaces = Map<String, String>.unmodifiable({
  'sawmill': 'Aserradero',
  'quarry': 'Cantera',
  'mine': 'Mina',
  'garden': 'Huerto',
  'prism': 'Prisma',
  for (final e in villagePlans.entries)
    if (e.key != 'house') e.key: e.value.title,
});

/// Enum names are stable save keys. Identity is independent of coordinates,
/// discovery order and where a building is moved.
enum Settler {
  irene('Irene', 'Agricultora', 'Los olivos también sobrevivieron al fuego.', [
    'farm',
    'garden',
  ]),
  damon(
    'Damón',
    'Carpintero',
    'Rescaté el hacha de mi padre de entre las cenizas.',
    ['sawmill', 'forge'],
  ),
  melia(
    'Melia',
    'Sanadora',
    'Hasta la noche más larga acaba con una venda limpia.',
    ['clinic', 'garden'],
  ),
  doros('Doros', 'Cantero', 'Estos muros volverán a tener puertas.', [
    'quarry',
    'mine',
  ]),
  thais('Tais', 'Arquera', 'Mi hermana y yo hacíamos guardia en el puerto.', [
    'barracks',
    'sawmill',
  ]),
  linus('Lino', 'Posadero', 'Aún recuerdo la receta del pan de higos.', [
    'tavern',
    'farm',
  ]),
  nera('Nera', 'Herrera', 'El yunque canta incluso cuando callan los dioses.', [
    'forge',
    'mine',
  ]),
  myron(
    'Mirón',
    'Vidriero',
    'Un cristal bien tallado guarda la luz del alba.',
    ['prism', 'quarry'],
  ),
  danae('Dánae', 'Boticaria', 'Todavía brota tomillo entre las grietas.', [
    'garden',
    'clinic',
  ]),
  alexis('Alexis', 'Hoplita', 'Dame un puesto y nadie pasará por esa puerta.', [
    'barracks',
    'forge',
  ]),
  clio('Clío', 'Orfebre', 'El brillo azul del prisma me recuerda al mar.', [
    'prism',
    'mine',
  ]),
  theon('Teón', 'Cocinero', 'Una mesa llena es una pequeña victoria.', [
    'tavern',
    'farm',
  ]),
  // Keep subsequent arrivals behind the original twelve. Existing campaigns
  // depend on both their save keys and their encounter order for a given seed.
  altea(
    'Altea',
    'Apicultora',
    'Traje la última colmena de los huertos del sur.',
    ['garden', 'farm'],
  ),
  ion(
    'Ión',
    'Constructor naval',
    'Con la madera de mi barco salvamos el puente del puerto.',
    ['sawmill', 'forge'],
  ),
  xenia(
    'Xenia',
    'Vigía',
    'Aprendí a ver los portales en el reflejo de mi escudo.',
    ['barracks', 'prism'],
  ),
  nico('Nico', 'Minero', 'Sé dónde sigue la veta bajo el templo hundido.', [
    'mine',
    'quarry',
  ]),
  corina(
    'Corina',
    'Partera',
    'La primera niña del éxodo nació al pie del altar.',
    ['clinic', 'tavern'],
  ),
  aster(
    'Áster',
    'Agrimensor',
    'El sol me ayudó a medir los sillares de la vieja muralla.',
    ['quarry', 'prism'],
  ),
  fedra(
    'Fedra',
    'Molendera',
    'El molino ardió. Pude salvar un saco de semillas.',
    ['farm', 'tavern'],
  ),
  leandro(
    'Leandro',
    'Lancero',
    'Sigo llevando la lanza que me dejó mi capitán.',
    ['barracks', 'sawmill'],
  ),
  mirto(
    'Mirto',
    'Perfumista',
    'El olor de la salvia me guio a casa entre la ceniza.',
    ['garden', 'clinic'],
  ),
  isandro(
    'Isandro',
    'Fundidor',
    'Fundí las cadenas de la prisión para forjar herramientas.',
    ['forge', 'mine'],
  ),
  doria(
    'Doria',
    'Escultora',
    'Guardé los nombres de los caídos en la piedra.',
    ['quarry', 'prism'],
  ),
  simon('Simón', 'Escudero', 'Reparé escudos durante el asedio del istmo.', [
    'barracks',
    'sawmill',
  ]);

  const Settler(this.title, this.profession, this.story, this.specialties);
  final String title, profession, story;
  final List<String> specialties;
}

extension Settlement on Simulation {
  // Only the campaign owns this roster. Reopening the UI never adds residents,
  // spends materials or changes the encounter sequence.
  Data? _entry(Settler who) => extra['folk']?[who.name] as Data?;
  int? assignedBed(Settler who) => _entry(who)?['bed'] as int?;
  bool rescued(Settler who) => assignedBed(who) != null;
  List<Settler> get residents => [
    for (final who in Settler.values)
      if (rescued(who)) who,
  ];
  List<Settler> get refugees => [
    for (final who in Settler.values)
      if (_entry(who) != null &&
          _entry(who)!['fallen'] != true &&
          !rescued(who))
        who,
  ];

  int get beds => structures.fold(
    0,
    (count, s) => s.type == 'house' && s.hp > 0 ? count + 1 + s.level : count,
  );
  int get rations => extra['rations'] ?? 0;
  int get pantrySpace => 4 + 2 * beds + cityPantryBonus;
  bool sheltered(Settler who) {
    final bed = assignedBed(who);
    return bed != null && bed <= beds;
  }

  int fedThrough(Settler who) => _entry(who)?['fed'] ?? 0;
  bool nourished(Settler who) => fedThrough(who) >= day;

  Structure? workplace(Settler who) =>
      structures.where((s) => s.hp > 0 && s.worker == who.name).firstOrNull;

  // The actual post is the roster. Missing a meal suspends a watch but
  // never frees the post or creates a second copy of the same resident.
  bool mobilized(Settler who) => workplace(who)?.type == 'barracks';

  Settler? workerAt(Structure post) =>
      post.worker == null ? null : Settler.values.byName(post.worker!);

  String? missingShiftNeed(Settler who) {
    if (!sheltered(who)) return 'Sin cama';
    if (!nourished(who)) return 'Sin comida';
    if (guardWounded(who)) return 'Herida';
    return null;
  }

  /// A new village brings one encounter. Extra arrivals every third dawn
  /// ensure that staying close to home remains a viable play style.
  Settler? _arrival() {
    final pending = refugees;
    if (pending.length >= 3) return null;
    final unseen = Settler.values.where((s) => _entry(s) == null).toList();
    if (unseen.isEmpty) return null;
    final first = unseen
        .takeWhile((s) => s.index <= Settler.theon.index)
        .toList();
    final free = first.isEmpty ? unseen : first;
    final count = Settler.values.length - unseen.length;
    final who = free[hashCell(count, 71, seed) % free.length];
    (extra['folk'] ??= <String, dynamic>{})[who.name] = <String, dynamic>{};
    return who;
  }

  Settler? _discoverRefugee(Cell tile) {
    final camps = (extra['camps'] ??= <String>[]) as List;
    final key = '${tile.$1},${tile.$2}';
    if (camps.contains(key)) return null;
    final visitor = _arrival();
    if (visitor != null) camps.add(key);
    return visitor;
  }

  bool get canManageVillage => !_locked && !night && !inDungeon && !showingBoss;
  bool welcome(Settler who) {
    final population = residents.length;
    if (!canManageVillage || !refugees.contains(who) || population >= beds)
      return false;
    if (!_pay({'herb': 2, 'gold': 4})) return false;
    _entry(who)!.addAll({'bed': population + 1, 'fed': day + 1});
    recordMilestone('${who.title} se unió al refugio.');
    message = '${who.title} se ha unido al refugio.';
    return true;
  }

  bool serveMeal(Settler who) {
    if (!canManageVillage || !sheltered(who) || nourished(who)) return false;
    if (rations > 0) {
      extra['rations'] = rations - 1;
    } else if (!_pay({'herb': 1})) {
      return false;
    }
    _entry(who)!['fed'] = day + 1;
    return true;
  }

  bool setWork(Settler who, Structure? post) {
    if (!canManageVillage || !rescued(who)) return false;
    if (post != null &&
        (!workplaces.containsKey(post.type) ||
            !_modifiable(post) ||
            post.wear >= 1 ||
            post.worker != null ||
            missingShiftNeed(who) != null))
      return false;
    final previous = workplace(who);
    _duties[who]?.standDown();
    previous?.worker = null;
    post?.worker = who.name;
    if (post?.type == 'barracks' && previous?.type != 'barracks') {
      recordMilestone('${who.title} se alistó en la guardia.');
    } else if (previous?.type == 'barracks' && post?.type != 'barracks') {
      recordMilestone(
        post == null
            ? '${who.title} dejó la guardia.'
            : '${who.title} dejó la guardia para trabajar en ${workplaces[post.type]}.',
      );
    } else if (post != null) {
      recordMilestone(
        '${who.title} ocupó un puesto en ${workplaces[post.type]}.',
      );
    }
    // A legacy assignment still counts when its holder changes jobs.
    for (final worked in [previous, post]) {
      if (worked == null) continue;
      extra[worked.type == 'barracks' ? 'lesson:barracks' : 'lesson:job'] =
          true;
    }
    return true;
  }

  /// 0 = unattended, 1 = helper, 2 = specialist. A lost house suspends the
  /// shift and rebuilding it restores the assignment without extra payment.
  int shift(Structure post, {int? capacity}) {
    if (post.worker == null || post.hp <= 0 || post.wear >= 1) return 0;
    final who = Settler.values.byName(post.worker!);
    if (guardWounded(who) && !guardRisk(who)) return 0;
    if (!nourished(who) || (_entry(who)!['bed'] as int) > (capacity ?? beds))
      return 0;
    return who.specialties.contains(post.type) ? 2 : 1;
  }

  // Use the same numbers for previews of vacant jobs and actual shifts.
  int _outputBonus(Structure s, int skill) {
    if (skill == 0) return 0;
    return switch (s.type) {
      'tavern' => skill,
      'clinic' => 10 * skill + 5 * s.level,
      'forge' => 5 * skill + 2 * s.level,
      'barracks' => 4 + 4 * skill + 2 * s.level,
      _ => skill == 2 ? 25 : 10,
    };
  }

  String postBenefit(Structure s, Settler who) {
    final value = _outputBonus(s, who.specialties.contains(s.type) ? 2 : 1);
    return switch (s.type) {
      'tavern' => 'Raciones de ${2 + value} días para ${1 + s.level} personas',
      'clinic' => 'Cura $value de vida al alba',
      'forge' => 'Reduce $value % de desgaste al alba',
      'barracks' => switch (guardRole(who)) {
        GuardRole.archer => 'Flecha de $value de daño cada 2 s',
        GuardRole.infantry => 'Lanza de $value de daño cada segundo',
        GuardRole.guardian => 'Escudo y espada · $value de daño cada 1,5 s',
      },
      _ => '+$value % de velocidad de producción',
    };
  }

  void _villageDawn() {
    final population = residents;
    final capacity = beds;
    if (capacity == 0 && population.isEmpty) {
      _guardDawn(false);
      return;
    }
    final town = population.where(sheltered).toList();
    // First settle meals. Nobody's herbs are consumed without permission.
    final hungry = town.where((s) => !nourished(s)).toList()
      ..sort((a, b) => fedThrough(a).compareTo(fedThrough(b)));
    final fed = hungry.take(rations).toList();
    for (final who in fed) {
      _entry(who)!['fed'] = day + 1;
    }
    if (fed.isNotEmpty) extra['rations'] = rations - fed.length;
    final extraDays = <int>[];
    var healing = 0, maintenance = 0;
    for (final s in structures) {
      final bonus = _outputBonus(s, shift(s, capacity: capacity));
      if (bonus == 0) continue;
      switch (s.type) {
        case 'tavern':
          extraDays.addAll(List.filled(1 + s.level, bonus));
        case 'clinic':
          healing = math.max(healing, bonus);
        case 'forge':
          maintenance = math.max(maintenance, bonus);
      }
    }
    extraDays.sort((a, b) => b.compareTo(a));
    for (var i = 0; i < math.min(extraDays.length, fed.length); i++) {
      _entry(fed[i])!['fed'] = day + 1 + extraDays[i];
    }
    _guardDawn(healing > 0);
    if (healing > 0) {
      if (hp > 0 && respawn <= 0) hp = math.min(maxHp, hp + healing);
      for (final pet in pets) {
        pet.hp = math.min(pet.maxHp, pet.hp + healing);
      }
    }
    if (maintenance > 0) {
      for (final s in structures) {
        if (s.factory && s.hp > 0 && s.wear < 1) {
          s.wear = math.max(0, s.wear - maintenance / 100);
        }
      }
    }
    final next = capacity > 0 && day % 3 == 0 ? _arrival() : null;
    if (population.length > capacity) {
      notifyAction(
        'Faltan camas. Reconstruye las casas.',
        NoticeAction.settlement,
      );
    } else if (next != null) {
      notifyAction('${next.title} pide refugio.', NoticeAction.settlement);
    } else if (hungry.length > fed.length) {
      notifyAction('Faltan raciones en el refugio.', NoticeAction.settlement);
    }
  }
}
