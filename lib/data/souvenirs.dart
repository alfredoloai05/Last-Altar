import 'dart:async';
import 'dart:collection';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Captures a single boundary, never the OS, the HUD or other overlays.
class Souvenirs {
  static const channel = MethodChannel('club.lastaltar/keepsakes');
  static Future<Uint8List> png(GlobalKey key, {double? ratio}) async {
    final boundary = key.currentContext?.findRenderObject();
    if (boundary is! RenderRepaintBoundary ||
        !boundary.attached ||
        boundary.size.isEmpty)
      throw StateError('Vista cerrada.');
    final image = await boundary.toImage(
      pixelRatio: ratio ?? (1920 / boundary.size.width).clamp(1.0, 3.0),
    );
    try {
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      if (bytes == null) throw StateError('PNG no disponible.');
      return bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes);
    } finally {
      image.dispose();
    }
  }

  static Future<bool> export(GlobalKey key, {bool portrait = false}) async {
    final bytes = await png(key, ratio: portrait ? 3 : null);
    if (key.currentContext == null) return false;
    return await channel.invokeMethod<bool>('savePng', {
          'bytes': bytes,
          'portrait': portrait,
        }) ??
        false;
  }
}

/// Short local replay. One frame request at a time, at most 24 small frames.
/// The buffer lives only for the current campaign, outside of saves and PNGs.
class LastMoments {
  static const period = Duration(milliseconds: 250);
  static const limit = 24;
  final _frames = ListQueue<ui.Image>();
  int _epoch = 0;
  bool _pending = false;
  double _seconds = 0;
  bool get available => _frames.length > 1;
  List<ui.Image> snapshot() => [for (final image in _frames) image.clone()];
  void clear() {
    _epoch++;
    _seconds = 0;
    while (_frames.isNotEmpty) {
      _frames.removeFirst().dispose();
    }
  }

  void sample(GlobalKey key, double dt) {
    _seconds += dt;
    if (_pending || _seconds < .25) return;
    _seconds = 0;
    final boundary = key.currentContext?.findRenderObject();
    if (boundary is! RenderRepaintBoundary ||
        !boundary.attached ||
        !boundary.hasSize ||
        boundary.size.isEmpty)
      return;
    _pending = true;
    final epoch = _epoch;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      try {
        if (epoch != _epoch || !boundary.attached || boundary.size.isEmpty)
          return;
        final image = boundary.toImageSync(
          pixelRatio: 416 / boundary.size.longestSide,
        );
        if (_frames.length >= limit) _frames.removeFirst().dispose();
        _frames.addLast(image);
      } catch (e) {
        // Backgrounding can invalidate a pending raster read. Never interrupt a run.
        debugPrint('Fotograma omitido · $e');
      } finally {
        _pending = false;
      }
    });
  }
}
