part of 'simulation.dart';

// Campaign snapshots store explored cells and terrain changes, never generated
// chunks, navigation fields, spatial buckets or other reproducible caches.
List<List<int>> _cells(Iterable<Cell> values) => [
  for (final p in values) [p.$1, p.$2],
];
List<Cell> _positions(List list) => [
  for (final c in list) (c[0] as int, c[1] as int),
];
List<Unit> _units(List list) => [for (final u in list) Unit.fromJson(u)];
List<Shot> _shots(List list) => [for (final s in list) Shot.fromJson(s)];
Data _copy(Data extra) => jsonDecode(jsonEncode(extra)) as Data;

extension Snapshot on Simulation {
  Data _save() => {
    'version': 1,
    'worldRevision': _worldRevision,
    'harvest': _harvest,
    'seed': seed,
    'difficulty': difficulty,
    'rng': _rng,
    'insideRng': _insideRng,
    'day': day,
    'level': level,
    'kills': kills,
    'bosses': bosses,
    'deaths': deaths,
    'built': built,
    'xp': xp,
    'xpNext': xpNext,
    'affinity': affinity,
    'x': x,
    'y': y,
    'hp': hp,
    'maxHp': maxHp,
    'energy': energy,
    'maxEnergy': maxEnergy,
    'ultimate': ultimate,
    'phaseLeft': phaseLeft,
    'dayLength': dayLength,
    'respawn': respawn,
    'elapsed': elapsed,
    'guard': guard,
    'night': night,
    'over': over,
    'inDungeon': inDungeon,
    'mounted': mounted,
    'canRide': canRide,
    'message': _message,
    'messageTime': _messageTime,
    if (_noticeAction != null) 'noticeAction': _noticeAction!.name,
    if (_noticeResident != null) 'noticeResident': _noticeResident!.name,
    'extra': _copy(extra),
    if (_duties.isNotEmpty)
      'guardDuties': {
        for (final entry in _duties.entries)
          entry.key.name: entry.value.toJson(),
      },
    if (_orders.isNotEmpty)
      'guardOrders': [
        for (final entry in _orders.entries)
          {
            'id': entry.key,
            'order': entry.value.order.name,
            if (entry.value.gate case final g?) 'gate': [g.$1, g.$2],
          },
      ],
    'resources': {...resources},
    'choices': [...choices],
    'abilities': [...abilities],
    'cooldowns': [...cooldowns],
    'units': [for (final u in units) u.toJson()],
    'structures': [
      for (final (i, s) in structures.indexed) {...s.toJson(), 'position': i},
    ],
    'shots': [for (final s in shots) s.toJson()],
    'portals': _cells(portals),
    'targetX': targetX,
    'targetY': targetY,
    'facingX': facingX,
    'facingY': facingY,
    'heroCooldown': _heroCooldown,
    'guardCooldown': _guardCooldown,
    if (dodging) ...{
      'dodgeLeft': _dodgeLeft,
      'dodgeX': _dodgeX,
      'dodgeY': _dodgeY,
    },
    'invulnerable': _invulnerable,
    'choiceTitle': choiceTitle,
    'nightEvent': nightEvent,
    'spawnIn': _spawnIn,
    'spawnDuration': _spawnDuration,
    'protection': _protection,
    'remaining': _remaining,
    'totalWave': _totalWave,
    'nightKills': _nightKills,
    'combo': _combo,
    'bossPending': _bossPending,
    'emergencyUsed': _emergencyUsed,
    'pendingLevels': _pendingLevels,
    'prompt': _prompt,
    'path': _cells(_path),
    'known': _cells(_known),
    'used': [
      for (final e in _used.entries) [e.key.$1, e.key.$2, e.value],
    ],
    'homeX': _homeX,
    'homeY': _homeY,
    'depth': _depth,
    'room': _room,
    'interior': _interior,
    'layout': _layout,
    'hazardIn': _hazardIn,
    'hazardArmed': _hazardArmed,
    'hazardX': _hazardX,
    'hazardY': _hazardY,
    'cleared': _cleared,
    'outside': [for (final u in _outside) u.toJson()],
    'outsideShots': [for (final s in _outsideShots) s.toJson()],
    'outsidePortals': _cells(_outsidePortals),
    'looted': _cells(_looted),
    'introTime': _introTime,
    'announcement': announcement,
    if (announcedBoss != null) 'announcedBoss': announcedBoss,
  };
}

Simulation _restore(Data j) {
  if (j['version'] != 1)
    throw const FormatException('Versión de campaña incompatible.');
  // Region files are merged by chunk. Recover original placement order so
  // towers with the same cooldown resolve target priority deterministically.
  final buildings = List<Data>.from(j['structures']);
  if (buildings.isNotEmpty && buildings.first.containsKey('position')) {
    buildings.sort(
      (a, b) => (a['position'] as int).compareTo(b['position'] as int),
    );
  }
  final s =
      Simulation(
          seed: j['seed'],
          difficulty: j['difficulty'],
          worldRevision: j['worldRevision'] ?? 1,
        )
        .._harvest = (j['harvest'] as num?)?.toDouble() ?? 0
        .._rng = j['rng']
        .._insideRng = j['insideRng']
        ..day = j['day']
        ..level = j['level']
        ..kills = j['kills']
        ..bosses = j['bosses']
        ..deaths = j['deaths']
        ..built = j['built']
        ..xp = j['xp']
        ..affinity = j['affinity']
        ..x = j['x']
        ..y = j['y']
        ..hp = j['hp']
        ..maxHp = j['maxHp']
        ..energy = j['energy']
        ..maxEnergy = j['maxEnergy']
        ..ultimate = j['ultimate']
        ..phaseLeft = j['phaseLeft']
        ..respawn = j['respawn']
        ..elapsed = j['elapsed']
        ..guard = j['guard']
        ..night = j['night']
        ..over = j['over']
        ..inDungeon = j['inDungeon']
        ..mounted = j['mounted']
        ..canRide = j['canRide']
        .._message = j['message']
        .._messageTime = j['messageTime']
        .._noticeResident = Settler.values
            .where((who) => who.name == j['noticeResident'])
            .firstOrNull
        .._noticeAction = NoticeAction.values
            .where((action) => action.name == j['noticeAction'])
            .firstOrNull
        ..extra = _copy(j['extra'])
        ..resources = Map<String, int>.from(j['resources'])
        ..choices = List<String>.from(j['choices'])
        ..abilities = List<String>.from(j['abilities'])
        ..cooldowns = List<double>.from(j['cooldowns'])
        ..units = _units(j['units'])
        ..structures = [for (final b in buildings) Structure.fromJson(b)]
        ..shots = _shots(j['shots'])
        ..portals = _positions(j['portals'])
        ..targetX = j['targetX']
        ..targetY = j['targetY']
        .._facingX = (j['facingX'] as num?)?.toDouble() ?? 1
        .._facingY = (j['facingY'] as num?)?.toDouble() ?? 0
        .._heroCooldown = j['heroCooldown']
        .._guardCooldown = j['guardCooldown']
        .._dodgeLeft = j['dodgeLeft'] ?? 0.0
        .._dodgeX = j['dodgeX'] ?? 0.0
        .._dodgeY = j['dodgeY'] ?? 0.0
        .._invulnerable = j['invulnerable']
        ..choiceTitle = j['choiceTitle']
        ..nightEvent = j['nightEvent']
        .._spawnIn = j['spawnIn']
        .._spawnDuration = j['spawnDuration']
        .._protection = j['protection']
        .._remaining = j['remaining']
        .._totalWave = j['totalWave']
        .._nightKills = j['nightKills']
        .._combo = j['combo']
        .._bossPending = j['bossPending']
        .._emergencyUsed = j['emergencyUsed']
        .._pendingLevels = j['pendingLevels']
        .._prompt = j['prompt']
        .._path = _positions(j['path'])
        .._homeX = j['homeX']
        .._homeY = j['homeY']
        .._depth = j['depth']
        .._room = j['room']
        .._interior = j['interior']
        .._layout = j['layout']
        .._hazardIn = j['hazardIn'] ?? 0.0
        .._hazardArmed = j['hazardArmed'] ?? false
        .._hazardX = j['hazardX'] ?? 0.0
        .._hazardY = j['hazardY'] ?? 0.0
        .._cleared = j['cleared']
        .._outside = _units(j['outside'])
        .._outsideShots = _shots(j['outsideShots'])
        .._outsidePortals = _positions(j['outsidePortals'])
        .._introTime = j['introTime']
        ..announcement = j['announcement']
        ..announcedBoss = j['announcedBoss'];
  // Preserve the fraction earned when a campaign predates these curves.
  // A night already in progress keeps its own wave schedule, even in a dungeon.
  final oldGoal = j['xpNext'] as int? ?? 55 + 25 * s.level;
  if (oldGoal > 0 && oldGoal != s.xpNext) {
    s.xp = (s.xp * s.xpNext / oldGoal).round().clamp(0, s.xpNext - 1);
  }
  final oldDay = j['dayLength'] as num? ?? s._workdaySeconds;
  if (!s.night && oldDay > 0 && oldDay != s.dayLength) {
    s.phaseLeft = (s.phaseLeft / oldDay).clamp(0.0, 1.0) * s.dayLength;
  }
  if (s._worldRevision < 1 || s._worldRevision > World.latest) {
    throw const FormatException('Generador de mundo incompatible.');
  }
  if (s.structures.isEmpty || s.structures.first.type != 'altar') {
    throw const FormatException('Falta el altar de la campaña.');
  }
  // Older campaigns only have the current inventory, buildings and claimed
  // vows. Remember that evidence before the last bottle or defense disappears.
  if (!s.prepDefense &&
      (s.extra['vow:outpost'] == true ||
          s.structures.any((b) => b.defensive))) {
    s.extra['prepDefense'] = true;
  }
  if (!s.prepNectar && s.bottles(nectarSlot) > 0) s.extra['prepNectar'] = true;
  s._looted.addAll(_positions(j['looted']));
  s._known
    ..clear()
    ..addAll(_positions(j['known']));
  s._lastSeen = null;
  for (final c in j['used']) {
    s._used[(c[0], c[1])] = c[2];
  }
  for (final e in (j['guardDuties'] as Map? ?? const {}).entries) {
    final who = Settler.values.byName(e.key);
    if (!s.rescued(who)) continue;
    final duty = _Duty.fromJson(e.value);
    if (!s.night || !s.mobilized(who)) duty.standDown();
    s._duties[who] = duty;
  }
  for (final row in j['guardOrders'] as List? ?? const []) {
    final order = GuardOrder.values.byName(row['order']);
    final Cell? gate = row['gate'] == null
        ? null
        : _positions([row['gate']]).single;
    if (order == GuardOrder.patrol && !s.guardGates.contains(gate)) continue;
    s._orders[row['id']] = (order: order, gate: gate);
  }
  s._restoreCompanions();
  s._reindex();
  s._restoreLegends();
  return s;
}
