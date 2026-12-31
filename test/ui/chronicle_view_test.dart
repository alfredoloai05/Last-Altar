import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/data/archive.dart';
import 'package:last_altar/game/simulation.dart';
import 'package:last_altar/ui/chronicle_view.dart';
import 'package:material_ui/material_ui.dart' hide Simulation;

class _Archive extends Fake implements Archive {
  final reads = <(int, int)>[];
  bool offlineError = true;

  @override
  Future<List<RunChronicle>> chronicles({
    int offset = 0,
    int limit = 20,
  }) async {
    reads.add((offset, limit));
    if (offlineError) throw StateError('lectura fallida');
    return [
      for (var i = offset; i < 13 && i < offset + limit; i++)
        (Simulation(
          seed: 100 + i,
          difficulty: 'Pesadilla',
        )..extra['name'] = 'Guardia ${i + 1}').chronicle,
    ];
  }
}

void main() {
  testWidgets('Leer en lotes, reintentar y poder abrir la última crónica', (
    t,
  ) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(568, 320);
    addTearDown(t.view.reset);
    final a = _Archive();
    RunChronicle? chosen;
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChronicleList(
            db: a,
            close: () {},
            select: (run) => chosen = run,
          ),
        ),
      ),
    );
    await t.pump();
    expect(find.text('No se pudieron leer las crónicas.'), findsOneWidget);
    a.offlineError = false;
    await t.tap(find.text('Volver a intentar'));
    await t.pumpAndSettle();
    expect(find.textContaining('Semilla 100'), findsOneWidget);
    await t.tap(find.text('Anteriores'));
    await t.pumpAndSettle();
    await t.tap(find.textContaining('Semilla 112'));
    expect(chosen?.seed, 112);
    await t.tap(find.text('Más recientes'));
    await t.pumpAndSettle();
    expect(find.textContaining('Semilla 100'), findsOneWidget);
    expect(a.reads, [(0, 13), (0, 13), (12, 13), (0, 13)]);
    expect(t.takeException(), isNull);
  });

  testWidgets(
    'Con tres espacios ocupados se puede leer y ampliar, sin reemplazar campañas',
    (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(568, 320);
      addTearDown(t.view.reset);
      final s = Simulation(seed: 2147483645, difficulty: 'Pesadilla')
        ..extra['name'] = 'Nerea de las islas'
        ..elapsed = 3700902
        ..day = 2301
        ..extra['fallenCompanions'] = ['Día 7 · Argos (Lobo) · Explosivo'];
      var starts = 0;
      Widget page(bool free) => MaterialApp(
        home: Scaffold(
          body: ChroniclePage(
            run: s.chronicle,
            close: () {},
            repeat: (_) => starts++,
            newWorld: () => starts++,
            canStart: free,
            archived: true,
          ),
        ),
      );
      await t.pumpWidget(page(false));
      expect(find.text('Los tres espacios están ocupados.'), findsOneWidget);
      await t.tap(find.text('Repetir semilla'));
      await t.tap(find.text('Nuevo mundo'));
      expect(starts, 0);
      await t.tap(find.text('Hitos y cifras'));
      await t.pump();
      expect(find.textContaining('Rango alcanzado'), findsNothing);
      await t.ensureVisible(find.textContaining('Argos'));
      await t.pump();
      expect(find.textContaining('Argos').hitTestable(), findsOneWidget);
      await t.tap(find.text('Ficha'));
      await t.pumpAndSettle();
      expect(find.byType(ChronicleCard), findsOneWidget);
      await t.tap(find.byTooltip('Cerrar ficha'));
      await t.pumpAndSettle();
      await t.pumpWidget(page(true));
      await t.tap(find.text('Nuevo mundo'));
      expect(starts, 1);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets('Legado detalla el rango y las mejoras del asentamiento', (
    t,
  ) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(568, 320);
    addTearDown(t.view.reset);
    final s = Simulation(seed: 417, difficulty: 'Héroe')
      ..extra['cityCharter'] = ['bastions', 'bastions', 'workshops'];
    final saved = RunChronicle.fromJson(s.chronicle.toJson());
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChroniclePage(
            run: saved,
            close: () {},
            repeat: (_) {},
            newWorld: () {},
            archived: true,
          ),
        ),
      ),
    );
    expect(find.textContaining('Rango alcanzado'), findsNothing);
    await t.tap(find.text('Hitos y cifras'));
    await t.pumpAndSettle();
    expect(
      find.text('Rango alcanzado · ${CityRank.town.label}'),
      findsOneWidget,
    );
    final details = find.textContaining('Talleres · 1');
    await t.ensureVisible(details);
    await t.pumpAndSettle();
    expect(details.hitTestable(), findsOneWidget);
    expect(find.textContaining('Baluartes · 2').hitTestable(), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
