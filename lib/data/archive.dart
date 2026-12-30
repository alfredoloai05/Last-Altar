import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import '../game/simulation.dart';

class _Database extends GeneratedDatabase {
  _Database(super.executor);
  @override
  int get schemaVersion => 1;
  @override
  Iterable<TableInfo<Table, Object?>> get allTables => const [];
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => const [];
}

class Archive {
  Archive(this.dir)
    : db = _Database(NativeDatabase(File('${dir.path}/altar.db')));
  final Directory dir;
  final _Database db;
  Future<void> _queue = Future.value();
  final slots = <int, Data>{};
  Data settings = {}, history = {};
  static const _keys = ['known', 'used', 'structures'];
  static const _fields = [
    'kills',
    'bosses',
    'deaths',
    'built',
    'loot',
    'elapsed',
  ];
  Future<void> open() async {
    await dir.create(recursive: true);
    await db.customStatement(
      'CREATE TABLE IF NOT EXISTS records (id TEXT PRIMARY KEY, value TEXT NOT NULL)',
    );
    await db.customStatement(
      'CREATE TABLE IF NOT EXISTS ended (id TEXT PRIMARY KEY)',
    );
    // Keep the old tombstones intact. Campaigns lost before this release
    // have totals, but no reliable per-run narrative to reconstruct.
    await db.customStatement(
      'CREATE TABLE IF NOT EXISTS chronicles (id TEXT PRIMARY KEY, entry TEXT NOT NULL)',
    );
    for (final row in await db.customSelect('SELECT * FROM records').get()) {
      final id = row.read<String>('id');
      final data = jsonDecode(row.read<String>('value')) as Data;
      if (id == 'history') {
        history = data;
      } else if (id == 'settings') {
        settings = data;
      } else {
        slots[int.parse(id)] = data;
      }
    }
    await _clean();
  }

  // A stable queue ensures that an older autosave cannot overtake a defeat.
  Future<void> _submit(Future<void> Function() task) {
    final next = _queue.then((_) => task());
    _queue = next.catchError((Object _) {});
    return next;
  }

  Future<void> _put(String id, Data value) => db.customStatement(
    'INSERT OR REPLACE INTO records VALUES (?,?)',
    [id, jsonEncode(value)],
  );

  /// Read on demand, newest first. A long history never slows down startup.
  Future<List<RunChronicle>> chronicles({
    int offset = 0,
    int limit = 20,
  }) async {
    RangeError.checkNotNegative(offset);
    RangeError.checkValueInInterval(limit, 1, 100);
    await _queue;
    final rows = await db
        .customSelect(
          'SELECT entry FROM chronicles ORDER BY rowid DESC LIMIT ? OFFSET ?',
          variables: [Variable.withInt(limit), Variable.withInt(offset)],
        )
        .get();
    return [
      for (final row in rows)
        RunChronicle.fromJson(jsonDecode(row.read<String>('entry')) as Data),
    ];
  }

  Future<void> preferences(Data values) {
    final copy = {...values};
    return _submit(() async {
      await _put('settings', copy);
      settings = copy;
    });
  }

  Data totals([Data? plus]) {
    final stats = {...history};
    final seen = <String>{...?(history['bestiary'] as List?)?.cast<String>()};
    for (final s in plus != null ? [plus] : slots.values) {
      for (final k in _fields) {
        final v = k == 'loot' ? s['extra']['loot'] : s[k];
        stats[k] = (stats[k] ?? 0) + (v as num);
      }
      seen.addAll((s['extra']['bestiary'] as List).cast<String>());
      stats[s['difficulty']] = max<int>(
        stats[s['difficulty']] ?? 0,
        s['day'] - 1,
      );
    }
    stats['bestiary'] = seen.toList()..sort();
    return stats;
  }

  Future<void> save(int slot, Simulation game) {
    RangeError.checkValueInInterval(slot, 1, 3);
    game.extra['runId'] ??=
        '${DateTime.now().microsecondsSinceEpoch}_${game.seed}';
    final snapshot = game.toJson();
    final record = game.over ? jsonEncode(game.chronicle.toJson()) : null;
    final id = snapshot['extra']['runId'] as String;
    return _submit(() async {
      // Ignore late writes even after another run reuses the empty slot.
      if (await db
              .customSelect(
                'SELECT 1 FROM ended WHERE id=?',
                variables: [Variable.withString(id)],
              )
              .getSingleOrNull() !=
          null)
        return;
      final current = slots[slot];
      if (slots.entries.any(
        (e) => e.key != slot && e.value['extra']['runId'] == id,
      )) {
        throw StateError('La campaña ya ocupa otro espacio');
      }
      if (current != null && current['extra']['runId'] != id)
        throw StateError('Espacio ocupado');
      if (record != null) {
        final updated = totals(snapshot);
        await db.transaction(() async {
          await db.customStatement('INSERT INTO ended VALUES (?)', [id]);
          await db.customStatement(
            'INSERT INTO chronicles (id, entry) VALUES (?, ?)',
            [id, record],
          );
          await _put('history', updated);
          await db.customStatement('DELETE FROM records WHERE id=?', ['$slot']);
        });
        history = updated;
        slots.remove(slot);
      } else {
        await _writeRegions(snapshot, current);
        await _put('$slot', snapshot);
        slots[slot] = snapshot;
      }
      await _clean();
    });
  }

  // Only explored cells, harvested deposits and changed structures go on disk.
  Future<void> _writeRegions(Data s, Data? previous) async {
    final chunks = <String, Data>{};
    for (final name in _keys) {
      for (final o in s.remove(name) as List) {
        final x = o is List ? o[0] : o['x'], y = o is List ? o[1] : o['y'];
        final key = '${(x / 32).floor()}_${(y / 32).floor()}';
        final data = chunks.putIfAbsent(key, () => {});
        (data[name] ??= []).add(o);
      }
    }
    final refs = <String, String>{};
    final stamp = DateTime.now().microsecondsSinceEpoch;
    for (final e in chunks.entries) {
      final bytes = utf8.encode(jsonEncode(e.value));
      final old = previous?['regions']?[e.key] as String?;
      if (old != null && await _file(old).exists()) {
        try {
          if (_equal(gzip.decode(await _file(old).readAsBytes()), bytes)) {
            refs[e.key] = old;
            continue;
          }
        } on FormatException {
          /* Replace a corrupt copy with this snapshot. */
        }
      }
      final filename = '${s['extra']['runId']}_${stamp}_${e.key}.region';
      final file = _file(filename);
      await file.writeAsBytes(gzip.encode(bytes), flush: true);
      if (!_equal(gzip.decode(await file.readAsBytes()), bytes))
        throw const FormatException('Región incompleta');
      refs[e.key] = filename;
    }
    s['regions'] = refs;
    s['generator'] = 1;
  }

  File _file(String name) {
    if (!RegExp(r'^[0-9_-]+\.region$').hasMatch(name))
      throw const FormatException('Nombre de región inválido');
    return File('${dir.path}/$name');
  }

  static bool _equal(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  Future<Simulation> load(int slot) async {
    await _queue;
    final s = {...slots[slot]!};
    if (s['generator'] != 1)
      throw const FormatException('Generador incompatible');
    for (final name in _keys) {
      s[name] = [];
    }
    for (final name in (s['regions'] as Map).values) {
      final data = jsonDecode(
        utf8.decode(gzip.decode(await _file(name).readAsBytes())),
      );
      for (final k in _keys) {
        if (data[k] != null) s[k].addAll(data[k]);
      }
    }
    (s['structures'] as List).sort(
      (a, b) => a['type'] == 'altar'
          ? -1
          : b['type'] == 'altar'
          ? 1
          : 0,
    );
    return Simulation.fromJson(s);
  }

  Future<void> _clean() async {
    final refs = {
      for (final s in slots.values) ...(s['regions'] as Map).values,
    };
    try {
      await for (final f in dir.list()) {
        final name = f.uri.pathSegments.last;
        if (f is File && name.endsWith('.region') && !refs.contains(name))
          await f.delete();
      }
    } on FileSystemException {
      /* A later cleanup retries unused files. */
    }
  }

  Future<void> close() async {
    await _queue;
    await db.close();
  }
}
