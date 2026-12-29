part of 'scene.dart';

// All sheets have a natural, celestial and abyssal row. The divisions and
// pivots are in half-size texture pixels. A wing or an extended stride can
// occupy more space than an idle pose, so equal-width crops would cut them.
enum _Familiar {
  wolf(.27, [0, 158, 341, 500, 648, 810], [86, 251, 419, 579, 729], [
    141,
    141,
    141,
    139,
    141,
  ]),
  lion(.32, [2, 165, 344, 487, 637, 810], [91, 261, 416, 566, 720], [
    139,
    140,
    137,
    137,
    139,
  ]),
  cerberus(.33, [0, 154, 340, 497, 654, 810], [75, 248, 410, 575, 729], [
    145,
    144,
    142,
    142,
    142,
  ]),
  eagle(.32, [14, 153, 309, 497, 646, 810], [88, 237, 408, 576, 742], [
    109,
    108,
    101,
    100,
    107,
  ]),
  phoenix(.35, [0, 150, 318, 492, 652, 810], [82, 249, 411, 577, 748], [
    79,
    80,
    78,
    79,
    84,
  ]),
  horse(.44, [0, 157, 341, 496, 647, 810], [86, 253, 423, 577, 737], [
    64,
    71,
    67,
    59,
    65,
  ]);

  const _Familiar(this.scale, this.edges, this.pivotX, this.pivotY);
  final double scale;
  final List<int> edges, pivotX, pivotY;
  String get asset => '$name.webp';
  bool get flying => this == eagle || this == phoenix;
  static const species = {
    'wolf': wolf,
    'lion': lion,
    'cerberus': cerberus,
    'eagle': eagle,
    'phoenix': phoenix,
    'horse': horse,
  };

  // Pin the rider to the saddle even in the airborne phase of the gallop.
  static const seats = [-31.0, -31.0, -29.0, -33.0, -32.0];

  Rect crop(int row, int pose) {
    final top = const [0.0, 160.0, 320.0][row];
    final bottom = const [157.0, 318.0, 486.0][row];
    return Rect.fromLTRB(
      edges[pose].toDouble(),
      top,
      edges[pose + 1].toDouble(),
      bottom,
    );
  }

  Rect placement(int row, int pose) {
    final src = crop(row, pose);
    final dy = switch (this) {
      horse => seats[pose],
      eagle || phoenix => 0.0,
      _ => 2.0,
    };
    final shift = switch (this) {
      horse => const [0, 163, 325][row],
      cerberus => const [0, 160, 321][row],
      wolf || lion => const [0, 158, 318][row],
      _ => row * 162,
    };
    return Rect.fromLTWH(
      (src.left - pivotX[pose]) * scale,
      (src.top - pivotY[pose] - shift) * scale + dy,
      src.width * scale,
      src.height * scale,
    );
  }
}

// Match the elemental threshold in companion combat. Extra sparks appear
// at the third stage of either path.
int _bondRow(int affinity) => affinity >= 50
    ? 1
    : affinity <= -50
    ? 2
    : 0;

// World travel drives the feet. A short hold bridges the simulation's 30 Hz
// ticks on faster displays. Teleports and new rooms reset the stride.
class _Gait {
  double? x, y;
  double _distance = 0, _changed = -1;
  bool? _interior;
  Offset _offset = Offset.zero;
  double _lastSlide = -1;
  Offset slide(Offset target, double now) {
    final dt = now - _lastSlide;
    _lastSlide = now;
    _offset = Offset.lerp(_offset, target, (dt * 12).clamp(0.0, 1.0))!;
    return _offset;
  }

  int sample(double now, double px, double py, bool interior) {
    final dx = px - (x ?? px), dy = py - (y ?? py);
    final changedRoom = _interior != interior;
    final distance = math.sqrt(dx * dx + dy * dy);
    x = px;
    y = py;
    if (changedRoom || distance > 2 || now - _changed > .16) {
      _distance = 0;
      _changed = -1;
    }
    _interior = interior;
    if (!changedRoom && distance > .0001 && distance <= 2) {
      _changed = now;
      _distance = (_distance + distance) % 2;
    }
    if (now - _changed > .085) return 0;
    return const [4, 1, 2, 3][(_distance * 2).floor()];
  }
}

class _FamiliarPortrait extends StatefulWidget {
  final _Familiar animal;
  final int row;
  const _FamiliarPortrait(this.animal, this.row);
  @override
  State<_FamiliarPortrait> createState() => _FamiliarPortraitState();
}

class _FamiliarPortraitState extends State<_FamiliarPortrait> {
  // The bestiary can be opened before a campaign has ever been loaded.
  late Future<ui.Image> sheet = Flame.images.load(widget.animal.asset);
  @override
  void didUpdateWidget(_FamiliarPortrait oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animal != widget.animal)
      sheet = Flame.images.load(widget.animal.asset);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<ui.Image>(
    future: sheet,
    builder: (context, data) {
      if (data.connectionState != ConnectionState.done || !data.hasData)
        return const SizedBox.expand();
      return CustomPaint(
        painter: _AnimalIcon(data.requireData, widget.animal, widget.row),
        child: const SizedBox.expand(),
      );
    },
  );
}

class _AnimalIcon extends CustomPainter {
  final ui.Image image;
  final _Familiar animal;
  final int row;
  const _AnimalIcon(this.image, this.animal, this.row);
  @override
  void paint(Canvas c, Size size) {
    final source = animal.crop(row, 0);
    final fit = math.min(
      size.width / source.width,
      size.height / source.height,
    );
    c.drawImageRect(
      image,
      source,
      Rect.fromCenter(
        center: size.center(Offset.zero),
        width: source.width * fit,
        height: source.height * fit,
      ),
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  @override
  bool shouldRepaint(_AnimalIcon old) =>
      image != old.image || animal != old.animal || row != old.row;
}

extension _Pack on AltarScene {
  void _stampAnimal(
    Canvas c,
    _Familiar animal,
    int row,
    int pose,
    Offset p,
    bool mirror,
  ) {
    if (_landscapes == null) return;
    _atlas.stamp(
      c,
      (animal, row, pose),
      p,
      (b) {
        b.c.scale(2);
        b.c.drawImageRect(
          images.fromCache(animal.asset),
          animal.crop(row, pose),
          animal.placement(row, pose),
          Paint()
            ..isAntiAlias = false
            ..filterQuality = FilterQuality.medium,
        );
      },
      w: 184,
      h: animal.flying ? 166 : 150,
      foot: animal.flying ? 74 : 20,
      mirror: mirror,
      scale: .5,
    );
  }

  // After recruiting or teleporting, several allies can occupy the same
  // tile. Only separate their artwork, never their targets or combat range.
  Offset _spread(Offset p, _Gait gait, bool fighting) {
    final slots = [
      Offset.zero,
      if (p.dy.abs() > p.dx.abs()) Offset(0, p.dy < 0 ? -32 : 32),
      Offset(p.dx > 0 ? 38 : -38, 0),
      Offset(p.dx > 0 ? -38 : 38, 0),
      const Offset(0, 32),
      const Offset(0, -32),
    ];
    bool free(Offset point) {
      if (point.dx.abs() < (sim.mounted ? 36 : 30) && point.dy.abs() < 25)
        return false;
      return !_presentPets.any(
        (other) =>
            (other.dx - point.dx).abs() < 34 &&
            (other.dy - point.dy).abs() < 26,
      );
    }

    final target = fighting
        ? Offset.zero
        : slots.firstWhere((d) => free(p + d), orElse: () => Offset.zero);
    final point = p + gait.slide(target, _t);
    _presentPets.add(p + target);
    return point;
  }

  void _companion(Canvas c, Unit u, Offset p, _Familiar animal) {
    final row = u.friendly ? _bondRow(sim.affinity) : 0;
    final gait = _strides[u] ??= _Gait();
    final wave = _t * 4 + animal.index;
    const wings = [0, 1, 2, 3, 4, 3, 2, 1];
    var pose = animal.flying
        ? wings[((_t * (u.slow > 0 ? 8 : 15)).floor() + animal.index * 3) % 8]
        : gait.sample(_t, u.x, u.y, sim.inDungeon);
    var mirror = u.dirX < u.dirY;
    double pounce = 0;
    if (u.friendly && u.cd > (animal == _Familiar.wolf ? .4 : .76)) {
      for (final s in sim.shots.reversed) {
        if (s.x != u.x ||
            s.y != u.y ||
            s.total <= 0 ||
            s.type == 'heal' ||
            s.type == 'warn')
          continue;
        mirror = s.tx - s.x < s.ty - s.y;
        final t = (1 - s.life / s.total).clamp(0.0, 1.0);
        pounce = math.sin(t * math.pi);
        if (!animal.flying)
          pose = t < .25
              ? 4
              : t < .68
              ? 1
              : 3;
        break;
      }
    }
    final foot = u.friendly ? _spread(p, gait, u.cd > 0) : p;
    final center = foot.translate(
      (mirror ? -5 : 5) * pounce,
      animal.flying ? -33 + math.sin(wave) * 2.4 + 5 * pounce : -4 * pounce,
    );
    final height = switch (animal) {
      _Familiar.lion => 47.0,
      _Familiar.cerberus => 52.0,
      _ => 40.0,
    };
    final phoenix = animal == _Familiar.phoenix;
    _layers.add((
      depth: foot.dy + (animal.flying ? 24 : 0),
      paint: () {
        _shadow(c, foot, animal.flying ? 21 : height * .83);
        _ring(
          c,
          foot,
          animal.flying ? 12 : 16,
          u.poison > 0
              ? 0xffa3ec53
              : u.slow > 0
              ? 0xff70efff
              : u.friendly
              ? 0xff77ffdb
              : 0xffed5e60,
        );
        if (phoenix || row != 0) {
          final focus = animal.flying ? center : center.translate(0, -16);
          _glow(
            c,
            focus,
            25 + math.sin(wave) * 2,
            row == 2
                ? 0x889b37ff
                : row == 1
                ? 0x78ffda67
                : 0x99ff7420,
          );
          if (_particles && (phoenix || sim.affinity.abs() >= 75)) {
            _embers(
              c,
              focus.translate(mirror ? 14 : -14, 6),
              row == 2
                  ? 0xe58aff
                  : row == 1
                  ? 0xffe885
                  : 0xff8f37,
              phoenix ? 4 : 2,
            );
          }
        }
        _stampAnimal(c, animal, row, pose, center, mirror);
        if (u.hp < u.maxHp)
          _health(
            c,
            center.translate(0, -height),
            u.hp / u.maxHp,
            24,
            u.friendly ? 0xff62dfc0 : 0xfff56050,
          );
      },
    ));
  }
}
