import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/data/sound.dart';

void main() {
  test(
    'El ruido ambiental local es PCM mono y sus dos extremos son silenciosos',
    () {
      final kinds = <int>{};
      for (final kind in ['rain', 'storm', 'breeze']) {
        final bytes = atmospherePcm(kind);
        final wav = ByteData.sublistView(bytes);
        expect(String.fromCharCodes(bytes.take(4)), 'RIFF');
        expect(wav.getUint32(4, Endian.little), bytes.length - 8);
        expect(wav.getUint16(22, Endian.little), 1);
        expect(wav.getUint32(24, Endian.little), 16000);
        expect(wav.getUint32(40, Endian.little), bytes.length - 44);
        expect(wav.getInt16(44, Endian.little), 0);
        expect(wav.getInt16(bytes.length - 2, Endian.little), 0);
        kinds.add(Object.hashAll(bytes));
      }
      expect(kinds.length, 3);
      expect(
        [
          'Espada',
          'Arco',
          'Martillo',
        ].map(Soundscape.weaponSound).toSet().length,
        3,
      );
    },
  );
}
