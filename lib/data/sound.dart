import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

class Soundscape {
  AudioPlayer? _music, _effects;
  String? current;
  bool disposed = false, enabled = true;
  Future<void> _order = Future.value();
  void theme(String? name) {
    if (name == current || disposed) return;
    current = name;
    _order = _order
        .then((_) async {
          if (disposed || name != current) return;
          final player = _music;
          if (name == null) {
            await player?.pause();
            return;
          }
          final p = _music ??= AudioPlayer();
          await p.setReleaseMode(ReleaseMode.loop);
          await p.play(AssetSource('audio/$name.mp3'), volume: .47);
        })
        .catchError((Object e) {
          debugPrint('Música no disponible · $e');
        });
  }

  Future<void> play(String event) async {
    if (!enabled || disposed) return;
    try {
      await (_effects ??= AudioPlayer()).play(
        AssetSource('audio/$event.wav'),
        volume: switch (event) {
          'sip' || 'rift' => .29,
          'frost' || 'flame' => .40,
          _ => .55,
        },
      );
    } catch (e) {
      debugPrint('Efecto no disponible · $e');
    }
  }

  Future<void> close() async {
    disposed = true;
    await _order;
    await _music?.dispose();
    await _effects?.dispose();
  }
}
