// Real-time rendering and camera only. Simulation ticks belong to the campaign.
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flame/flame.dart' show Flame;
import 'package:flame/game.dart' show FlameGame, Vector2;
import 'package:flutter/widgets.dart' hide Simulation;
import 'package:last_altar/game/navigation.dart' show Cell, dist2, nearestPath;
import 'package:last_altar/game/simulation.dart';

part 'pigments.dart';
part 'livery.dart';
part 'ground.dart';
part 'weather.dart';
part 'regional_life.dart';
part 'settlers.dart';
part 'map_art.dart';
part 'terrain.dart';
part 'ruins.dart';
part 'buildings.dart';
part 'city_plan.dart';
part 'wall_joints.dart';
part 'hero.dart';
part 'hero_pixels.dart';
part 'hero_costume.dart';
part 'hero_gear.dart';
part 'hero_evolution.dart';
part 'creatures.dart';
part 'bosses.dart';
part 'invaders.dart';
part 'familiars.dart';
part 'effects.dart';
part 'swing.dart';
part 'strike_art.dart';

typedef _Layer = ({double depth, void Function() paint});

/// Orthographic 2:1 projection. Sprites are drawn at integer resolution and
/// scaled with nearest-neighbour sampling, independently of the phone's DPI.
class AltarScene extends FlameGame {
  AltarScene(this.sim)
    : _charter = sim.extra['cityCharter'],
      _rank = sim.cityRank;

  final Simulation sim;
  Object? _charter;
  CityRank _rank;
  double? _ascension;
  final _atlas = _Atlas();
  final _wilds = _Wilds();
  final _seams = <_Seam>[];
  final _resample = Paint()
    ..isAntiAlias = false
    ..filterQuality = FilterQuality.medium;
  List<ui.Image>? _landscapes;

  // Flame owns the shared sprite sheets across campaigns.
  Future<void> loadScenery() async {
    _landscapes ??= await images.loadAll([
      'wilds.webp',
      for (final sheet in _Sheet.values) sheet.asset,
      for (final animal in _Familiar.values) animal.asset,
      for (final group in _Host.values) group.asset,
      ...{for (final boss in _Boss.values) boss.asset},
    ]);
  }

  Widget buildingPortrait(String kind, {int level = 1}) {
    final art = _Facade.choose(
      kind,
      _masonry(kind, level, _rank),
      _tier,
      false,
    );
    if (_landscapes == null) return const SizedBox.expand();
    return _portrait(images.fromCache(art.sheet.asset), art, _livery, _tier);
  }

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    await loadScenery();
  }

  final _layers = <_Layer>[];
  final _labels = <void Function()>[];
  final _occupied = <(int, int)>{};
  final _attacks = <Unit, Shot>{};
  final _aimLeft = Expando<bool>();
  final _muzzles = <(int, int), Offset>{};
  final _walls = <(int, int)>{};
  final _guardPassages = <(int, int)>{};
  final _hits = <({Rect rect, Offset tile})>[];
  final _residentHits = <({Rect rect, Settler who})>[];
  final _commutes = <Settler, _Commute>{};
  final _bossInk = Paint()
    ..filterQuality = FilterQuality.low
    ..isAntiAlias = false;
  final _brush = Paint();
  final _line = Paint()..style = PaintingStyle.stroke;
  final _shading = Paint();
  final _lightPalette = <int, ui.Gradient>{};
  final _terrainEdges = Path()
    ..moveTo(-32, 0)
    ..lineTo(0, -16)
    ..lineTo(32, 0)
    ..lineTo(0, 16)
    ..close();

  double _zoom = 1;
  double get zoom => _zoom;
  set zoom(double value) {
    if (value.isFinite) _zoom = value.clamp(.7, 2.3);
  }

  bool reduceMotion = false;
  String? _preview;
  String? get preview => photographing ? null : _preview;

  Offset? _photo;
  bool get photographing => _photo != null;
  double _originalZoom = 1;
  void openCamera() {
    if (photographing || sim.inDungeon) return;
    _originalZoom = zoom;
    _photo = Offset(sim.x, sim.y);
    stepEngine(stepTime: 0);
  }

  void closeCamera() {
    if (!photographing) return;
    _photo = null;
    zoom = _originalZoom;
    stepEngine(stepTime: 0);
  }

  void framePhoto(Offset target, double magnification) {
    if (!photographing || !target.isFinite) return;
    if (!sim.revealed(target.dx.round(), target.dy.round())) return;
    _photo = target;
    zoom = magnification;
    stepEngine(stepTime: 0);
  }

  void panPhoto(Offset point, Offset finger, double magnification) {
    if (!photographing || !point.isFinite || !finger.isFinite) return;
    final oldZoom = zoom;
    zoom = magnification;
    final target = viewFocus + (point - worldPoint(finger));
    zoom = oldZoom;
    framePhoto(target, magnification);
  }

  set preview(String? value) {
    if (value == null) {
      if (_preview != null) zoom = _playZoom;
      _survey = null;
    } else if (_preview == null) {
      _playZoom = zoom;
      // A tap-to-walk route can continue while the blueprints are open.
      // Pin the ground even before the first camera drag.
      _survey = Offset(sim.x, sim.y);
    }
    _preview = value;
  }

  double _playZoom = 1;
  Offset? _survey;

  /// A free camera is only a view of the map. It never reveals a tile,
  /// issues a movement order or changes the player's coordinates.
  Offset get viewFocus => _photo ?? _survey ?? Offset(sim.x, sim.y);
  void focusBuild(Offset? point) {
    if (preview == null || sim.inDungeon || point?.isFinite == false) return;
    _survey = point ?? Offset(sim.x, sim.y);
  }

  /// Keep the same point under the finger during both pinch and pan.
  void surveyFrom(Offset world, Offset finger, double magnification) {
    if (preview == null || sim.inDungeon || !world.isFinite || !finger.isFinite)
      return;
    zoom = magnification;
    focusBuild(viewFocus + (world - worldPoint(finger)));
  }

  Structure? relocating;
  Offset? pending;
  double _width = 0, _height = 0, _t = 0;
  final _strides = Expando<_Gait>();
  _Gait? _rideGait;
  final _presentPets = <Offset>[];
  Offset? _combatFocus;
  bool get _particles => !reduceMotion && sim.extra['particles'] != false;
  bool get _shadows => sim.extra['shadows'] != false;
  int get _frame => (_t * 9).floor() % 8;
  int get _tier => _stage(sim.affinity).sign;
  _Livery get _livery => _Livery.decode(sim.extra['style']);
  double get _scale => zoom * (_height / 400).clamp(.85, 1.9);
  double get tileWidth => 64 * _scale;
  Offset get _origin {
    final center = Offset(
      (_width * .5).roundToDouble(),
      (_height * .56).roundToDouble(),
    );
    final anchor = _photo ?? _survey;
    return anchor == null
        ? center + _impactOffset
        : center - _project(anchor.dx, anchor.dy) * _scale;
  }

  @override
  Color backgroundColor() => const Color(0xff10172a);

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    _width = size.x;
    _height = size.y;
  }

  Offset _project(num x, num y) {
    final dx = x - sim.x, dy = y - sim.y;
    return Offset((dx - dy) * 32, (dx + dy) * 16);
  }

  Offset worldToScreen(Offset world) =>
      _origin + _project(world.dx, world.dy) * _scale;
  Offset worldPoint(Offset local) {
    final p = (local - _origin) / _scale;
    return Offset(sim.x + p.dy / 32 + p.dx / 64, sim.y + p.dy / 32 - p.dx / 64);
  }

  Offset screenToWorld(Offset local) => worldPoint(local);

  /// Tall objects can be tapped on their crown as well as their footprint.
  /// For precise construction positioning use [worldPoint] instead.
  Offset targetPoint(Offset local) {
    final p = (local - _origin) / _scale;
    for (final hit in _hits.reversed) {
      if (hit.rect.contains(p)) return hit.tile;
    }
    return worldPoint(local);
  }

  @override
  void update(double dt) {
    super.update(dt);
    _t += math.min(.1, dt);
    // Menus may repaint the paused world. Start only on the next live tick.
    // A promotion replaces the charter, so normal frames need no rank list.
    final charter = sim.extra['cityCharter'];
    if (dt > 0 && !identical(_charter, charter)) {
      _charter = charter;
      final rank = sim.cityRank;
      if (rank.index > _rank.index && _particles) _ascension = _t;
      _rank = rank;
    }
    if (_ascension != null &&
        (!_particles ||
            preview != null ||
            sim.inDungeon ||
            sim.night ||
            sim.over ||
            _t - _ascension! >= _ascensionDuration)) {
      _ascension = null;
    }
  }

  @override
  void onRemove() {
    _atlas.clear();
    _shading.shader = null;
    for (final shader in _lightPalette.values) {
      shader.dispose();
    }
    _lightPalette.clear();
    super.onRemove();
  }

  // The Flame camera has no moving components. World, foreground and effects
  // share a single transform, inverted by worldPoint for input.
  @override
  void render(Canvas canvas) {
    super.render(canvas);
    if (_width <= 0 || _height <= 0) return;
    final center = _origin;
    final view = Rect.fromLTWH(
      -center.dx / _scale,
      -center.dy / _scale,
      _width / _scale,
      _height / _scale,
    );
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(_scale);
    _layers.clear();
    _labels.clear();
    _hits.clear();
    _residentHits.clear();
    _occupied.clear();
    _walls.clear();
    _guardPassages.clear();
    _muzzles.clear();
    _attacks.clear();
    _presentPets.clear();
    if (!sim.inDungeon) {
      for (final s in sim.structures) {
        _occupied.add((s.x, s.y));
        if (s.hp > 0 && (s.type == 'wall' || s.type == 'gate')) {
          _walls.add((s.x, s.y));
        }
      }
    }
    final plan = !sim.inDungeon && pending != null && preview != null
        ? (x: pending!.dx.round(), y: pending!.dy.round(), kind: preview!)
        : null;
    final moving = relocating;
    final valid =
        plan != null &&
        (moving != null
            ? sim.canRelocate(moving, plan.x, plan.y)
            : sim.buildIssue(plan.kind, plan.x, plan.y) == null);
    _wilds.prepare(sim, _t);
    _drawFloor(canvas, view);
    _drawEdges(canvas);
    if (!sim.inDungeon) _traces(canvas);
    if (!sim.inDungeon) {
      for (final (x, y) in sim.portals) {
        final p = _project(x, y);
        if (view.inflate(66).contains(p) && sim.revealed(x, y)) {
          _decoration(canvas, 'rift', p, x, y, 0, portal: true);
        }
      }
      // Patrols identify occupied gates before we pick the gate sprite.
      _settlers(canvas, view);
      // Preview neighbours against the proposed layout, after patrols have
      // read the real gates. The next frame rebuilds this set from the world.
      if (valid && (plan.kind == 'wall' || plan.kind == 'gate')) {
        if (moving != null) _walls.remove((moving.x, moving.y));
        _walls.add((plan.x, plan.y));
      }
      for (final s in sim.structures) {
        final p = _project(s.x, s.y);
        if (view.inflate(110).contains(p) && s.hp > 0) _structure(canvas, s, p);
      }
    }
    _atmosphere(canvas, view);
    _activeAuras(canvas);
    if (sim.siegeField case final lord?) _siegeGround(canvas, lord);
    final tx = sim.targetX, ty = sim.targetY;
    if (tx != null && ty != null) {
      final p = _project(tx, ty);
      _tileOutline(canvas, p, 0xfff9c770, fill: 0x38ffd44d);
      _ring(canvas, p, 12 + math.sin(_t * 6) * 3, 0xfffff4c8);
    }
    Shot? playerAction;
    for (final shot in sim.shots) {
      if (shot.type == 'warn') {
        _warnAttack(canvas, shot);
        continue;
      }
      // A companion or trap may shoot from the player's tile. Only explicit
      // player actions can animate the weapon. A manual swing has priority.
      if (shot.byHero) {
        if (shot is HeroStrike ||
            playerAction is! HeroStrike &&
                (sim.gathering || shot.x != shot.tx || shot.y != shot.ty)) {
          playerAction = shot;
        }
        continue;
      }
      final source = shot.source;
      if (source == null) continue;
      // Twin impacts share an attacker. The first strike faces the target.
      if (source.boss) {
        _attacks.putIfAbsent(source, () => shot);
      } else {
        _attacks[source] = shot;
      }
    }
    final target = !photographing && preview == null ? sim.attackTarget : null;
    final marked = !photographing && preview == null ? sim.markedEnemy : null;
    // Foreground props are painted after this pass. Reuse the visible units
    // to keep one target readable, including the first tap before marking.
    _combatFocus = null;
    final focus = marked ?? target;
    final picking =
        focus == null &&
        preview == null &&
        !sim.outingHidden &&
        !sim.practiced(CombatLesson.mark) &&
        !sim.inDungeon &&
        sim.message.isEmpty;
    double closest = 36;
    for (final u in sim.units) {
      final p = _project(u.x, u.y);
      if (u.hp > 0 &&
          view.inflate(u.boss ? 170 : 80).contains(p) &&
          (u.friendly || sim.revealed(u.x.round(), u.y.round()))) {
        if (u == focus) {
          _combatFocus = p;
        } else if (picking && !u.friendly && view.contains(p)) {
          final d = dist2(sim.x, sim.y, u.x, u.y);
          if (d <= closest) {
            closest = d;
            _combatFocus = p;
          }
        }
        if (u == target) _markTarget(canvas, u, p);
        if (u == marked) _showMark(canvas, u, p);
        _actor(canvas, u, p);
      }
    }
    _combatEchoes(canvas, view);
    _player(canvas, playerAction);
    _layers.sort((a, b) => a.depth.compareTo(b.depth));
    for (final layer in _layers) {
      layer.paint();
    }
    for (final shot in sim.shots) {
      if (shot.type != 'warn') _effect(canvas, shot, view);
    }
    if (!photographing)
      for (final label in _labels) {
        label();
      }
    if (plan != null) _construction(canvas, plan.x, plan.y, plan.kind, valid);
    if (!sim.inDungeon) _sky(canvas, view);
    _finish(canvas, view);
    canvas.restore();
    _atlas.trim();
  }

  void _drawFloor(Canvas c, Rect view) {
    // Traversing diagonals culls all off-camera chunks before any terrain,
    // visibility or feature query, even far from the origin.
    final first = (sim.x + sim.y + (view.top - 18) / 16).floor();
    final last = (sim.x + sim.y + (view.bottom + 86) / 16).ceil();
    // The widest asymmetric canopy reaches 45 px past its trunk.
    const lateral = 46;
    for (int row = first; row <= last; row++) {
      final pivot = (row + sim.x - sim.y) / 2;
      final right = (pivot + (view.right + lateral) / 64).floor();
      for (
        int x = (pivot + (view.left - lateral) / 64).ceil();
        x <= right;
        x++
      ) {
        final y = row - x, p = _project(x, y);
        final visible = p.dy < view.bottom + 18;
        final hash = _hash(x, y, sim.seed);
        if (sim.inDungeon && (x.abs() > 6 || y.abs() > 6)) continue;
        if (!sim.revealed(x, y)) {
          if (visible)
            _atlas.stamp(
              c,
              ('fog', hash % 8),
              p,
              (b) => _mist(b, hash % 8),
              w: 68,
              h: 36,
              foot: 18,
            );
          continue;
        }
        final land = sim.terrain(x, y);
        if (visible) {
          _atlas.stamp(
            c,
            ('tile', land, hash % 8),
            p,
            (b) => _ground(b, land, hash % 8),
            w: 68,
            h: 36,
            foot: 18,
          );
          if (!sim.inDungeon && preview == null)
            _queueEdges(x, y, land, p, hash);
          if (land == 'water' && _particles) {
            final f = (_t * .65 + hash % 32 / 32) % 1;
            final a = (125 * math.sin(f * math.pi)).round();
            c.drawRect(
              Rect.fromLTWH(p.dx - 9 + 14 * f, p.dy + (hash % 11 - 5), 8, 1),
              _brush..color = Color(a << 24 | 0xaeffff),
            );
          }
          if (preview != null && land != 'rock' && land != 'water')
            _tileOutline(c, p, 0x55fff2bf);
        }
        final f = land == 'rock'
            ? (sim.inDungeon ? 'crypt' : 'rock')
            : sim.feature(x, y);
        if (visible &&
            !sim.inDungeon &&
            _particles &&
            preview == null &&
            f.isEmpty &&
            !_occupied.contains((x, y))) {
          _liveTile(c, p, x, y, land, hash);
        }
        if (f.isNotEmpty) {
          if (salvageStone.containsKey(f) &&
              (preview != null || _occupied.contains((x, y))))
            continue;
          final volcanic =
              f == 'rock' &&
              const [(0, -1), (0, 1), (-1, 0), (1, 0)].any(
                (d) =>
                    sim.revealed(x + d.$1, y + d.$2) &&
                    sim.terrain(x + d.$1, y + d.$2) == 'ash',
              );
          _decoration(c, f, p, x, y, hash % 4, land: volcanic ? 'ash' : land);
        } else if (!sim.inDungeon &&
            !_occupied.contains((x, y)) &&
            preview == null) {
          final detail = switch ((x, y)) {
            _ when _braziers.contains((x, y)) => 'brazier',
            _ when x.abs() <= 7 && y.abs() <= 7 => '',
            _ when land == 'forest' && hash % 6 == 0 => 'brush',
            _ when land == 'grass' && hash % 29 == 0 => 'brush',
            _ when (land == 'marble' || land == 'grass') && hash % 71 == 0 =>
              'amphora',
            _ => '',
          };
          if (detail.isNotEmpty) _decoration(c, detail, p, x, y, hash % 4);
        }
      }
    }
  }

  void _tileOutline(Canvas c, Offset p, int color, {int? fill}) {
    c.save();
    c.translate(p.dx, p.dy);
    if (fill != null) c.drawPath(_terrainEdges, _brush..color = Color(fill));
    c.drawPath(
      _terrainEdges,
      _line
        ..color = Color(color)
        ..strokeWidth = fill == null ? .7 : 1.5,
    );
    c.restore();
  }

  void _shadow(Canvas c, Offset p, double width) {
    if (!_shadows) return;
    c.drawOval(
      Rect.fromCenter(
        center: p.translate(_wilds.sun * width, 1),
        width: width,
        height: width * .38,
      ),
      _brush..color = const Color(0x57101825),
    );
  }

  void _hit(Offset p, int x, int y, double width, double height) {
    _hits.add((
      rect: Rect.fromLTRB(
        p.dx - width / 2,
        p.dy - height,
        p.dx + width / 2,
        p.dy + 5,
      ),
      tile: Offset(x.toDouble(), y.toDouble()),
    ));
  }

  void _decoration(
    Canvas c,
    String kind,
    Offset p,
    int x,
    int y,
    int variant, {
    bool portal = false,
    String land = 'grass',
  }) {
    if (kind == 'bridge' || kind == 'ford' || kind == 'memorial') {
      _wayside(c, kind, p, x, y);
      return;
    }
    if (kind == 'legend') {
      _monument(c, sim.legendAt(x, y)!, p, x, y);
      return;
    }
    final prop = _Prop.select(kind, variant, land);
    final natural =
        kind == 'wood' ||
        kind == 'stone' ||
        kind == 'iron' ||
        kind == 'herb' ||
        kind == 'brush';
    final seed = _hash(x, y, sim.seed);
    final scale = natural ? .93 + (seed >> 7) % 6 * .025 : 1.0;
    // Keep adjacent cliff feet joined and vary just the crest. Shrinking the
    // entire rock would expose walkable-looking gaps between blocked tiles.
    final cliff = kind == 'rock';
    final rise = cliff ? .70 + ((seed >> 9) % 7) * .075 : 1.0;
    final height = (prop.h - prop.foot) * scale * rise;
    final width = prop.w * scale;
    final ornaments = _ornaments.contains(kind);
    final marker = const {
      'shrine',
      'archive',
      'wildfire',
      'chest',
      'village',
      'dungeon',
      'exit',
      'rift',
    }.contains(kind);
    final fire = kind == 'beacon' || prop == _Prop.masonry && variant == 0;
    final raid = kind == 'village' && sim.invadedVillage(x, y);
    final liberated = kind == 'village' && sim.freedVillage(x, y);
    if (kind == 'village' && sim.pilgrimAt(x, y) && preview == null) {
      _roadPilgrim(c, x, y);
    }
    _layers.add((
      depth: p.dy,
      paint: () {
        final threshold = math.min(38.0, width * .46 + 7);
        final fade = p.dx.abs() < threshold && p.dy > 0 && p.dy < height + 2;
        final focus = _combatFocus;
        final coversRival =
            focus != null &&
            height > 24 &&
            (p.dx - focus.dx).abs() < threshold &&
            p.dy > focus.dy &&
            p.dy - focus.dy < height + 2;
        final alpha = coversRival
            ? .24
            : fade
            ? .40
            : 1.0;
        if (prop != _Prop.masonry) _shadow(c, p, width * .90);
        if (prop == _Prop.rift || prop == _Prop.exit) {
          _glow(
            c,
            p.translate(0, -21),
            34,
            portal
                ? 0x99fc3662
                : prop == _Prop.exit
                ? 0x7620d3eb
                : 0x779545fa,
          );
        }
        _paintProp(
          c,
          prop,
          p,
          alpha,
          mirror: (natural || cliff) && ((seed >> 6) & 1) == 1,
          scale: scale,
          rise: rise,
        );
        _detailLight(c, prop, p, seed, portal, alpha);
        if (kind == 'wildfire' || raid) {
          _localFire(c, p, alpha, raid);
        } else if (kind == 'archive') {
          _paintProp(c, _Prop.column, p.translate(-20, 2), alpha, scale: .73);
          _paintProp(c, _Prop.rubble, p.translate(12, 4), alpha, scale: .58);
        }
        if (fire) {
          final torch = p.translate(0, -30);
          _paintProp(c, _Prop.brazier, torch, alpha, scale: .72);
          if (alpha > .8)
            _glow(
              c,
              torch.translate(0, -20),
              42 + math.sin(_t * 3 + variant) * 2,
              0x97ff9a38,
            );
        }
        if (!portal && !ornaments && kind != 'rock' && kind != 'crypt') {
          _hit(p, x, y, width.clamp(26.0, 56.0), height);
        }
        if (marker) {
          final q = p.translate(0, -height - 8 + 2 * math.sin(_t * 3 + x));
          _gem(
            c,
            q,
            portal || raid || kind == 'wildfire'
                ? 0xffff7156
                : kind == 'exit' || liberated
                ? 0xff40f6ff
                : 0xffffda63,
          );
        }
      },
    ));
  }

  void _actor(Canvas c, Unit u, Offset p) {
    final animal = _Familiar.species[u.type];
    if (animal != null) {
      _companion(c, u, p, animal);
      return;
    }
    final invader = _Invader.byType[u.type];
    if (invader != null) {
      _invader(c, u, p, invader);
      return;
    }
    final boss = _Boss.byType[u.type];
    if (boss != null) _boss(c, u, p, boss);
  }

  void _player(Canvas c, Shot? action) {
    if (sim.respawn > 0 || sim.over) return;
    final swing = action is HeroStrike ? action : null;
    final style = _look(
      sim.extra,
      sim.affinity,
      sim.mounted,
      weapon: swing?.weapon,
    );
    final guarding = sim.guard > 0 && swing == null;
    final harvest = sim.gathering && !guarding && swing == null
        ? sim.feature(sim.x.round(), sim.y.round())
        : null;
    final idle = !sim.moving || harvest != null;
    final slide = !sim.mounted && sim.dodging
        ? (math.sin(math.pi * sim.dodgeProgress) * 4).round()
        : 0;
    final f = slide > 0
        ? (sim.dodgeProgress * 8).floor() % 8
        : idle
        ? (_t * 5).floor() % 8
        : _frame;
    var strike = 0;
    var dx = sim.facingX, dy = sim.facingY;
    if (sim.dodging) {
      dx = sim.dodgeX;
      dy = sim.dodgeY;
    }
    if (sim.charging && action == null && !guarding && harvest == null) {
      strike = 1;
      final u = sim.attackTarget;
      if (u != null) {
        dx = u.x - sim.x;
        dy = u.y - sim.y;
      }
    }
    if (action != null && !guarding) {
      final t = swing == null
          ? (1 - action.life / action.total).clamp(0.0, 1.0)
          : _swingProgress(swing);
      strike = 1 + (t * 4).floor().clamp(0, 3);
      if (harvest == null && (action.tx != action.x || action.ty != action.y)) {
        dx = action.tx - action.x;
        dy = action.ty - action.y;
      }
    }
    final mirror = dx < dy;
    final back = !sim.mounted && dx + dy < -.35 * (dx - dy).abs() && !guarding;
    final particles = _particles && style.stage.abs() >= 3;
    final aimed = swing != null && swing.melee;
    final angle = aimed ? math.atan2((dx + dy) * .5, (dx - dy).abs()) : 0.0;
    // Quantise pitch only for cached sprite poses, never for the hit itself.
    final pitch = aimed ? (angle * 6 / math.pi).round() : null;
    final reverse = aimed && swing.combo == 2;
    if (!sim.mounted) _rideGait = null;
    final pose = sim.mounted
        ? (_rideGait ??= _Gait()).sample(_t, sim.x, sim.y, sim.inDungeon)
        : 0;
    final rider = Offset(0, sim.mounted ? _Familiar.seats[pose] + 12 : 0);
    _layers.add((
      depth: .01,
      paint: () {
        _shadow(c, Offset.zero, sim.mounted ? 50 : 29);
        _ring(c, Offset.zero, sim.mounted ? 22 : 17, 0xffffdc76);
        if (sim.charging) _chargeHalo(c);
        if (sim.dodging) _dodgeTrail(c);
        if (sim.mounted) {
          _stampAnimal(
            c,
            _Familiar.horse,
            _bondRow(sim.affinity),
            pose,
            Offset.zero,
            mirror,
          );
        }
        if (aimed && back) _swing(c, swing, rider, mirror, angle);
        _atlas.stamp(
          c,
          (
            'hero',
            style,
            f,
            strike,
            guarding,
            idle,
            back,
            harvest,
            particles,
            pitch,
            reverse,
            slide,
          ),
          rider,
          (b) => _hero(
            b,
            style,
            f,
            strike,
            guarding,
            idle: idle,
            back: back,
            particles: particles,
            harvest: harvest,
            pitch: pitch,
            reverse: reverse,
            slide: slide,
          ),
          mirror: mirror,
        );
        if (aimed && !back) _swing(c, swing, rider, mirror, angle);
        if (sim.guard > 0 || sim.invulnerable > 0) {
          final middle = rider.translate(0, sim.mounted ? -13 : -21);
          final radius = sim.mounted ? 34.0 : 26.0;
          c.drawCircle(middle, radius, _brush..color = const Color(0x334dcdff));
          c.drawCircle(
            middle,
            radius,
            _line
              ..color = const Color(0xdd89edff)
              ..strokeWidth = 1.5,
          );
        }
        if (sim.hp < sim.maxHp)
          _health(
            c,
            rider.translate(0, style.stage.abs() >= 3 ? -59 : -51),
            sim.hp / sim.maxHp,
            28,
            0xff82f2a8,
          );
      },
    ));
  }

  void _construction(Canvas c, int x, int y, String kind, bool valid) {
    final p = _project(x, y);
    final moving = relocating;
    final color = valid ? 0xff83ffd0 : 0xffff4f3e;
    final level = moving?.level ?? 1;
    final range = switch (kind) {
      'divine' => math.sqrt(30.0),
      'catapult' || 'void' || 'poison' || 'archer' =>
        ((kind == 'catapult' ? 7.5 : 5.0) + level * .35) *
            (sim.nightEvent == 'Niebla' ? .76 : 1.0),
      'spikes' || 'bomb' || 'gas' || 'frost' => .97,
      _ => 0.0,
    };
    if (range > 0) _ring(c, p, range * 32 * math.sqrt2, color);
    _tileOutline(c, p, color, fill: color & 0x66ffffff);
    final model = _Architecture(
      kind,
      _masonry(kind, level, _rank),
      _tier,
      open: _open(kind, x, y),
    );
    _stampBuilding(c, model, p, .70, _facing(kind, x, y));
  }
}
