import 'dart:convert';
import 'dart:math' as math;

import 'entities.dart';
import 'navigation.dart';
import 'world.dart';
export 'entities.dart';

part 'campaign.dart';
part 'chronicle.dart';
part 'challenge.dart';
part 'patrol.dart';
part 'arcana.dart';
part 'recipes.dart';
part 'discoveries.dart';
part 'regions.dart';
part 'settlement.dart';
part 'city.dart';
part 'districts.dart';
part 'guard.dart';
part 'guard_combat.dart';
part 'bond.dart';
part 'omens.dart';
part 'vow_trail.dart';
part 'marble.dart';
part 'combat.dart';
part 'duels.dart';
part 'reactions.dart';
part 'enemies.dart';
part 'sieges.dart';
part 'explore.dart';
part 'fortress.dart';
part 'save.dart';

/// Optional follow-up on a world event. The HUD chooses how to display it.
enum NoticeAction {
  companions,
  trade,
  equipment,
  repair,
  discovery,
  settlement,
  alchemy,
}

/// A deterministic, camera-independent campaign. Time advances only via [step].
/// Positions are tile centres, measured in tiles. The altar is always at (0,0).
class Simulation {
  final int seed;
  final String difficulty;
  int _worldRevision = World.latest;
  late final World _world = World(seed, revision: _worldRevision);
  late int _rng = seed & 0x7fffffff;
  late int _insideRng = (seed ^ 0x5a17) & 0x7fffffff;
  int day = 1,
      level = 1,
      kills = 0,
      bosses = 0,
      deaths = 0,
      built = 0,
      xp = 0,
      affinity = 0;
  int get xpNext => 80 + level * 30;
  double x = 1,
      y = 1,
      hp = 120,
      maxHp = 120,
      energy = 100,
      maxEnergy = 100,
      ultimate = 0;
  double phaseLeft = _firstDaySeconds, respawn = 0, elapsed = 0, guard = 0;
  bool night = false,
      over = false,
      inDungeon = false,
      mounted = false,
      canRide = false;
  String _message = '';
  String get message => _message;
  NoticeAction? _noticeAction;
  NoticeAction? get noticeAction => _noticeAction;
  Settler? _noticeResident;
  Settler? get noticeResident => _noticeResident;
  set message(String s) {
    _noticeAction = null;
    _noticeResident = null;
    _message = s;
    _messageTime = 3.6;
  }

  void notifyAction(String text, NoticeAction action, {Settler? resident}) {
    message = text;
    _noticeAction = action;
    _noticeResident = resident;
    // Allow time to read and tap even at triple speed.
    _messageTime = 18;
  }

  void dismissNotice() {
    _message = '';
    _messageTime = 0;
    _noticeAction = null;
    _noticeResident = null;
  }

  double _messageTime = 0;
  Data extra = {
    'outingHidden': false,
    'bestiary': <String>[],
    'learned': <String>[],
    'hits': 0,
    'loot': 0,
    'village': 0,
    'taming': 0,
    'relics': 0,
  };
  Map<String, int> resources = {
    'wood': 30,
    'stone': 16,
    'iron': 2,
    'gold': 6,
    'herb': 4,
    'crystal': 1,
    'divine': 0,
    'void': 0,
  };
  List<String> choices = [];
  List<String> abilities = ['Corte', 'Rayo', 'Bálsamo', 'Tempestad'];
  List<double> cooldowns = [0, 0, 0, 0];
  List<Unit> units = [];
  List<Structure> structures = [Structure('altar', 0, 0, 1000)];
  List<Shot> shots = [];
  List<Cell> portals = [];
  List<Unit> get pets => units.where((u) => u.friendly && u.hp > 0).toList();
  bool get bossAlive => units.any((u) => u.boss && u.hp > 0);
  bool get threatened =>
      night ||
      inDungeon ||
      units.any(
        (u) =>
            !u.friendly &&
            u.hp > 0 &&
            (u.boss || (u.x - x).abs() < 9 && (u.y - y).abs() < 9),
      );
  Structure get _altar => structures.first;
  double get altarHp => _altar.hp;
  set altarHp(double h) => _altar.hp = h;
  double get altarMax => _altar.maxHp;
  set altarMax(double h) => _altar.maxHp = h;
  double? targetX, targetY;
  Unit? _markedEnemy;
  double? _chargeSince;
  double _pauseLeft = 0;
  final _impacts = <CombatImpact>[];
  double _dodgeLeft = 0, _dodgeX = 0, _dodgeY = 0;
  double _harvest = 0;
  bool get gathering => _harvest > 0;
  double _dx = 0,
      _dy = 0,
      _facingX = 1,
      _facingY = 0,
      _heroCooldown = 0,
      _guardCooldown = 0,
      _invulnerable = 0;
  bool get moving =>
      respawn <= 0 && (dodging || _dx != 0 || _dy != 0 || targetX != null);
  double get facingX => _facingX;
  double get facingY => _facingY;
  void _face(double dx, double dy, {bool action = false}) {
    if (!action && _left('aimUntil') > 0) return;
    final length = math.sqrt(dx * dx + dy * dy);
    if (length < 1e-6) return;
    _facingX = dx / length;
    _facingY = dy / length;
  }

  double get invulnerable => _invulnerable;
  double get blockCooldown => math.max(0, _guardCooldown);
  String choiceTitle = '', nightEvent = '';
  double _spawnIn = 0, _spawnDuration = 0, _protection = 0;
  int _remaining = 0, _totalWave = 0, _nightKills = 0, _combo = 0;
  bool _bossPending = false, _emergencyUsed = false;
  int _pendingLevels = 0;
  String _prompt = '';
  List<Cell> _path = [];
  Cell? _lastSeen;
  final _known = ExplorationMask();
  final _used = <Cell, int>{};
  final _field = FlowField(16);
  bool _fieldDirty = true;
  final _enemies = GridIndex<Unit>();
  final _buildings = <Cell, Structure>{};
  final _allies = <Unit>[];
  Unit? _siegeBoss;
  final _duties = <Settler, _Duty>{};
  final _orders = <int, ({GuardOrder order, Cell? gate})>{};
  final _deployed = <_Defender>[];
  double _homeX = 0, _homeY = 0, _depth = 0;
  int _room = 0;
  double _hazardIn = 0, _hazardX = 0, _hazardY = 0;
  bool _hazardArmed = false;
  int get room => _room;
  String _interior = '';
  int _layout = 0;
  bool _cleared = false;
  List<Unit> _outside = [];
  List<Shot> _outsideShots = [];
  List<Cell> _outsidePortals = [];
  final Set<Cell> _looted = {};
  double _introTime = 0;
  String announcement = '';
  String? announcedBoss;

  void _announceBoss(Unit boss, String message, {bool defeated = false}) {
    announcedBoss = boss.type;
    announcement = message;
    _introTime = defeated ? 2.4 : 2.8;
  }

  bool get showingBoss => _introTime > 0 && announcement.isNotEmpty;
  void skipAnnouncement() {
    _introTime = 0;
    announcement = '';
    announcedBoss = null;
  }

  Simulation({
    required this.seed,
    required this.difficulty,
    int worldRevision = World.latest,
  }) {
    if (worldRevision < 1 || worldRevision > World.latest)
      throw const FormatException('Generador de mundo incompatible.');
    _worldRevision = worldRevision;
    if (difficulty == 'Aprendiz') {
      altarHp = altarMax = 1400;
      resources.updateAll((_, v) => (v * 1.4).ceil());
    } else if (difficulty == 'Pesadilla') {
      altarHp = altarMax = 800;
      resources.updateAll((_, v) => (v * .8).ceil());
    }
    _reveal();
    _reindex();
  }

  factory Simulation.fromJson(Data json) => _restore(json);
  Data toJson() => _save();
  double _mod(String key) => (extra[key] as num? ?? 0).toDouble();
  double get _danger => switch (difficulty) {
    'Aprendiz' => .66,
    'Héroe' => 1.05,
    'Pesadilla' => 1.54,
    'Caos' => .72 + hashCell(day, 5, seed) % 115 / 100,
    _ => 1,
  };
  int _roll(int limit) {
    if (inDungeon) {
      _insideRng = (_insideRng * 1664525 + 1013904223) & 0x7fffffff;
      return (_insideRng >> 6) % limit;
    }
    _rng = (_rng * 1664525 + 1013904223) & 0x7fffffff;
    return (_rng >> 6) % limit;
  }

  bool get _locked => over || choices.isNotEmpty || respawn > 0;
  int get _daysCleared => day - 1;
  int get nightsSurvived => _daysCleared;
  void _reindex() {
    _buildings.clear();
    if (!inDungeon) {
      for (final s in structures) {
        if (s.hp > 0) _buildings[(s.x, s.y)] = s;
      }
    }
    _enemies.clear();
    _siegeBoss = null;
    _allies.clear();
    _deployed.clear();
    for (final u in units) {
      if (u.hp <= 0) continue;
      if (u.friendly) {
        _allies.add(u);
      } else {
        _enemies.add(u.x, u.y, u);
        if (u.boss) _siegeBoss = u;
      }
    }
  }

  void step(double dt) {
    if (dt <= 0 || !dt.isFinite || over || choices.isNotEmpty) return;
    // UI calls at 30 Hz. Substeps also keep direct headless use stable.
    while (dt > 1e-9 && !over && choices.isEmpty) {
      if (_pauseLeft > 0) {
        final frozen = math.min(dt, _pauseLeft);
        _pauseLeft -= frozen;
        dt -= frozen;
        continue;
      }
      final slice = math.min(dt, 1 / 30);
      dt -= slice;
      _tick(slice);
    }
  }

  void _tick(double dt) {
    if (altarHp <= 0) {
      _defeat();
      return;
    }
    if (showingBoss) {
      _introTime -= dt;
      if (_introTime <= 0) skipAnnouncement();
      return;
    }
    elapsed += dt;
    if (_impacts.isNotEmpty) {
      _impacts.removeWhere((i) => elapsed - i.time >= CombatImpact.lifetime);
    }
    _messageTime -= dt;
    if (_messageTime <= 0 && _message.isNotEmpty) dismissNotice();
    final recoveryTime = _inField('titan', x, y) ? dt * .4 : dt;
    for (var i = 0; i < cooldowns.length; i++) {
      cooldowns[i] = math.max(0, cooldowns[i] - recoveryTime);
    }
    _heroCooldown -= recoveryTime;
    _guardCooldown -= dt;
    _invulnerable = math.max(0, _invulnerable - dt);
    guard = math.max(0, guard - dt);
    if (respawn > 0) {
      respawn = math.max(0, respawn - dt);
      if (respawn == 0) {
        extra.remove('heroFall');
        hp = maxHp / 2;
        _invulnerable = 4;
        _placeAtBase();
        if (day == 2 && !night && dawnTrip == null) _planDawnTrip();
        message = 'La llama te devuelve a la vida.';
      }
    } else {
      final recovery = (night || inDungeon)
          ? (difficulty == 'Aprendiz' ? 2.3 : 1.55)
          : 3.6;
      energy = math.min(
        maxEnergy,
        energy + dt * (recovery + 2 * _power('Esencia')),
      );
      final regen = (!inDungeon && x * x + y * y < 8)
          ? ((difficulty == 'Aprendiz' ? 3.6 : 2.4) +
                    math.max(0, affinity) * .03) *
                (night ? (difficulty == 'Aprendiz' ? .8 : .4) : 1)
          : 0;
      hp = math.min(maxHp, hp + dt * (regen + _mod('regen') + brewRegen));
      final wasInside = inDungeon;
      if (dodging && targetX == null) {
        _stepDodge(dt);
      } else {
        _dodgeLeft = 0;
        if (!rooted)
          _walk(_inField('poseidon', x, y) && !gathering ? dt * .45 : dt);
      }
      if (wasInside != inDungeon || choices.isNotEmpty) return;
    }
    for (final s in shots) {
      s.life -= dt;
    }
    shots.removeWhere((s) => s.life <= 0);
    if (!inDungeon) {
      _protection = math.max(0, _protection - dt);
      _advanceClock(dt);
    }
    _reindex();
    if (!inDungeon) _towers(dt);
    for (final pet in _allies) {
      _petTick(pet, dt);
    }
    final count = units.length;
    bool wallLost = false;
    for (int i = 0; i < count; i++) {
      final u = units[i];
      if (u.friendly || u.hp <= 0) continue;
      _enemyTick(u, dt);
      if (altarHp <= 0) {
        _defeat();
        return;
      }
      if (choices.isNotEmpty || respawn > 0 && inDungeon) break;
    }
    if (!inDungeon) {
      for (final s in structures) {
        if (s.hp <= 0) {
          _guardPostLost(s);
          wallLost = true;
        }
      }
      if (wallLost) {
        structures.removeWhere((s) => s.hp <= 0);
        _fieldDirty = true;
      }
    }
    units.removeWhere((u) => u.hp <= 0);
    if (inDungeon) {
      if (choices.isEmpty) _dungeonHazard(dt);
      if (respawn > 0) {
        _leave();
        _placeAtBase();
      } else if (!_cleared && !units.any((u) => !u.friendly)) {
        _cleared = true;
        message = 'Sala despejada. Elige un portal o sal por el sur.';
      }
    } else if (night &&
        _remaining == 0 &&
        !_bossPending &&
        !units.any((u) => !u.friendly && !u.guardian) &&
        choices.isEmpty) {
      _dawn();
    }
    if (choices.isEmpty) _offer();
  }

  void _defeat() {
    over = true;
    altarHp = 0;
    _halt();
    choices.clear();
    message = 'El altar ha caído.';
  }
}
