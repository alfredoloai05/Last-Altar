import 'dart:io';

// Count the union of the lines exercised by each suite. Generated views,
// renderer and platform integration do not count as business logic.
void main() {
  final hits = <String, bool>{};
  String? source;
  for (final line in File('coverage/lcov.info').readAsLinesSync()) {
    if (line.startsWith('SF:')) {
      final file = line.substring(3).replaceAll('\\', '/');
      source = RegExp(r'(^|/)lib/(game|domain)/').hasMatch(file) ? file : null;
    } else if (line.startsWith('DA:') && source != null) {
      final parts = line.substring(3).split(',');
      final key = '$source#${parts.first}';
      hits[key] = hits[key] == true || int.parse(parts[1]) > 0;
    }
  }
  final covered = hits.values.where((v) => v).length;
  if (hits.isEmpty)
    throw StateError('No hay registro de cobertura de dominio.');
  final percent = covered * 100 / hits.length;
  stdout.writeln(
    'Lógica de juego · $covered/${hits.length} · ${percent.toStringAsFixed(2)} %',
  );
  if (percent < 80) exitCode = 1;
}
