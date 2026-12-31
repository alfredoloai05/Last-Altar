part of 'scene.dart';

enum _Sheet {
  villa('relics.webp'),
  caravan('caravan.webp'),
  altar('altars.webp'),
  siege('towers.webp'),
  works('workshops.webp'),
  walls('ramparts.webp');

  const _Sheet(this.asset);
  final String asset;
}

// Crops use the native sheet coordinates. The artwork is packed unevenly,
// especially the crowns of towers, so each silhouette has its own bounds.
// Foot measures the distance below the centre of the occupied diamond.
// Focus is the light source or muzzle, measured from the top of the sprite.
enum _Facade {
  hearth(_Sheet.altar, Rect.fromLTRB(46, 0, 350, 407), 59, 78, 14, 21),
  sanctuary(_Sheet.altar, Rect.fromLTRB(397, 0, 759, 411), 72, 84, 16, 22),
  temple(_Sheet.altar, Rect.fromLTRB(808, 0, 1237, 409), 88, 89, 19, 24),
  radiantHearth(_Sheet.altar, Rect.fromLTRB(46, 412, 350, 822), 59, 78, 14, 21),
  radiantSanctuary(
    _Sheet.altar,
    Rect.fromLTRB(397, 413, 758, 830),
    72,
    84,
    16,
    22,
  ),
  radiantTemple(
    _Sheet.altar,
    Rect.fromLTRB(794, 411, 1247, 825),
    88,
    89,
    19,
    24,
  ),
  fallenHearth(_Sheet.altar, Rect.fromLTRB(44, 833, 350, 1254), 59, 78, 14, 21),
  fallenSanctuary(
    _Sheet.altar,
    Rect.fromLTRB(385, 832, 766, 1254),
    72,
    84,
    16,
    22,
  ),
  fallenTemple(
    _Sheet.altar,
    Rect.fromLTRB(786, 825, 1254, 1254),
    88,
    89,
    19,
    24,
  ),

  lookout(_Sheet.siege, Rect.fromLTRB(93, 12, 311, 359), 42, 65, 9, 16),
  keep(_Sheet.siege, Rect.fromLTRB(420, 10, 662, 360), 49, 74, 11, 16),
  citadel(_Sheet.siege, Rect.fromLTRB(772, 0, 1032, 364), 57, 85, 12, 25),
  catapult(_Sheet.siege, Rect.fromLTRB(34, 365, 341, 661), 54, 49, 10, 7, 14),
  onager(_Sheet.siege, Rect.fromLTRB(371, 360, 702, 668), 59, 55, 11, 8, 14),
  incendiary(
    _Sheet.siege,
    Rect.fromLTRB(720, 365, 1062, 675),
    65,
    60,
    12,
    9,
    15,
  ),
  sun(_Sheet.siege, Rect.fromLTRB(103, 663, 280, 969), 39, 68, 9, 16),
  vial(_Sheet.siege, Rect.fromLTRB(448, 670, 626, 971), 41, 68, 9, 20),
  eye(_Sheet.siege, Rect.fromLTRB(800, 675, 981, 972), 41, 69, 9, 14),
  solarWings(_Sheet.siege, Rect.fromLTRB(33, 971, 350, 1448), 61, 91, 12, 19),
  vipers(_Sheet.siege, Rect.fromLTRB(394, 973, 665, 1448), 53, 91, 12, 20),
  abyss(_Sheet.siege, Rect.fromLTRB(731, 974, 1036, 1448), 58, 92, 12, 21),

  sawmill(_Sheet.works, Rect.fromLTRB(1, 8, 416, 411), 59, 53, 12, 21),
  quarry(_Sheet.works, Rect.fromLTRB(423, 0, 826, 408), 61, 56, 14, 19),
  mine(_Sheet.works, Rect.fromLTRB(830, 0, 1254, 418), 61, 56, 12, 28),
  garden(_Sheet.works, Rect.fromLTRB(2, 415, 415, 826), 53, 48, 12, 19),
  prism(_Sheet.works, Rect.fromLTRB(423, 410, 827, 832), 60, 66, 14, 22),
  spikes(_Sheet.works, Rect.fromLTRB(839, 464, 1254, 802), 44, 32, 10, 11),
  gas(_Sheet.works, Rect.fromLTRB(3, 830, 416, 1238), 39, 34, 10, 10),
  bomb(_Sheet.works, Rect.fromLTRB(428, 842, 816, 1231), 38, 35, 10, 5, 6),
  frost(_Sheet.works, Rect.fromLTRB(831, 846, 1254, 1234), 41, 36, 10, 12),

  house(_Sheet.villa, Rect.fromLTRB(1087, 362, 1448, 694), 58, 51, 10, 29),
  farm(_Sheet.works, Rect.fromLTRB(2, 415, 415, 826), 57, 51, 12, 19),
  clinic(_Sheet.villa, Rect.fromLTRB(384, 367, 680, 709), 51, 59, 10, 31),
  forge(_Sheet.works, Rect.fromLTRB(1, 8, 416, 411), 61, 55, 12, 35),
  tavern(_Sheet.caravan, Rect.fromLTRB(320, 322, 640, 640), 62, 56, 12, 28),
  barracks(_Sheet.walls, Rect.fromLTRB(422, 418, 829, 833), 56, 60, 12, 24),

  palisade(_Sheet.walls, Rect.fromLTRB(10, 8, 407, 411), 43, 47, 11, 12),
  timberGate(_Sheet.walls, Rect.fromLTRB(429, 8, 827, 411), 46, 49, 11, 12),
  openTimber(_Sheet.walls, Rect.fromLTRB(844, 8, 1245, 411), 46, 49, 11, 12),
  stone(_Sheet.walls, Rect.fromLTRB(9, 418, 410, 827), 44, 51, 11, 12),
  stoneGate(_Sheet.walls, Rect.fromLTRB(422, 418, 829, 833), 46, 54, 11, 12),
  openStone(_Sheet.walls, Rect.fromLTRB(842, 418, 1248, 833), 46, 54, 11, 12),
  marble(_Sheet.walls, Rect.fromLTRB(5, 830, 411, 1254), 44, 56, 11, 12),
  bronzeGate(_Sheet.walls, Rect.fromLTRB(422, 834, 829, 1254), 47, 57, 11, 12),
  openBronze(_Sheet.walls, Rect.fromLTRB(841, 834, 1250, 1254), 47, 57, 11, 12);

  const _Facade(
    this.sheet,
    this.crop,
    this.width,
    this.height,
    this.foot,
    this.focus, [
    this.dx = 0,
  ]);
  final _Sheet sheet;
  final Rect crop;
  final double width, height, foot, focus, dx;

  static _Facade choose(String kind, int level, int tier, bool open) {
    final rank = switch (level) {
      < 3 => 0,
      < 5 => 1,
      _ => 2,
    };
    final stage = switch (level) {
      < 4 => 0,
      < 8 => 1,
      _ => 2,
    };
    return switch (kind) {
      'altar' => const [
        [fallenHearth, fallenSanctuary, fallenTemple],
        [hearth, sanctuary, temple],
        [radiantHearth, radiantSanctuary, radiantTemple],
      ][tier + 1][stage],
      'archer' => const [lookout, keep, citadel][rank],
      'catapult' => const [catapult, onager, incendiary][rank],
      'divine' => level < 4 ? sun : solarWings,
      'poison' => level < 4 ? vial : vipers,
      'void' => level < 4 ? eye : abyss,
      'wall' => const [palisade, stone, marble][rank],
      'gate' =>
        open
            ? const [openTimber, openStone, openBronze][rank]
            : const [timberGate, stoneGate, bronzeGate][rank],
      'mine' => mine,
      'quarry' => quarry,
      'sawmill' => sawmill,
      'garden' => garden,
      'prism' => prism,
      'spikes' => spikes,
      'gas' => gas,
      'frost' => frost,
      'bomb' => bomb,
      'house' => house,
      'farm' => farm,
      'clinic' => clinic,
      'forge' => forge,
      'tavern' => tavern,
      'barracks' => barracks,
      _ => throw ArgumentError.value(kind, 'kind', 'Construcción desconocida'),
    };
  }
}

// City façades follow the charter. Hit points, range, price and the real
// upgrade level are independent of what the masons have built around them.
int _masonry(String type, int level, CityRank rank) {
  final floor = switch (type) {
    'altar' =>
      rank.index >= CityRank.city.index
          ? 8
          : rank.index >= CityRank.fort.index
          ? 4
          : 1,
    'wall' || 'gate' =>
      rank.index >= CityRank.sanctuary.index
          ? 5
          : rank.index >= CityRank.town.index
          ? 3
          : 1,
    _ => 1,
  };
  return math.max(level, floor);
}

// The braziers share the altar footprint. They have no collision, health,
// hit area or simulated fire of their own. Reuse the matching hearth sprite.
void _cityBraziers(
  Canvas c,
  ui.Image sheet,
  CityRank rank,
  int tier,
  _Livery style,
  _Lighting light,
) {
  if (rank.index < CityRank.sanctuary.index) return;
  final small = _Facade.choose('altar', 1, tier, false);
  final scale = rank == CityRank.kingdom ? .36 : .27;
  for (final side in [-1, 1]) {
    c.save();
    c.translate(side * 33.0, 6);
    c.scale(scale);
    _drawFacade(c, sheet, small, style, tier, light);
    c.restore();
  }
}

// The wall width stays constant so adjoining modules always meet. Intermediate
// levels of other buildings grow without moving their foundations.
class _Architecture {
  final _Facade art;
  final double scale;
  _Architecture(String type, int level, int tier, {bool open = false})
    : art = _Facade.choose(type, level, tier, open),
      scale = switch (type) {
        'wall' || 'gate' => 1.0,
        'altar' => .97 + .009 * (level - 1),
        _ => .96 + .025 * (level - 1),
      };

  double get top => (art.height - art.foot) * scale;
  double get width => art.width * scale;
  Offset get light => Offset(art.dx * scale, art.focus * scale - top);
}

// Cache the masonry itself, not the animated fire, fumes or light. A night
// palette and an exhausted trap are separate finite cache entries.
enum _Lighting { day, night, spent }

ColorFilter? _pigment(_Facade art, _Livery style, int tier, _Lighting light) {
  if (light == _Lighting.spent) {
    // dart format off
    return const ColorFilter.matrix(<double>[
      .24, .25, .06, 0, 0,
      .12,  .4, .06, 0, 0,
      .12, .25,  .3, 0, 0,
        0,   0,   0, 1, 0,
    ]);
    // dart format on
  }
  final night = light == _Lighting.night && art.sheet != _Sheet.altar;
  final marble = art.sheet == _Sheet.walls || art.sheet == _Sheet.siege;
  final (r, g, b) = switch (marble ? tier : 0) {
    -1 => (.78, .59, 1.13),
    1 => (1.10, 1.04, .94),
    _ => (1.0, 1.0, 1.0),
  };
  final (sr, sg, sb) = switch (style) {
    _Livery.original => (1.0, 1.0, 1.0),
    _Livery.ares => (1.06, .88, .74),
    _Livery.poseidon => (.81, 1.03, 1.12),
  };
  if (!night && r == 1 && style == _Livery.original) return null;
  // dart format off
  return ColorFilter.matrix(<double>[
    r*sr*(night ? .72 : 1.0), 0, 0, 0, 0,
    0, g*sg*(night ? .78 : 1.0), 0, 0, 0,
    0, 0, b*sb*(night ? .99 : 1.0), 0, 0,
    0, 0, 0, 1, 0,
  ]);
  // dart format on
}

// Select blue-enamel pixels by their excess of blue over red and green.
// The alpha term excludes transparent edges. Keep intrinsically purple
// flames, the eye, poison and crystal colours legible for every livery.
ColorFilter _enamel(_Livery style, bool night) {
  final bronze = style == _Livery.ares;
  final k = night ? .7 : 1.0;
  // dart format off
  return ColorFilter.matrix(<double>[
    0, 0, (bronze ? 1.16 : .06)*k, 0, 0,
    0, (bronze ? .50 : .13)*k, (bronze ? .04 : .91)*k, 0, 0,
    0, 0, (bronze ? .26 : 1.02)*k, 0, 0,
    -1.5, -1.5, 3, 3, -798,
  ]);
  // dart format on
}

void _drawFacade(
  Canvas c,
  ui.Image image,
  _Facade art,
  _Livery style,
  int tier,
  _Lighting light,
) {
  final paint = Paint()
    ..isAntiAlias = false
    ..filterQuality = FilterQuality.medium
    ..colorFilter = _pigment(art, style, tier, light);
  final rect = Rect.fromLTWH(
    -art.width / 2,
    art.foot - art.height,
    art.width,
    art.height,
  );
  // The catapult flame below the citadel shares the bottom-right corner
  // of its source rectangle. Follow the masonry edge to isolate the tower.
  if (art == _Facade.citadel) {
    c.save();
    c.clipPath(
      Path()
        ..moveTo(rect.left, rect.top)
        ..lineTo(rect.right, rect.top)
        ..lineTo(rect.right, 2)
        ..lineTo(1, rect.bottom)
        ..lineTo(rect.left, rect.bottom)
        ..close(),
      doAntiAlias: false,
    );
  }
  c.drawImageRect(image, art.crop, rect, paint);
  _civicDetails(_Brush(c), art, light);
  if (style != _Livery.original &&
      light != _Lighting.spent &&
      (art.sheet == _Sheet.walls ||
          (art.sheet == _Sheet.altar && tier == 0) ||
          const {
            _Facade.lookout,
            _Facade.keep,
            _Facade.citadel,
            _Facade.incendiary,
            _Facade.solarWings,
            _Facade.mine,
            _Facade.sawmill,
            _Facade.quarry,
          }.contains(art))) {
    paint.colorFilter = _enamel(style, light == _Lighting.night);
    c.drawImageRect(image, art.crop, rect, paint);
  }
  if (art == _Facade.citadel) c.restore();
  if (style != _Livery.original && art.sheet == _Sheet.altar) {
    style.pennant(_Brush(c), 0, -15);
  }
}

/// The paused map shares the same loaded sheets as the game. Reuse one
/// portrait per appearance even for a long row of identical walls.
Future<Map<(String, int), CustomPainter>> fortressPins(Simulation sim) async {
  final pins = <(String, int), CustomPainter>{};
  final tier = _stage(sim.affinity).sign;
  final style = _Livery.decode(sim.extra['style']);
  if (sim.inDungeon) return pins;
  final rank = sim.cityRank;
  for (final b in sim.structures) {
    final key = (b.type, b.level);
    if (b.hp <= 0 || pins.containsKey(key)) continue;
    final art = _Facade.choose(
      b.type,
      _masonry(b.type, b.level, rank),
      tier,
      false,
    );
    final image = await Flame.images.load(art.sheet.asset);
    pins[key] = _BuildingPortrait(image, art, style, tier);
  }
  return pins;
}

// Used both before the first campaign (appearance settings) and by the HUD.
Widget fortressPortrait(
  int style,
  int affinity, {
  String kind = 'altar',
  int level = 5,
}) {
  final tier = _stage(affinity).sign;
  final art = _Facade.choose(kind, level, tier, false);
  return FutureBuilder<ui.Image>(
    future: Flame.images.load(art.sheet.asset),
    builder: (context, snapshot) {
      if (!snapshot.hasData) return const SizedBox.expand();
      return _portrait(snapshot.requireData, art, _Livery.decode(style), tier);
    },
  );
}

Widget _portrait(ui.Image image, _Facade art, _Livery style, int tier) =>
    CustomPaint(
      painter: _BuildingPortrait(image, art, style, tier),
      child: const SizedBox.expand(),
    );

class _BuildingPortrait extends CustomPainter {
  final ui.Image image;
  final _Facade art;
  final _Livery style;
  final int tier;
  const _BuildingPortrait(this.image, this.art, this.style, this.tier);
  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(size.width / art.width, size.height / art.height);
    canvas.save();
    canvas.translate(
      size.width / 2,
      size.height / 2 + (art.height / 2 - art.foot) * scale,
    );
    canvas.scale(scale);
    _drawFacade(canvas, image, art, style, tier, _Lighting.day);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BuildingPortrait old) =>
      image != old.image ||
      art != old.art ||
      style != old.style ||
      tier != old.tier;
}

// Only recently visible objects need a previous state. A loaded save or a
// camera pan must never replay all construction animations in a settlement.
class _ConstructionArt {
  final _visible = <Structure, _PreviousSite>{};
  final rubble = <({int x, int y, double born})>[];
  int? _count;
  int _frame = 0;
  final _newSites = <Structure>{};

  void begin(Simulation sim, double t) {
    final added = sim.built - (_count ?? sim.built);
    _count = sim.built;
    _newSites.clear();
    if (sim.inDungeon || sim.extra['particles'] == false) {
      _visible.clear();
      rubble.clear();
      return;
    }
    // Simulation.build appends the new structures in placement order.
    if (added > 0) {
      _newSites.addAll(
        sim.structures.skip(math.max(0, sim.structures.length - added)),
      );
    }
    rubble.removeWhere((e) => t - e.born >= 1.3);
    _visible.removeWhere((s, state) {
      if (s.hp <= 0 && rubble.length < 12) {
        rubble.add((x: s.x, y: s.y, born: t));
      }
      return state.frame != _frame || s.hp <= 0;
    });
    _frame++;
  }

  _PreviousSite watch(Structure s, double t) {
    final state = _visible[s] ??= _PreviousSite(
      s,
      _newSites.contains(s) ? t : null,
    );
    if (state.level < s.level || state.blessing != s.blessing) {
      state
        ..began = t
        ..level = s.level
        ..blessing = s.blessing
        ..work = _Work.upgrade;
    } else if (state.repairSerial != s.repairSerial) {
      // A paid repair closes the breach. Normal regeneration, magic and a
      // first sighting after a camera pan must never replay this effect.
      state
        ..began = t
        ..work = _Work.repair;
    }
    state.repairSerial = s.repairSerial;
    state.frame = _frame;
    return state;
  }
}

enum _Work { build, upgrade, repair }

class _PreviousSite {
  _PreviousSite(Structure s, this.began)
    : level = s.level,
      repairSerial = s.repairSerial,
      blessing = s.blessing;
  int frame = 0, level, repairSerial;
  String blessing;
  double? began;
  _Work work = _Work.build;
}

extension _Fortification on AltarScene {
  bool _open(String kind, int x, int y) =>
      kind == 'gate' &&
      ((x - sim.x).abs() < 1.2 && (y - sim.y).abs() < 1.2 ||
          _guardPassages.contains((x, y)));

  void _stampBuilding(
    Canvas c,
    _Architecture model,
    Offset p,
    double alpha,
    _Facing facing, {
    bool spent = false,
  }) {
    if (_landscapes == null) return;
    final art = model.art;
    final tier = _tier, style = _livery;
    final light = spent
        ? _Lighting.spent
        : sim.night
        ? _Lighting.night
        : _Lighting.day;
    _atlas.stamp(
      c,
      (art, style, tier, light, facing.joint),
      p,
      (b) {
        b.c.scale(2);
        final sheet = images.fromCache(art.sheet.asset);
        void facade() => _drawFacade(b.c, sheet, art, style, tier, light);
        final joint = facing.joint;
        if (joint == null) {
          facade();
        } else {
          _drawJoint(b.c, art, joint, facade);
        }
      },
      w: (art.width.toInt() + 2) * 2,
      h: (art.height.toInt() + 2) * 2,
      foot: (art.foot.toInt() + 1) * 2,
      scale: model.scale * .5,
      alpha: alpha,
      mirror: facing.mirror,
    );
  }

  void _structure(Canvas c, Structure s, Offset p) {
    final kind = s.type;
    final open = _open(kind, s.x, s.y);
    final model = _Architecture(
      kind,
      _masonry(kind, s.level, _rank),
      _tier,
      open: open,
    );
    final facing = _facing(kind, s.x, s.y);
    final h = model.top, width = model.width;
    // A trap checks for targets every 120 ms even when fully armed.
    final spent = s.trap && s.cd > .12;
    final site = _particles ? _wilds.works.watch(s, _t) : null;
    final age = site?.began == null ? double.infinity : _t - site!.began!;
    if (s.tower) _muzzles[(s.x, s.y)] = model.light;
    _layers.add((
      depth: open ? math.min(-.5, p.dy) : p.dy - (s.trap ? 12 : 0),
      paint: () {
        if (!open) _shadow(c, p, width * .91);
        final blocked =
            p.dy > 0 && p.dy < h + 2 && p.dx.abs() < width * .46 + 5;
        final opacity = blocked && !open ? .38 : 1.0;
        if (age < .55 && site!.work == _Work.build && !s.trap) {
          // The translucent full silhouette remains selectable at every
          // instant. Masonry rises from the same footprint as the final art.
          _stampBuilding(c, model, p, opacity * .32, facing, spent: spent);
          c.save();
          c.clipRect(
            Rect.fromLTRB(
              p.dx - width,
              p.dy - h * (.22 + age / .55 * .78),
              p.dx + width,
              p.dy + model.art.foot + 3,
            ),
          );
          _stampBuilding(c, model, p, opacity, facing, spent: spent);
          c.restore();
        } else {
          _stampBuilding(c, model, p, opacity, facing, spent: spent);
        }
        if (kind == 'altar' &&
            !blocked &&
            _landscapes != null &&
            _rank.index >= CityRank.sanctuary.index) {
          c.save();
          c.translate(p.dx, p.dy);
          _cityBraziers(
            c,
            images.fromCache(_Sheet.altar.asset),
            _rank,
            _tier,
            _livery,
            sim.night ? _Lighting.night : _Lighting.day,
          );
          c.restore();
        }
        _hit(p, s.x, s.y, width.clamp(30.0, 56.0), h);
        if (!blocked && !spent) {
          final repairing = site?.work == _Work.repair;
          if (repairing || age >= .46) {
            _buildingLight(c, s, model, p);
            if (s.level >= 2 && !s.trap && !open && s.type != 'wall') {
              _standard(c, s, p, model);
            }
          }
          if (repairing) {
            if (age < .8 && !open && s.hp >= s.maxHp * .6) {
              _mend(c, p, model, age / .8);
            }
          } else if (age < 1.26) {
            _raise(c, p, model, age, site!.work == _Work.upgrade, s.trap);
          }
          if (s.hp < s.maxHp * .6 && !s.trap) _breach(c, s, p, model);
        }
        if (s.blessing.isNotEmpty || (s.factory && s.wear >= 1)) {
          _gem(
            c,
            p.translate(0, -h - 5),
            s.blessing.isNotEmpty ? 0xffba9bff : 0xffff755c,
          );
        }
        if (s.hp < s.maxHp) {
          _health(c, p.translate(0, -h - 12), s.hp / s.maxHp, 32, 0xfff7ca62);
        }
      },
    ));
  }

  void _buildingLight(Canvas c, Structure s, _Architecture model, Offset p) {
    final focus = p + model.light;
    final phase = _t * 3 + s.x * 1.8 + s.y;
    final wave = math.sin(phase);
    switch (s.type) {
      case 'altar':
        final corrupted = _tier < 0;
        final flicker = math.sin(_t * 8) + math.cos(_t * 13);
        _glow(c, focus, 31 + flicker * 3, corrupted ? 0x9ad83aff : 0x94ffad23);
        _glow(
          c,
          focus.translate(flicker, -2 * wave),
          9 + flicker,
          corrupted ? 0xccffd7ff : 0xbaffffc7,
        );
        if (_particles)
          _embers(c, focus, corrupted ? 0xffef9aff : 0xffffe080, 12);
      case 'poison':
      case 'void':
      case 'divine':
        final color = switch (s.type) {
          'poison' => 0x8068fc31,
          'void' => 0x9bd341ff,
          _ => 0x93ffcc30,
        };
        _glow(c, focus, 18 + wave * 4, color);
        if (_particles && s.type == 'poison') _vapour(c, focus, phase);
      case 'catapult':
        if (model.art == _Facade.incendiary) {
          _glow(c, focus, 14 + wave * 3, 0xbaff7225);
          if (_particles) _embers(c, focus, 0xffffa038, 3);
        }
      case 'prism':
        if (!sim.night && s.wear < 1) {
          _glow(c, focus, 18 + wave * 4, 0x8a46edff);
          if (_particles) {
            for (int i = 0; i < 4; i++) {
              final a = phase + i * math.pi * .5;
              c.drawRect(
                Rect.fromCenter(
                  center: focus.translate(math.cos(a) * 15, math.sin(a) * 5),
                  width: 2,
                  height: 2,
                ),
                _brush..color = const Color(0xffceffff),
              );
            }
          }
        }
      case 'mine':
        for (final x in [-18.0, 10.0]) {
          _glow(
            c,
            focus.translate(x, 0),
            9 + wave,
            sim.night ? 0xb8ff922f : 0x72ffb647,
          );
        }
      case 'gas':
        if (_particles) _vapour(c, focus, phase);
      case 'clinic':
        _glow(c, focus, 12 + wave, 0x8b7fffcf);
      case 'house':
      case 'tavern':
        if (_particles && s.hp >= s.maxHp * .6) {
          _smoke(c, p.translate(model.width * .18, -model.top * .72), phase);
        }
        if (sim.night) _glow(c, focus, 12 + wave, 0xbaffb052);
      case 'forge':
        _glow(c, focus.translate(-10, 2), 13 + wave, 0xbaff7024);
        if (_particles) {
          _embers(c, p.translate(13, -37), 0xffffad58, 4);
          if (s.hp >= s.maxHp * .6)
            _smoke(c, p.translate(12, -model.top * .85), phase);
        }
      case 'bomb':
        _glow(c, focus, 7 + wave * 2, 0xbcff8c2d);
      case 'frost':
        _glow(c, focus, 10 + wave * 2, 0x8a5acfff);
    }
  }

  void _vapour(Canvas c, Offset p, double phase) {
    for (int i = 0; i < 4; i++) {
      final t = (_t * .62 + i * .25) % 1;
      final q = p.translate(math.sin(phase + i * 2) * 5, -t * 16);
      c.drawRect(
        Rect.fromCenter(center: q, width: 1 + t * 3, height: 1 + t * 2),
        _brush..color = Color(((148 * (1 - t)).round() << 24) | 0xb8ff4e),
      );
    }
  }
}

// Ornament and feedback share the sprite's local coordinates, never the
// camera or the simulation timers. Rank, damage and colour remain visible
// even on the low-power graphics profile.
extension _SettlementArt on AltarScene {
  void _standard(Canvas c, Structure s, Offset p, _Architecture model) {
    final royal = s.level >= 5;
    // The altar has no roof. Anchor its standard at the temple steps,
    // clear of the central flame even on the smallest form.
    final mast = s.type == 'altar'
        ? p.translate(-model.width * .39, -model.top * .12)
        : p.translate(-model.width * .21, -model.top * .57);
    final beat = _particles ? ((_t * 7 + s.y) % 6).floor() : 0;
    final side = _tier;
    final livery = _livery;
    final rank = s.level.clamp(2, 5);
    _atlas.stamp(
      c,
      ('standard', livery, beat, side, rank),
      mast,
      (b) {
        final dye = side < 0
            ? 0x722eac
            : side > 0
            ? 0x007a87
            : livery.dye;
        final edge = side < 0 ? 0xd698ff : livery.metal;
        b.box(-1, -14, 3, 23, _ink);
        b.box(0, -14, 1, 22, 0xd29753);
        b.gem(0, -15, royal ? 3 : 2, edge);
        b.dot(0, -16, _spark);
        final length = 6 + rank * 2;
        for (var x = 1; x < length; x++) {
          final y =
              -13 + (math.sin(x * .5 - beat * math.pi / 3) * x / 9).round();
          final h = (royal ? 10 : 8) - (x > length - 4 ? x - length + 4 : 0);
          b.box(x, y, 1, h, _ink);
          b.box(
            x,
            y + 1,
            1,
            h - 2,
            _mix(dye, _ink, math.sin(x * .6 + beat) * .15 + .22),
          );
          b.dot(x, y + 1, edge);
          if (rank > 2) b.dot(x, y + h - 2, edge);
        }
        if (rank >= 4) b.gem(6, -9, 2, edge);
        b.dot(6, -9, _spark);
      },
      w: 40,
      h: 32,
      foot: 10,
    );
  }

  void _smoke(Canvas c, Offset p, double phase, {bool fire = false}) {
    final tone = fire
        ? 0x302839
        : sim.night
        ? 0x8d9abb
        : 0xd2cfbe;
    for (var i = 0; i < 6; i++) {
      final q = (_t * (fire ? .44 : .31) + phase * .12 + i / 6) % 1;
      final x =
          p.dx +
          (q * q * (7 + _wilds.wind * 445) + math.sin(10 * q + phase * .21) * 2)
              .round();
      final y = p.dy - (q * (fire ? 42 : 34)).round();
      final d = 2 + (q * 6).round();
      final alpha = ((fire ? 170 : 94) * math.sin(q * math.pi)).round();
      c.drawRect(
        Rect.fromCenter(center: Offset(x, y), width: d * 1.7, height: d * 1.0),
        _brush..color = Color(alpha << 24 | tone),
      );
      c.drawRect(
        Rect.fromCenter(
          center: Offset(x, y - d * .32),
          width: d * 1.0,
          height: d * 1.5,
        ),
        _brush..color = Color((alpha ~/ 2) << 24 | tone),
      );
    }
  }

  Offset _breachPoint(Offset p, _Architecture model) =>
      p.translate(-model.width * .1, -model.top * .42);

  void _breach(Canvas c, Structure s, Offset p, _Architecture model) {
    final burning = s.hp < s.maxHp * .30;
    final hit = _breachPoint(p, model);
    _atlas.stamp(
      c,
      ('breach', burning),
      hit,
      (b) {
        b.stroke(-3, -6, 1, 0, 0xe8b883, 2);
        b.stroke(-4, -6, 0, 0, 0x231e2b, 2);
        b.stroke(0, 0, -3, 3, 0x151526, 2);
        b.stroke(-3, 4, 0, 7, 0x231e2b);
        b.stroke(-1, 1, 4, -1, 0x342331);
        if (burning) {
          b.stroke(-2, 2, 0, 0, 0xff7320);
          b.oval(0, 0, 1, 1, _spark);
        }
      },
      w: 20,
      h: 20,
      foot: 9,
    );
    if (burning && _particles) {
      _glow(c, hit, 12 + 2 * math.sin(_t * 8), 0x99ff5912);
      _embers(c, hit, 0xff8120, 3);
      _smoke(c, hit, s.x + s.y.toDouble(), fire: true);
    }
  }

  void _raise(
    Canvas c,
    Offset p,
    _Architecture model,
    double age,
    bool promoted,
    bool trap,
  ) {
    final h = model.top, w = model.width;
    final t = (age / 1.26).clamp(0.0, 1.0);
    final tone = promoted ? (_tier < 0 ? 0xffacff : 0xffda66) : 0xffe9b0;
    final pulse = math.sin(t * math.pi);
    final pos = p.translate(0, -h * (.15 + .9 * math.min(age / .62, 1.0)));
    if (!promoted && !trap && age < .62) {
      c.save();
      c.translate(p.dx, p.dy);
      final b = _Brush(c);
      final x = (w * .43).round(),
          y = -(h * math.min(1, .22 + age / .55 * .78)).round();
      for (final dir in [-1, 1]) {
        b.box(dir * x - 1, y - 3, 3, -y + 7, 0x523227);
        b.box(dir * x - 1, y - 3, 1, -y + 6, 0xd59953);
      }
      b.box(-x - 3, y, 2 * x + 7, 4, 0x523227);
      b.box(-x - 3, y, 2 * x + 7, 2, 0xe3ab65);
      c.restore();
    }
    _glow(
      c,
      pos,
      (promoted ? 41 : 25) * pulse + 1,
      _tier < 0 && promoted ? 0x978e64ff : 0x99ffc856,
    );
    _ring(c, p, (w * .39 + t * 17), ((167 * (1 - t)).round() << 24) | tone);
    if (promoted) {
      _atlas.stamp(
        c,
        ('prestige', tone),
        p.translate(0, -h - 21 * t),
        (b) {
          for (final y in const [0, -6]) {
            for (final dir in const [-1, 1]) {
              b.stroke(0, y - 4, dir * 6, y, _ink, 5);
              b.stroke(0, y - 4, dir * 6, y, tone, 3);
              b.stroke(0, y - 5, dir * 6, y - 1, _spark);
            }
          }
        },
        w: 24,
        h: 22,
        foot: 6,
        alpha: pulse,
      );
    }
    // A sweep up the masonry and a burst of individually fading sparks.
    final n = promoted ? 17 : 9;
    for (var i = 0; i < n; i++) {
      final seed = _hash(i, 8);
      final f = (t * 1.5 - seed % 13 * .04).clamp(0.0, 1.0);
      if (f <= 0 || f >= 1) continue;
      final a = math.sin(math.pi * f);
      final x = p.dx + (seed % 73 - 36) * w / 84 * (1 + f * .5);
      final y = p.dy + 6 - f * (h + 12 + seed % 24);
      final r = promoted ? 1.4 + a * 3 : 1 + a;
      _brush.color = Color((a * 255).round() << 24 | tone);
      c.drawRect(
        Rect.fromCenter(center: Offset(x, y), width: r * 2, height: 1.4),
        _brush,
      );
      c.drawRect(
        Rect.fromCenter(center: Offset(x, y), width: 1.4, height: r * 2.8),
        _brush,
      );
    }
  }

  void _chip(Canvas c, double x, double y, int alpha) {
    c.drawRect(
      Rect.fromLTWH(x, y, 5, 4),
      _brush..color = Color(alpha << 24 | 0x3a3440),
    );
    c.drawRect(
      Rect.fromLTWH(x, y, 4, 2),
      _brush..color = Color(alpha << 24 | 0xbca285),
    );
  }

  // Draw the same pieces as rubble, returning in staggered arcs to the
  // visible crack. Keep the repaired building solid and its controls live.
  void _mend(Canvas c, Offset p, _Architecture model, double t) {
    final hit = _breachPoint(p, model);
    final pulse = math.sin(t * math.pi);
    _glow(c, hit, 1 + 20 * pulse, 0x99ffc856);
    for (int i = 0; i < 7; i++) {
      final f = (t * 1.6 - i * .1).clamp(0.0, 1.0);
      if (f <= 0 || f >= 1) continue;
      final start = p.translate(
        (i.isEven ? 1 : -1) * model.width * (.44 - .04 * i),
        4,
      );
      final arc = math.sin(math.pi * f);
      final pos = Offset.lerp(start, hit, f)!;
      _chip(c, pos.dx - 2, pos.dy - 2 - arc * (7 + i), (255 * arc).round());
    }
  }

  void _rubble(Canvas c) {
    for (final stone in _wilds.works.rubble) {
      final p = _project(stone.x, stone.y);
      final t = (_t - stone.born) / 1.3;
      for (int i = 0; i < 11; i++) {
        final seed = _hash(i, stone.x, stone.y);
        final f = (t * 2.1 + seed % 5 * .04).clamp(0.0, 1.0);
        final x = p.dx + (seed % 58 - 29) * f;
        final y =
            p.dy +
            (seed % 17 - 8) * f -
            math.sin(f * math.pi) * (8 + seed % 16);
        final alpha = ((1 - t) * 255).round();
        _chip(c, x, y, alpha);
      }
    }
  }
}
