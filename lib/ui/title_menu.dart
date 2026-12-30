import 'dart:math' as math;
import 'package:material_ui/material_ui.dart' hide Simulation;
import '../data/archive.dart';
import '../game/simulation.dart';
import 'kit.dart';
import 'relics.dart';

part 'eclipse.dart';

const _ivory = Color(0xfffff5da);
const _violet = Color(0xffe9baff);
const _shade = [
  Shadow(color: Color(0xff03071c), offset: Offset(0, 1), blurRadius: 4),
];

class Horizon extends StatelessWidget {
  const Horizon(this.data, {super.key, this.animate = true});
  final Data? data;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final int affinity = data?['affinity'] ?? 0;
    return ExcludeSemantics(
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Both layers share the coordinates of the original illustration so
          // the embers stay on the altar as phones and tablets crop the art.
          FittedBox(
            fit: BoxFit.cover,
            alignment: const Alignment(-.30, .25),
            clipBehavior: Clip.hardEdge,
            child: SizedBox(
              width: 1847,
              height: 851,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset('assets/eclipse.webp', fit: BoxFit.fill),
                  if (data?['night'] == true)
                    const ColoredBox(color: Color(0x24071846)),
                  if (affinity != 0)
                    ColoredBox(
                      color: (affinity > 0 ? gold : const Color(0xff7929c9))
                          .withValues(
                            alpha: .12 * affinity.abs().clamp(0, 100) / 100,
                          ),
                    ),
                  if (animate && !MediaQuery.disableAnimationsOf(context))
                    const RepaintBoundary(child: _Embers()),
                ],
              ),
            ),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Color(0x0004091e),
                  Color(0x4404091e),
                  Color(0x6604091e),
                ],
                stops: [.48, .65, 1],
              ),
            ),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x00030c1b),
                  Color(0x15030c1b),
                  Color(0xc903091a),
                ],
                stops: [0, .8, 1],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Embers extends StatefulWidget {
  const _Embers();
  @override
  State<_Embers> createState() => _EmbersState();
}

class _EmbersState extends State<_Embers> with SingleTickerProviderStateMixin {
  late final phase = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 8),
  )..repeat();
  @override
  void dispose() {
    phase.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(painter: _Light(phase));
}

class TitleMenu extends StatelessWidget {
  const TitleMenu(
    this.archive,
    this.open,
    this.resume, {
    super.key,
    this.animate = true,
  });
  final bool animate;
  final Archive archive;
  final ValueChanged<String> open;
  final ValueChanged<int> resume;

  static int? newest(Archive archive) {
    int savedAt(Data data) => data['extra']?['savedAt'] ?? data['savedAt'] ?? 0;
    int? latest;
    for (final entry in archive.slots.entries) {
      if (latest == null ||
          savedAt(entry.value) > savedAt(archive.slots[latest]!)) {
        latest = entry.key;
      }
    }
    return latest;
  }

  @override
  Widget build(BuildContext context) {
    final latest = newest(archive);
    final save = archive.slots[latest];
    final screenWidth = MediaQuery.sizeOf(context).width;
    return SafeArea(
      minimum: EdgeInsets.only(
        left: screenWidth * .03,
        right: screenWidth * .045,
        bottom: 12,
      ),
      child: LayoutBuilder(
        builder: (_, box) {
          final compact = box.maxHeight < 345;
          final width = math
              .min(380.0, math.max(224.0, screenWidth * .346))
              .clamp(0.0, box.maxWidth * .5);
          return Stack(
            children: [
              Align(
                alignment: Alignment.bottomLeft,
                child: SizedBox(
                  width: math.min(box.maxWidth * .34, compact ? 146 : 171),
                  child: const FittedBox(
                    alignment: Alignment.centerLeft,
                    fit: BoxFit.scaleDown,
                    child: _Studio(),
                  ),
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: SizedBox(
                  width: width,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(child: _Title(width, animate)),
                      SizedBox(height: compact ? 10 : 20),
                      _PlayButton(
                        save: save,
                        width: compact ? width - 4 : width * .75 + 27,
                        compact: compact,
                        action: latest == null
                            ? () => open('slots')
                            : () => resume(latest),
                      ),
                      SizedBox(height: compact ? 4 : 8),
                      if (latest != null)
                        _Link(
                          'library',
                          'Campañas',
                          () => open('slots'),
                          compact,
                        ),
                      _Link('trophy', 'Legado', () => open('stats'), compact),
                      _Link('gear', 'Ajustes', () => open('options'), compact),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Studio extends StatelessWidget {
  const _Studio();
  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Un juego de Vencodex',
    excludeSemantics: true,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Official mark from https://vencodex.com/vencodex-logo.png
        DecoratedBox(
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: Color(0xe6041024),
            boxShadow: [BoxShadow(color: Color(0x99050924), blurRadius: 7)],
          ),
          child: Image.asset(
            'assets/vencodex.webp',
            width: 45,
            height: 45,
            filterQuality: FilterQuality.high,
          ),
        ),
        const SizedBox(width: 8),
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'UN JUEGO DE',
              style: TextStyle(
                fontSize: 9,
                letterSpacing: 2.0,
                height: 1.25,
                fontWeight: FontWeight.w600,
                color: gold,
                shadows: _shade,
              ),
            ),
            SizedBox(height: 2),
            Text(
              'VENCODEX',
              style: TextStyle(
                fontSize: 16,
                letterSpacing: 1.7,
                height: 1.1,
                color: Colors.white,
                fontWeight: FontWeight.w700,
                shadows: _shade,
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class _Title extends StatelessWidget {
  const _Title(this.width, this.animate);
  final bool animate;
  final double width;

  Widget _wordmark(BuildContext context) {
    final logo = Image.asset(
      'assets/title.webp',
      width: width,
      fit: BoxFit.contain,
      semanticLabel: 'Last Altar',
      filterQuality: FilterQuality.high,
    );
    return animate && !MediaQuery.disableAnimationsOf(context)
        ? RepaintBoundary(child: _Gleam(logo))
        : logo;
  }

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: SizedBox(
      width: width,
      height: width * .285 + 17,
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          _wordmark(context),
          Positioned(
            top: width * .285,
            bottom: 0,
            child: SizedBox(
              width: width * .98,
              child: const FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _Diamond(gold),
                    SizedBox(width: 10),
                    Text(
                      'EL ALTAR NO DEBE CAER',
                      style: TextStyle(
                        color: Color(0xffffd994),
                        fontSize: 12,
                        letterSpacing: 2.1,
                        fontWeight: FontWeight.w700,
                        shadows: _shade,
                      ),
                    ),
                    SizedBox(width: 9),
                    _Diamond(gold),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _Diamond extends StatelessWidget {
  const _Diamond(this.color);
  final Color color;
  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: math.pi / 4,
    child: SizedBox.square(dimension: 5, child: ColoredBox(color: color)),
  );
}

class _PlayButton extends StatelessWidget {
  const _PlayButton({
    required this.save,
    required this.width,
    required this.compact,
    required this.action,
  });
  final Data? save;
  final double width;
  final bool compact;
  final VoidCallback action;

  @override
  Widget build(BuildContext context) {
    final data = save;
    final shape = BeveledRectangleBorder(
      borderRadius: BorderRadius.circular(14),
    );
    return Semantics(
      button: true,
      child: Container(
        height: compact ? 54 : 60,
        width: width,
        decoration: ShapeDecoration(
          shape: shape,
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xffffdda3), Color(0xffb880dd), Color(0xffedbd9f)],
          ),
          shadows: const [BoxShadow(color: Color(0x40ad69eb), blurRadius: 12)],
        ),
        padding: const EdgeInsets.all(1.4),
        child: Material(
          color: Colors.transparent,
          shape: shape,
          clipBehavior: Clip.antiAlias,
          child: Ink(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xff59327f),
                  Color(0xff361e51),
                  Color(0xff211239),
                ],
              ),
            ),
            child: InkWell(
              onTap: action,
              customBorder: shape,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 5,
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [_Diamond(_violet), _Diamond(_violet)],
                    ),
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Flexible(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                data == null ? 'Nueva campaña' : 'Continuar',
                                style: book(
                                  compact ? 22 : 24,
                                  _ivory,
                                ).copyWith(letterSpacing: .4, shadows: _shade),
                              ),
                            ),
                          ),
                        ),
                        if (data != null) ...[
                          const SizedBox(height: 2),
                          SizedBox(height: 15, child: _Summary(data)),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary(this.save);
  final Data save;
  @override
  Widget build(BuildContext context) {
    final when = save['night'] == true ? 'Noche' : 'Día';
    final name = save['extra']?['name'] ?? 'Guardián';
    final progress =
        'Nv. ${save['level']} · $when ${save['day']} · ${save['difficulty']}';
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: DefaultTextStyle.merge(
        style: const TextStyle(
          fontSize: 11.5,
          height: 1.1,
          fontWeight: FontWeight.w500,
          color: Color(0xffe4dbf4),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.textScalerOf(context).scale(60),
              ),
              child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
            Text(' · $progress'),
          ],
        ),
      ),
    );
  }
}

class _Link extends StatelessWidget {
  const _Link(this.icon, this.label, this.action, this.compact);
  final String icon, label;
  final VoidCallback action;
  final bool compact;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: action,
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          width: 200,
          height: compact ? 44 : 48,
          child: Center(
            child: SizedBox(
              width: 130,
              child: Row(
                children: [
                  Sigil(icon, size: 28),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          label,
                          style: book(
                            21,
                            _ivory,
                          ).copyWith(shadows: _shade, letterSpacing: .4),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Sweep a narrow reflection over just the painted, opaque parts of the title.
class _Gleam extends StatefulWidget {
  const _Gleam(this.child);
  final Widget child;
  @override
  State<_Gleam> createState() => _GleamState();
}

class _GleamState extends State<_Gleam> with SingleTickerProviderStateMixin {
  late final clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 8),
  )..repeat();

  @override
  void dispose() {
    clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: clock,
    child: widget.child,
    builder: (_, child) {
      final t = (clock.value - .24) / .18;
      if (t < 0 || t >= 1) return child!;
      final x = t * 2.8 - 1.4;
      return ShaderMask(
        blendMode: BlendMode.srcATop,
        shaderCallback: (bounds) => LinearGradient(
          begin: Alignment(x - .25, -.28),
          end: Alignment(x + .25, .28),
          colors: const [
            Color(0x00fff3ab),
            Color(0x44ffdd81),
            Color(0xaffffff5),
            Color(0x34ffde7a),
            Color(0x00ffdc74),
          ],
          stops: const [0, .36, .51, .56, 1],
        ).createShader(bounds),
        child: child,
      );
    },
  );
}
