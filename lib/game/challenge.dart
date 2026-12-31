part of 'simulation.dart';

/// LA1 is a fresh campaign with the usual starting kit. It carries neither a
/// saved world nor an identity. Mode letters never depend on menu order.
class AltarChallenge {
  const AltarChallenge._(this.seed, this.revision, this.difficulty);
  final int seed, revision;
  final String difficulty;
  static const _modes = {
    'A': 'Aprendiz',
    'H': 'Héroe',
    'P': 'Pesadilla',
    'C': 'Caos',
  };
  factory AltarChallenge.fromRun(RunChronicle run) =>
      AltarChallenge._(run.seed, run.worldRevision, run.difficulty);
  factory AltarChallenge.fromGame(Simulation game) =>
      AltarChallenge._(game.seed, game._worldRevision, game.difficulty);

  // Detect typing mistakes before occupying an empty slot.
  static String _check(String value) {
    var remainder = 0;
    for (final ch in value.codeUnits) {
      remainder = (remainder * 37 + ch) % 97;
    }
    return remainder.toString().padLeft(2, '0');
  }

  String get code {
    final letter = _modes.entries.firstWhere((e) => e.value == difficulty).key;
    final base =
        'LA1-$revision-$letter-${seed.toRadixString(36).toUpperCase()}';
    return '$base-${_check(base)}';
  }

  static AltarChallenge? parse(String input) {
    if (input.length > 64) return null;
    final raw = input.trim().toUpperCase();
    final parts = raw.split('-');
    if (parts.length != 5 || parts.first != 'LA1') return null;
    final mode = _modes[parts[2]];
    final version = int.tryParse(parts[1]);
    final value = int.tryParse(parts[3], radix: 36);
    if (mode == null ||
        version == null ||
        version < 1 ||
        version > World.latest ||
        value == null ||
        value < 0 ||
        value > 0x7fffffff)
      return null;
    final challenge = AltarChallenge._(value, version, mode);
    return challenge.code == raw ? challenge : null;
  }

  Simulation start() =>
      Simulation(seed: seed, difficulty: difficulty, worldRevision: revision)
        ..extra['name'] = 'Aster';
}
