part of 'simulation.dart';

/// A small, self-contained entry in Legado. Never archive the full world,
/// equipment or RNG state here. Text is frozen at defeat, including pet names.
class RunChronicle {
  final int seed,
      worldRevision,
      day,
      nights,
      level,
      kills,
      bosses,
      built,
      deaths,
      finds,
      decisions,
      affinity,
      seals;
  final double elapsed;
  final bool hasAchievement;
  final String difficulty, achievement, tip, summary;
  final String? lastAttack, lastAttackType, lastDecision;
  final String? cityRank;
  final int workshops, bastions;
  final List<String> milestones, fallenCompanions, fallenGuards;
  final Data appearance;
  String? get heroName => appearance['name'] as String?;

  String get duration {
    final seconds = elapsed.floor();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${seconds ~/ 3600}:${two(seconds ~/ 60 % 60)}:${two(seconds % 60)}';
  }

  // A legacy or edited record must not grant equipment or progression via
  // 'appearance' when it is used to start another world.
  static Data _portrait(Map data) => Map<String, dynamic>.unmodifiable({
    if (data['name'] is String) 'name': data['name'],
    for (final key in const ['gender', 'skin', 'hair', 'face'])
      if (data[key] is int) key: data[key],
  });

  RunChronicle.fromJson(Data j)
    : seed = j['seed'],
      worldRevision = j['worldRevision'] ?? 1,
      difficulty = j['difficulty'],
      day = j['day'],
      nights = j['nights'],
      elapsed = (j['elapsed'] as num).toDouble(),
      level = j['level'],
      kills = j['kills'],
      bosses = j['bosses'],
      built = j['built'],
      deaths = j['deaths'],
      finds = j['finds'],
      decisions = j['decisions'],
      seals = j['seals'],
      affinity = j['affinity'],
      achievement = j['achievement'],
      hasAchievement = j['hasAchievement'] ?? true,
      tip = j['tip'],
      summary = j['summary'],
      lastAttack = j['lastAttack'],
      lastAttackType = j['lastAttackType'],
      lastDecision = j['lastDecision'],
      cityRank = j['cityRank'],
      workshops = j['workshops'] ?? 0,
      bastions = j['bastions'] ?? 0,
      milestones = List<String>.unmodifiable(
        j['milestones'] as List? ?? const [],
      ),
      fallenGuards = List<String>.unmodifiable(
        j['fallenGuards'] as List? ?? const [],
      ),
      fallenCompanions = List<String>.unmodifiable(
        j['fallenCompanions'] as List? ?? const [],
      ),
      appearance = _portrait(j['appearance'] as Map? ?? const {}) {
    if (worldRevision < 1 || worldRevision > World.latest) {
      throw const FormatException('Generador de mundo incompatible.');
    }
  }

  Data toJson() => {
    'seed': seed,
    'worldRevision': worldRevision,
    'difficulty': difficulty,
    'day': day,
    'nights': nights,
    'elapsed': elapsed,
    'level': level,
    'kills': kills,
    'bosses': bosses,
    'built': built,
    'deaths': deaths,
    'finds': finds,
    'decisions': decisions,
    'seals': seals,
    'affinity': affinity,
    'achievement': achievement,
    'hasAchievement': hasAchievement,
    'tip': tip,
    'summary': summary,
    if (lastAttack != null) 'lastAttack': lastAttack,
    if (lastAttackType != null) 'lastAttackType': lastAttackType,
    if (lastDecision != null) 'lastDecision': lastDecision,
    if (cityRank != null) ...{
      'cityRank': cityRank,
      'workshops': workshops,
      'bastions': bastions,
    },
    'milestones': milestones,
    'fallenGuards': fallenGuards,
    'fallenCompanions': fallenCompanions,
    'appearance': appearance,
  };

  /// Same generator, seed and difficulty. The usual new-campaign entry point
  /// equips the starter sword and assigns a fresh identifier to this run.
  Simulation restart() => Simulation(
    seed: seed,
    difficulty: difficulty,
    worldRevision: worldRevision,
  )..extra.addAll(appearance);
}

extension CampaignMemory on Simulation {
  /// Keep the most recent milestones, not one entry for every hit or tick.
  void recordMilestone(String event) {
    final history = (extra['runMilestones'] ??= <dynamic>[]) as List;
    if (history.length >= 12) history.removeRange(0, history.length - 11);
    history.add(<String, dynamic>{'day': day, 'night': night, 'event': event});
  }

  String? get heroFall => !over && (respawn > 0 || _prompt == 'death')
      ? extra['heroFall'] as String?
      : null;

  String? get heroFallText {
    if (over || respawn <= 0 && _prompt != 'death') return null;
    final who = heroFall;
    final pct = (100 * altarHp / altarMax).round().clamp(0, 100);
    return [
      if (who != null) 'Te derribó $who',
      if (respawn > 0) 'Vuelves en ${respawn.ceil()} s',
      'Altar al $pct %',
    ].join(' · ');
  }

  String? get lastAltarHit => extra['altarHit']?['name'] as String?;

  /// The memorial outlives the shorter event log. A defeat may interrupt
  /// a tick before fallen units are removed, so record only the HP crossing.
  List<String> get fallenCompanions =>
      List<String>.unmodifiable(extra['fallenCompanions'] as List? ?? const []);

  // Only damage that actually crosses zero can be the cause of the loss.
  // Earlier hits must never be blamed for a missing cause in an old save.
  void _recordAltarHit(Unit attacker, double damage) {
    extra['altarHit'] = <String, dynamic>{
      'type': attacker.type,
      'name': attacker.title,
      'day': day,
      'night': night,
      'time': elapsed,
      'damage': damage,
      'fatal': altarHp <= 0,
    };
  }

  void _harmAlly(Unit pet, Unit attacker, double damage) {
    if (pet.hp <= 0) return;
    pet.hp -= damage;
    if (pet.hp > 0 || !companionSpecies.contains(pet.type)) return;
    recordMilestone('${pet.title} cayó ante ${attacker.title}.');
    final memorial = (extra['fallenCompanions'] ??= <dynamic>[]) as List;
    if (memorial.length >= 30) memorial.removeRange(0, memorial.length - 29);
    memorial.add(
      [
        '${night ? 'Noche' : 'Día'} $day',
        if (inDungeon) 'Sala $room',
        pet.title == pet.species
            ? pet.species
            : '${pet.title} (${pet.species})',
        attacker.title,
      ].join(' · '),
    );
  }

  String? _achievement(bool marble) {
    final ending = extra['ending'];
    if (ending is String) return 'Alcanzaste el desenlace «$ending».';
    if (_count('abyssKills') > 0) return 'Derrotaste al Vacío Primordial.';
    if (sealsFound == legends.length)
      return 'Reuniste los siete sellos del Olimpo.';
    if (bosses > 0) {
      final boss = extra['lastBoss'];
      if (boss is String) return 'Venciste a $boss en combate.';
      return bosses == 1 ? 'Venciste a un jefe.' : 'Venciste a $bosses jefes.';
    }
    if (marble) return 'Recuperaste el Ojo de Mármol.';
    if (legendSolved('hephaestus')) return 'Desbloqueaste el plano de Yunque.';
    if (sealsFound > 0)
      return 'Recuperaste ${sealsFound == 1 ? 'un sello' : '$sealsFound sellos'} del Olimpo.';
    if (_count('relics') > 0)
      return 'Recuperaste una reliquia de las profundidades.';
    if (residents.isNotEmpty)
      return 'Diste refugio a ${residents.first.title}.';
    if (pets.isNotEmpty)
      return '${pets.first.title} formó parte de tu compañía.';
    if (nightsSurvived > 0) return 'Viste el amanecer del día $day.';
    if (kills > 0)
      return kills == 1
          ? 'Abatiste a tu primer enemigo.'
          : 'Abatiste a $kills enemigos.';
    if (built > 0) return 'Levantaste tu primera construcción.';
    if (level > 1) return 'Alcanzaste el nivel $level.';
    if (_count('village') > 0)
      return 'Descubriste una aldea de supervivientes.';
    if (_count('chests') > 0)
      return 'Encontraste un cofre más allá de la zona inicial.';
    if (_count('distilled') > 0) return 'Preparaste tu primera poción.';
    if (extra['outingWalked'] == true)
      return 'Ampliaste el mapa de la zona inicial.';
    return null;
  }

  String _tip(String? type) {
    if (respawn > 0) {
      return 'Refuerza el centro con torres que protejan el altar durante los seis segundos que tardas en resucitar.';
    }
    return switch (type) {
      'ram' =>
        'Los demoledores buscan brechas en tus defensas. Concéntrate en ellos antes de que lleguen al altar.',
      'bomber' =>
        'Ataca a los explosivos a distancia antes de que entren en el radio del altar.',
      'harpy' =>
        'Las arpías vuelan sobre las murallas. Cubre el altar con torres de arqueros.',
      'runner' =>
        'Los sabuesos corren hacia el altar. Coloca trampas de hielo en sus rutas de entrada.',
      'archer' || 'warlock' =>
        'Sal a cortar el avance de los atacantes a distancia antes de que puedan apuntar al altar.',
      _ when Siege.byType.containsKey(type) => Siege.byType[type]!.advice,
      'minotaur' || 'hydra' =>
        'Ataca al jefe mientras prepara el golpe. Su punto débil queda expuesto hasta el impacto.',
      _ when !structures.any((s) => s.defensive && s.hp > 0) =>
        'Protege el altar con una torre de arqueros y repara tus defensas antes de cada anochecer.',
      _ when x * x + y * y > 144 =>
        'Reserva cristales para regresar al altar cuando empiece el asedio.',
      _ =>
        'Repara el altar y las defensas cercanas antes de adelantar la noche.',
    };
  }

  RunChronicle get chronicle {
    final impact = extra['altarHit'] as Data?;
    final fatal = over && impact?['fatal'] == true;
    final attacker = fatal ? lastAltarHit : null;
    final type = fatal ? impact!['type'] as String? : null;
    final choicesMade = (extra['chronicle'] as List? ?? const [])
        .whereType<Map>();
    final decision = choicesMade.lastOrNull?['decision'];
    final marble = marbleCarried || fulfilled(marbleVow);
    final achievement = _achievement(marble);
    final context = switch ((over, respawn > 0, night)) {
      (false, _, _) => 'La llama sigue encendida.',
      (_, true, _) => 'La llama se apagó mientras resucitabas.',
      (_, _, true) => 'La llama se apagó en la noche $day.',
      _ => 'La llama se apagó en el día $day.',
    };
    final events = (extra['runMilestones'] as List? ?? const [])
        .whereType<Map>();
    final recent = events.lastOrNull?['event'];
    final summary = recent is String ? '$recent $context' : context;
    final rank = cityRank;
    return RunChronicle.fromJson({
      'seed': seed,
      'worldRevision': _worldRevision,
      'difficulty': difficulty,
      'day': day,
      'nights': nightsSurvived,
      'elapsed': elapsed,
      'level': level,
      'kills': kills,
      'bosses': bosses,
      'built': built,
      'deaths': deaths,
      'finds':
          sealsFound + _count('chests') + _count('relics') + (marble ? 1 : 0),
      'decisions': choicesMade.length,
      'seals': sealsFound,
      'affinity': affinity,
      'achievement':
          achievement ?? 'Tu primera guardia comenzó junto al altar.',
      'hasAchievement': achievement != null,
      'tip': _tip(type),
      'summary': summary,
      'lastAttack': attacker,
      'lastAttackType': type,
      'lastDecision': decision is String ? decision : null,
      // The settlement can be in ruins. Keep its earned rank and choices
      // independently of the last twelve milestones and surviving buildings.
      if (rank != CityRank.camp) ...{
        'cityRank': rank.label,
        'workshops': workshops,
        'bastions': bastions,
      },
      'milestones': [
        for (final e in events)
          "${e['night'] == true ? 'Noche' : 'Día'} ${e['day']} · ${e['event']}",
      ],
      'fallenGuards': extra['fallenGuards'],
      'fallenCompanions': extra['fallenCompanions'],
      'appearance': extra,
    });
  }
}
