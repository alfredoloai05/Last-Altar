import 'dart:async';
import 'dart:math' as math;
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// Short non-musical noise beds. PCM is generated once per weather type, with
/// a soft seam and fixed seed, independently of simulation time and its RNG.
Uint8List atmospherePcm(String kind) {
  const rate = 16000, seconds = 8, samples = rate * seconds;
  final data = ByteData(44 + samples * 2);
  void text(int pos, String s) {
    for (final u in s.codeUnits) {
      data.setUint8(pos++, u);
    }
  }

  void word(int pos, int n) => data.setUint16(pos, n, Endian.little);
  void dword(int pos, int n) => data.setUint32(pos, n, Endian.little);
  text(0, 'RIFF');
  dword(4, 36 + 2 * samples);
  text(8, 'WAVEfmt ');
  dword(16, 16);
  word(20, 1);
  word(22, 1);
  dword(24, rate);
  dword(28, rate * 2);
  word(32, 2);
  word(34, 16);
  text(36, 'data');
  dword(40, 2 * samples);
  final rng = math.Random(914);
  final rain = kind == 'rain' || kind == 'storm';
  double wind = 0, drop = 0, bass = 0, air = 0;
  for (int i = 0; i < samples; i++) {
    final t = i / rate;
    final n = rng.nextDouble() * 2 - 1;
    air += .35 * (n - air);
    wind += .048 * (air - wind);
    bass += .024 * (wind - bass);
    drop = rain && rng.nextDouble() < .003 ? 1 : drop * .979;
    final gust =
        .42 +
        .19 * math.sin(t * math.pi / 2) +
        .09 * math.cos(t * math.pi * 1.25);
    final thunder = kind == 'storm' && t > 2.0
        ? math.min(1.0, (t - 2) * 12) * math.exp(-.98 * (t - 2))
        : 0;
    final level = math.min(1.0, math.min(i, samples - 1 - i) / 540);
    final wave =
        wind * gust +
        (rain ? (.12 + drop * .36) * air : 0) +
        bass * thunder * 3;
    data.setInt16(
      44 + i * 2,
      (wave * level * 30000).round().clamp(-32767, 32767),
      Endian.little,
    );
  }
  return data.buffer.asUint8List();
}

class _Loop {
  AudioPlayer? player;
  String? track;
  double volume = 0;
  Future<void> _order = Future.value();
  bool disposed = false;
  void set(String? name, double level, Source Function(String) source) {
    if (disposed || name == track && volume == level) return;
    final changed = name != track;
    track = name;
    volume = level;
    _order = _order
        .then((_) async {
          if (disposed || name != track) return;
          if (name == null) {
            await player?.stop();
            return;
          }
          final p = player ??= AudioPlayer();
          if (changed) {
            await p.setReleaseMode(ReleaseMode.loop);
            if (disposed || name != track) return;
            await p.play(source(name), volume: volume);
          } else {
            await p.setVolume(volume);
          }
        })
        .catchError((Object e) {
          if (name == track) track = null;
          debugPrint('Pista no disponible · $e');
        });
  }

  Future<void> close() async {
    disposed = true;
    await _order;
    await player?.dispose();
  }
}

class Soundscape {
  final _music = _Loop(), _air = _Loop();
  final _cache = <String, Uint8List>{};
  final _voices = <AudioPlayer>[];
  bool disposed = false, _enabled = false;
  int _voice = 0;
  double _volume = 1;
  static String weaponSound(Object? weapon) => switch (weapon) {
    'Martillo' => 'build',
    'Arco' => 'bolt',
    'Bastón' => 'frost',
    'Hoja corrupta' => 'rift',
    'Poder divino' => 'flame',
    _ => 'cut',
  };
  void mix({
    required String? music,
    required String? weather,
    required bool effects,
    required double musicLevel,
    required double airLevel,
    required double effectsLevel,
  }) {
    if (disposed) return;
    _music.set(music, .47 * musicLevel, (s) => AssetSource('audio/$s.mp3'));
    _air.set(
      weather,
      .52 * airLevel,
      (s) => BytesSource(
        _cache.putIfAbsent(s, () => atmospherePcm(s)),
        mimeType: 'audio/wav',
      ),
    );
    final shouldPlay = effects && effectsLevel > 0;
    if (!shouldPlay && _enabled) {
      for (final voice in _voices) {
        unawaited(
          voice.stop().catchError((Object e) {
            debugPrint('Pausa de audio · $e');
          }),
        );
      }
    }
    _enabled = shouldPlay;
    _volume = effectsLevel;
  }

  Future<void> play(String event) async {
    if (!_enabled || disposed) return;
    try {
      final index = _voice++ % 3;
      if (index >= _voices.length) _voices.add(AudioPlayer());
      final p = _voices[index];
      final gain = switch (event) {
        'sip' || 'rift' => .29,
        'frost' || 'flame' => .40,
        _ => .55,
      };
      await p.play(AssetSource('audio/$event.wav'), volume: gain * _volume);
      if (!_enabled && !disposed) await p.stop();
    } catch (e) {
      debugPrint('Efecto no disponible · $e');
    }
  }

  Future<void> close() async {
    disposed = true;
    await Future.wait([
      _music.close(),
      _air.close(),
      for (final p in _voices) p.dispose(),
    ]);
    _cache.clear();
  }
}
