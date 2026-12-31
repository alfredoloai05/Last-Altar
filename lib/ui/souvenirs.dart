import 'dart:async';
import 'dart:ui' as ui;
import 'package:material_ui/material_ui.dart' hide Simulation;
import '../data/souvenirs.dart';
import '../render/scene.dart';
import 'hud_kit.dart';

class SavePicture extends StatefulWidget {
  const SavePicture(this.target, {this.portrait = false, super.key});
  final GlobalKey target;
  final bool portrait;
  @override
  State<SavePicture> createState() => _SavePictureState();
}

class _SavePictureState extends State<SavePicture> {
  bool busy = false;
  Future<void> _save() async {
    if (busy) return;
    setState(() => busy = true);
    String message;
    try {
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
      final saved = await Souvenirs.export(
        widget.target,
        portrait: widget.portrait,
      );
      message = saved ? 'Imagen guardada.' : 'Guardado cancelado.';
    } catch (_) {
      message = 'No se pudo exportar. Revisa el espacio y vuelve a intentarlo.';
    }
    if (mounted) {
      setState(() => busy = false);
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text(message), duration: const Duration(seconds: 2)),
      );
    }
  }

  @override
  Widget build(BuildContext context) => HudAction(
    busy ? 'Guardando…' : 'Guardar PNG',
    Icons.save_alt,
    busy ? null : _save,
    emphasis: true,
  );
}

/// The pause menu owns time. Camera gestures change only a temporary focus.
class PhotoControls extends StatefulWidget {
  const PhotoControls(this.scene, this.target, this.close, {super.key});
  final AltarScene scene;
  final GlobalKey target;
  final VoidCallback close;
  @override
  State<PhotoControls> createState() => _PhotoControlsState();
}

class _PhotoControlsState extends State<PhotoControls> {
  bool controls = true;
  double zoom = 1;
  Offset anchor = Offset.zero;
  @override
  Widget build(BuildContext context) {
    final scene = widget.scene;
    return Stack(
      fit: StackFit.expand,
      children: [
        GestureDetector(
          key: const ValueKey('photo-pan'),
          behavior: HitTestBehavior.opaque,
          onTap: () => setState(() => controls = !controls),
          onScaleStart: (e) {
            anchor = scene.worldPoint(e.localFocalPoint);
            zoom = scene.zoom;
          },
          onScaleUpdate: (e) =>
              scene.panPhoto(anchor, e.localFocalPoint, zoom * e.scale),
        ),
        if (controls)
          SafeArea(
            minimum: const EdgeInsets.all(10),
            child: Column(
              children: [
                Row(
                  children: [
                    Flexible(
                      child: HudAction(
                        'Volver a pausa',
                        Icons.arrow_back,
                        widget.close,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: HudAction(
                        'Altar',
                        Icons.temple_buddhist,
                        () => scene.framePhoto(Offset.zero, 1.3),
                      ),
                    ),
                    Flexible(
                      child: HudAction(
                        'Héroe',
                        Icons.person_outline,
                        () => scene.framePhoto(
                          Offset(scene.sim.x, scene.sim.y),
                          1.2,
                        ),
                      ),
                    ),
                    Flexible(child: SavePicture(widget.target)),
                  ],
                ),
                const Spacer(),
                const IgnorePointer(
                  child: HudTablet(
                    Text(
                      'Arrastra para encuadrar  ·  Pellizca para ampliar  ·  Toca para ocultar o mostrar',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: hudCream),
                    ),
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

Future<void> showMoments(BuildContext context, LastMoments moments) async {
  if (!moments.available) return;
  await showDialog<void>(context: context, builder: (_) => _Playback(moments));
}

class _Playback extends StatefulWidget {
  const _Playback(this.moments);
  final LastMoments moments;
  @override
  State<_Playback> createState() => _PlaybackState();
}

class _PlaybackState extends State<_Playback> {
  late final List<ui.Image> frames = widget.moments.snapshot();
  int at = 0;
  Timer? timer;
  void play() {
    if (at == frames.length - 1) at = 0;
    timer = Timer.periodic(LastMoments.period, (t) {
      if (!mounted) return;
      setState(() {
        at++;
        if (at == frames.length - 1) {
          t.cancel();
          timer = null;
        }
      });
    });
  }

  @override
  void initState() {
    super.initState();
    play();
  }

  @override
  void dispose() {
    timer?.cancel();
    for (final frame in frames) {
      frame.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xf9050c18),
    child: SafeArea(
      minimum: const EdgeInsets.all(8),
      child: Column(
        children: [
          Expanded(
            child: RawImage(
              image: frames[at],
              fit: BoxFit.contain,
              filterQuality: FilterQuality.low,
            ),
          ),
          Row(
            children: [
              HudAction(
                timer == null ? 'Reproducir' : 'Detener',
                timer == null ? Icons.play_arrow : Icons.pause,
                () => setState(() {
                  if (timer == null) {
                    play();
                  } else {
                    timer!.cancel();
                    timer = null;
                  }
                }),
                tooltip: true,
              ),
              Expanded(
                child: Slider(
                  value: at.toDouble(),
                  max: (frames.length - 1).toDouble(),
                  divisions: frames.length - 1,
                  activeColor: hudGold,
                  onChanged: (v) => setState(() {
                    timer?.cancel();
                    timer = null;
                    at = v.round();
                  }),
                ),
              ),
              Text(
                '${((at + 1) * .25).toStringAsFixed(2)} s',
                style: hudLetter(14),
              ),
              HudAction(
                'Cerrar repetición',
                Icons.close,
                () => Navigator.of(context).pop(),
                tooltip: true,
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
