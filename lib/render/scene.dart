// Real-time rendering and camera only. Simulation ticks belong to the campaign.
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flame/game.dart' show FlameGame, Vector2;
import 'package:flutter/widgets.dart' hide Simulation;
import 'package:last_altar/game/simulation.dart';

part 'pigments.dart';
part 'livery.dart';
part 'ground.dart';
part 'ruins.dart';
part 'buildings.dart';
part 'hero.dart';
part 'hero_pixels.dart';
part 'hero_costume.dart';
part 'hero_gear.dart';
part 'hero_evolution.dart';
part 'creatures.dart';
part 'effects.dart';

typedef _Layer = ({double depth, void Function() paint});

/// Orthographic 2:1 projection. Sprites are drawn at integer resolution and
/// scaled with nearest-neighbour sampling, independently of the phone's DPI.
class AltarScene extends FlameGame {
  AltarScene(this.sim);

  final Simulation sim;
  final _atlas = _Atlas();
  final _layers = <_Layer>[];
  final _labels = <void Function()>[];
  final _occupied = <(int, int)>{};
  final _walls = <(int, int)>{};
  final _hits = <({Rect rect, Offset tile})>[];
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

  String? preview;
  Structure? relocating;
  Offset? pending;
  double _width = 0, _height = 0, _t = 0;
  Offset? _lastPosition;
  Shot? _heroStrike;
  bool _mirror = false, _facingAway = false;
  bool get _particles => sim.extra['particles'] != false;
  bool get _shadows => sim.extra['shadows'] != false;
  int get _frame => (_t * 9).floor() % 8;
  int get _tier => _stage(sim.affinity).sign;
  _Livery get _livery => _Livery.decode(sim.extra['style']);
  double get _scale => zoom * (_height / 400).clamp(.85, 1.9);
  double get tileWidth => 64 * _scale;
  Offset get _origin =>
      Offset((_width * .5).roundToDouble(), (_height * .56).roundToDouble());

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
    final pos = Offset(sim.x - sim.y, sim.x + sim.y);
    final delta = pos - (_lastPosition ?? pos);
    if (delta.dx.abs() > .001) _mirror = delta.dx < 0;
    if (delta.distanceSquared > .00001) _facingAway = delta.dy < -.001;
    _lastPosition = pos;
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
    _occupied.clear();
    _walls.clear();
    if (!sim.inDungeon) {
      for (final s in sim.structures) {
        _occupied.add((s.x, s.y));
        if (s.type == 'wall' || s.type == 'gate') _walls.add((s.x, s.y));
      }
    }
    _drawFloor(canvas, view);
    if (!sim.inDungeon) {
      for (final (x, y) in sim.portals) {
        final p = _project(x, y);
        if (view.inflate(66).contains(p) && sim.revealed(x, y)) {
          _decoration(canvas, 'rift', p, x, y, 0, portal: true);
        }
      }
      for (final s in sim.structures) {
        final p = _project(s.x, s.y);
        if (view.inflate(110).contains(p) && s.hp > 0) _structure(canvas, s, p);
      }
    }
    _atmosphere(canvas, view);
    final tx = sim.targetX, ty = sim.targetY;
    if (tx != null && ty != null) {
      final p = _project(tx, ty);
      _tileOutline(canvas, p, 0xfff9c770, fill: 0x38ffd44d);
      _ring(canvas, p, 12 + math.sin(_t * 6) * 3, 0xfffff4c8);
    }
    for (final shot in sim.shots) {
      if (shot.type == 'warn') _warning(canvas, shot);
    }
    for (final u in sim.units) {
      final p = _project(u.x, u.y);
      if (u.hp > 0 &&
          view.inflate(u.boss ? 170 : 70).contains(p) &&
          (u.friendly || sim.revealed(u.x.round(), u.y.round()))) {
        _actor(canvas, u, p);
      }
    }
    _player(canvas);
    _layers.sort((a, b) => a.depth.compareTo(b.depth));
    for (final layer in _layers) {
      layer.paint();
    }
    for (final shot in sim.shots) {
      if (shot.type != 'warn') _effect(canvas, shot, view);
    }
    for (final label in _labels) {
      label();
    }
    if (pending != null && preview != null && !sim.inDungeon)
      _construction(canvas, pending!, preview!);
    _finish(canvas, view);
    canvas.restore();
    _atlas.trim();
  }

  void _drawFloor(Canvas c, Rect view) {
    // Traversing diagonals culls all off-camera chunks before any terrain,
    // visibility or feature query, even far from the origin.
    final first = (sim.x + sim.y + (view.top - 18) / 16).floor();
    final last = (sim.x + sim.y + (view.bottom + 86) / 16).ceil();
    for (int row = first; row <= last; row++) {
      final pivot = (row + sim.x - sim.y) / 2;
      final right = (pivot + (view.right + 36) / 64).floor();
      for (int x = (pivot + (view.left - 36) / 64).ceil(); x <= right; x++) {
        final y = row - x, p = _project(x, y);
        final visible = p.dy < view.bottom + 18;
        final hash = _hash(x, y, sim.seed);
        if (sim.inDungeon && (x.abs() > 6 || y.abs() > 6)) continue;
        if (!sim.revealed(x, y)) {
          if (visible)
            _atlas.stamp(
              c,
              ('fog', hash % 6),
              p,
              (b) => _mist(b, hash % 6),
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
        if (f.isNotEmpty) {
          _decoration(c, f, p, x, y, hash % 4);
        } else if (!sim.inDungeon &&
            !_occupied.contains((x, y)) &&
            preview == null) {
          final detail =
              _temenos[(x, y)] ??
              switch (land) {
                'forest' when hash % 3 == 0 => 'brush',
                'marble' when (x.abs() > 2 || y.abs() > 2) && hash % 13 == 0 =>
                  'ruin',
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
        center: p + const Offset(3, 1),
        width: width,
        height: width * .38,
      ),
      _brush..color = const Color(0x57101825),
    );
  }

  double _occlusion(Offset p, double h) =>
      p.dx.abs() < 25 && p.dy > 0 && p.dy < h - 3 ? .43 : 1;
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
  }) {
    final height = switch (kind) {
      'wood' || 'stela' => 57.0,
      'portico' => 75.0,
      'crypt' => 40.0,
      'herb' => 16.0,
      'chest' => 18.0,
      'shrine' => 58.0,
      'village' || 'dungeon' || 'rift' || 'exit' => 43.0,
      _ => 25.0,
    };
    final animated = kind == 'rift' || kind == 'exit';
    final fire = kind == 'brazier' || kind == 'crypt' && variant == 0;
    final frame = animated || fire ? _frame : 0;
    _layers.add((
      depth: p.dy,
      paint: () {
        _shadow(
          c,
          p,
          kind == 'brazier'
              ? 15
              : height > 35
              ? 42
              : 28,
        );
        if (animated)
          _glow(
            c,
            p + const Offset(0, -19),
            34,
            portal ? 0x88fe315b : 0x77a070ff,
          );
        _atlas.stamp(
          c,
          ('feature', kind, variant, frame),
          p,
          (b) => _feature(b, kind, variant, frame),
          alpha: _occlusion(p, height),
        );
        if (fire) {
          _glow(
            c,
            p.translate(0, kind == 'crypt' ? -51 : -35),
            sim.night || sim.inDungeon ? 35 : 19,
            0x7bffa12a,
          );
        }
        if (!portal &&
            !_ornaments.contains(kind) &&
            kind != 'rock' &&
            kind != 'crypt')
          _hit(p, x, y, height > 36 ? 38 : 26, height);
        if (const {
          'shrine',
          'chest',
          'village',
          'dungeon',
          'exit',
          'rift',
        }.contains(kind)) {
          final q = p.translate(0, -height - 8 + 2 * math.sin(_t * 3 + x));
          _gem(
            c,
            q,
            portal
                ? 0xffff7156
                : kind == 'exit'
                ? 0xff40f6ff
                : 0xffffda63,
          );
        }
      },
    ));
  }

  void _structure(Canvas c, Structure s, Offset p) {
    final k = s.type;
    final frame =
        const {'altar', 'void', 'divine', 'poison', 'prism'}.contains(k)
        ? _frame
        : 0;
    final open =
        k == 'gate' && (s.x - sim.x).abs() < 1.2 && (s.y - sim.y).abs() < 1.2;
    final tier = _tier;
    final wall = k == 'wall' || k == 'gate';
    final turn =
        wall &&
        (_walls.contains((s.x, s.y - 1)) || _walls.contains((s.x, s.y + 1))) &&
        !_walls.contains((s.x - 1, s.y)) &&
        !_walls.contains((s.x + 1, s.y));
    final h = k == 'altar'
        ? 76.0
        : s.trap
        ? 14.0
        : s.tower
        ? k == 'catapult'
              ? 42.0
              : 71.0 + s.level * 3
        : s.factory
        ? 42.0
        : 27.0;
    _layers.add((
      depth: p.dy - (s.trap || open ? 12 : 0),
      paint: () {
        _shadow(c, p, s.trap ? 35 : 57);
        final alpha = _occlusion(p, h);
        _atlas.stamp(
          c,
          ('building', k, s.level, tier, frame, open, _livery),
          p,
          (b) => _building(b, k, s.level, tier, frame, open, _livery),
          h: 124,
          foot: 22,
          alpha: alpha,
          mirror: turn,
        );
        _hit(p, s.x, s.y, 43, h);
        if (k == 'altar') {
          final q = p.translate(0, -54);
          _glow(
            c,
            q,
            44 + math.sin(_t * 9) * 3,
            tier < 0 ? 0x7db953ff : 0x78ffca3b,
          );
          if (_particles) _embers(c, q, tier < 0 ? 0xffca7cff : 0xffffed94, 14);
        } else if (s.blessing.isNotEmpty) {
          _gem(c, p.translate(0, -h - 4), 0xffba9bff);
        } else if (s.factory && s.wear >= 1) {
          _gem(c, p.translate(0, -h - 4), 0xffff755c);
        }
        if (s.hp < s.maxHp)
          _health(c, p.translate(0, -h - 9), s.hp / s.maxHp, 32, 0xfff7ca62);
      },
    ));
  }

  void _actor(Canvas c, Unit u, Offset p) {
    final tier = u.friendly ? _stage(sim.affinity) : 0;
    final f = ((_t * (u.slow > 0 ? 4 : 9)).floor() + u.type.length) % 8;
    final winged = u.flying || u.type == 'eagle' || u.type == 'phoenix';
    final scale = u.boss
        ? ((u.type == 'titan' || u.type == 'abyss') ? 1.95 : 1.48)
        : 1.0;
    final loc = winged ? p.translate(0, -15 + math.sin(_t * 4) * 3) : p;
    final h = switch (u.type) {
      'titan' || 'abyss' || 'minotaur' || 'hades' || 'hydra' => 64.0,
      'wolf' || 'lion' || 'runner' || 'cerberus' => 26.0,
      _ => 44.0,
    };
    _layers.add((
      depth: p.dy + (winged ? 24 : 0),
      paint: () {
        _shadow(c, p, scale * (winged ? 18 : 24));
        if (u.friendly || u.boss || u.poison > 0 || u.slow > 0) {
          _ring(
            c,
            p,
            scale * 14,
            u.poison > 0
                ? 0xffa3ec53
                : u.slow > 0
                ? 0xff70efff
                : u.friendly
                ? 0xff77ffdb
                : 0xffed5e60,
          );
        }
        if (u.enraged)
          _glow(c, loc.translate(0, -26 * scale), 48 * scale, 0x98ff3821);
        _atlas.stamp(
          c,
          ('unit', u.type, f, u.enraged, tier),
          loc,
          (b) => _unitSprite(b, u.type, f, u.enraged, tier),
          mirror: u.dirX < u.dirY,
          scale: scale,
          alpha: u.boss ? _occlusion(p, h * scale) : 1,
        );
        if (u.boss || u.hp < u.maxHp)
          _health(
            c,
            loc.translate(0, -h * scale - 5),
            u.hp / u.maxHp,
            u.boss ? 60 : 20,
            u.friendly ? 0xff62dfc0 : 0xfff56050,
          );
      },
    ));
  }

  void _player(Canvas c) {
    if (sim.respawn > 0 || sim.over) {
      _heroStrike = null;
      return;
    }
    final style = _look(sim.extra, sim.affinity, sim.mounted);
    final guarding = sim.guard > 0;
    final harvest = sim.gathering && !guarding
        ? sim.feature(sim.x.round(), sim.y.round())
        : null;
    final idle = !sim.moving || harvest != null;
    final f = idle ? (_t * 5).floor() % 8 : _frame;
    // A shot keeps its launch coordinates as the hero walks. Track its
    // identity through recovery, and drop it as soon as it leaves the scene.
    Shot? action;
    if (!guarding) {
      for (final s in sim.shots.reversed) {
        if (s.type == 'heal' || s.type == 'warn' || s.total <= 0) continue;
        if (harvest == null && s.x == s.tx && s.y == s.ty) continue;
        if (harvest != null && s.type != 'hit') continue;
        if (identical(s, _heroStrike) ||
            ((s.x - sim.x).abs() < .2 && (s.y - sim.y).abs() < .2)) {
          action = s;
          break;
        }
      }
    }
    _heroStrike = action;
    var strike = 0;
    if (action != null) {
      final t = (1 - action.life / action.total).clamp(0.0, 1.0);
      strike = 1 + (t * 4).floor().clamp(0, 3);
      if (harvest == null) {
        _mirror = action.tx - action.x < action.ty - action.y;
        _facingAway = false;
      }
    }
    final particles = _particles && style.stage.abs() >= 3;
    final back = _facingAway && strike == 0 && !guarding;
    _layers.add((
      depth: .01,
      paint: () {
        _shadow(c, Offset.zero, sim.mounted ? 37 : 29);
        _ring(c, Offset.zero, 17, 0xffffdc76);
        _atlas.stamp(
          c,
          ('hero', style, f, strike, guarding, idle, back, harvest, particles),
          Offset.zero,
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
          ),
          mirror: _mirror,
        );
        if (guarding || sim.invulnerable > 0) {
          const middle = Offset(0, -21);
          c.drawCircle(middle, 26, _brush..color = const Color(0x334dcdff));
          c.drawCircle(
            middle,
            26,
            _line
              ..color = const Color(0xdd89edff)
              ..strokeWidth = 1.5,
          );
        }
        if (sim.hp < sim.maxHp)
          _health(
            c,
            Offset(
              0,
              (style.stage.abs() >= 3 ? -59.0 : -51.0) - (sim.mounted ? 14 : 0),
            ),
            sim.hp / sim.maxHp,
            28,
            0xff82f2a8,
          );
      },
    ));
  }

  void _construction(Canvas c, Offset pos, String kind) {
    final x = pos.dx.round(), y = pos.dy.round();
    final p = _project(x, y);
    final moving = relocating;
    final valid = moving != null
        ? sim.canRelocate(moving, x, y)
        : sim.revealed(x, y) &&
              !const {'water', 'rock'}.contains(sim.terrain(x, y)) &&
              sim.feature(x, y).isEmpty &&
              !sim.structures.any((s) => s.x == x && s.y == y) &&
              !sim.portals.contains((x, y)) &&
              (sim.x.round() != x || sim.y.round() != y) &&
              sim
                  .cost(kind)
                  .entries
                  .every((e) => (sim.resources[e.key] ?? 0) >= e.value);
    final color = valid ? 0xff83ffd0 : 0xffff4f3e;
    final range = switch (kind) {
      'catapult' => 7.85,
      'divine' => math.sqrt(30.0),
      'void' || 'poison' || 'archer' => 5.35,
      'spikes' || 'bomb' || 'gas' || 'frost' => .97,
      _ => 0.0,
    };
    if (range > 0) _ring(c, p, range * 32 * math.sqrt2, color);
    _tileOutline(c, p, color, fill: color & 0x66ffffff);
    _atlas.stamp(
      c,
      ('building', kind, moving?.level ?? 1, _tier, 0, false, _livery),
      p,
      (b) => _building(b, kind, moving?.level ?? 1, _tier, 0, false, _livery),
      h: 124,
      foot: 22,
      alpha: .7,
    );
  }
}
