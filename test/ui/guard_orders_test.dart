import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/game/simulation.dart';
import 'package:last_altar/render/scene.dart';
import 'package:last_altar/ui/hud.dart';
import 'package:last_altar/ui/hud_kit.dart';
import 'package:last_altar/ui/settlement.dart';
import 'package:material_ui/material_ui.dart' hide Simulation;

const _tais = Settler.thais;

Simulation _village({bool gates = true}) {
  final s = Simulation(seed: 417, difficulty: 'Héroe')..day = 6;
  s.resources.updateAll((key, value) => 200);
  const residents = [_tais, Settler.doros, Settler.alexis, Settler.irene];
  s.extra['folk'] = <String, dynamic>{
    for (final person in residents) person.name: <String, dynamic>{},
  };
  for (final x in [-3, 3]) {
    s.structures.add(Structure('house', x, 0, 140));
  }
  for (final person in residents) {
    expect(s.welcome(person), isTrue);
  }
  for (final (i, person) in residents.take(3).indexed) {
    final post = Structure('barracks', i - 1, 2, 140);
    s.structures.add(post);
    expect(s.setWork(person, post), isTrue);
  }
  if (gates) {
    for (final x in [-2, 2]) {
      s.structures.add(Structure('gate', x, -3, 160));
    }
  }
  return s;
}

Simulation _wounded() {
  final s = _village()
    ..x = 8
    ..y = 8
    ..skipDay();
  final post = s.workplace(_tais)!;
  s.units.add(Unit('skeleton', post.x.toDouble(), post.y - .2, 240, rank: 280));
  s.step(.05);
  expect(s.guardWounded(_tais), isTrue);
  return s;
}

Future<void> _open(
  WidgetTester t,
  Simulation s, {
  Size size = const Size(568, 320),
  bool fromPost = false,
}) async {
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = size;
  if (size.width > 800) {
    t.view.padding = const FakeViewPadding(left: 50, right: 50, bottom: 19);
  }
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SettlementPanel(
          sim: s,
          initialPost: fromPost ? s.workplace(_tais) : null,
          initialResident: fromPost ? null : _tais,
          close: () {},
        ),
      ),
    ),
  );
}

Future<void> _tap(WidgetTester t, String label) async {
  final f = find.text(label);
  await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
  expect(t.takeException(), isNull);
}

HudAction _action(WidgetTester t, String label) => t.widget<HudAction>(
  find.byWidgetPredicate(
    (widget) => widget is HudAction && widget.label == label,
  ),
);

void main() {
  for (final size in [const Size(568, 320), const Size(852, 393)]) {
    testWidgets('Patrulla y formación desde el cuartel en $size', (t) async {
      final s = _village();
      await _open(t, s, size: size, fromPost: true);
      await _tap(t, 'Órdenes de escuadra');
      expect(find.text('Tais'), findsOneWidget);
      await _tap(t, GuardOrder.patrol.label);
      expect(_action(t, 'Aplicar a la escuadra 1').tap, isNull);
      await _tap(t, 'Puerta · 2, -3');
      expect(s.squadOrder(1), GuardOrder.hold);
      await _tap(t, 'Aplicar a la escuadra 1');
      expect(s.squadGate(1), (2, -3));
      expect(s.squadMembers(1), hasLength(3));
      await _tap(t, 'Formación');
      await _tap(t, GuardRole.guardian.label);
      await _tap(t, '2');
      expect(s.guardRole(_tais), GuardRole.archer);
      expect(s.guardSquad(_tais), 1);
      await _tap(t, 'Guardar formación');
      expect(s.guardSquad(_tais), 2);
      expect(s.guardRole(_tais), GuardRole.guardian);
      expect(s.squadMembers(2), [_tais]);
      await _tap(t, 'Órdenes');
      await _tap(t, GuardOrder.rally.label);
      await _tap(t, 'Aplicar a la escuadra 2');
      expect(s.squadOrder(2), GuardOrder.rally);
      expect(s.squadGate(1), (2, -3));
      await _tap(t, '3');
      expect(find.text('Añade guardias desde Formación.'), findsOneWidget);
      expect(_action(t, 'Aplicar a la escuadra 3').tap, isNull);
      await t.tap(find.byTooltip('Volver al refugio'));
      await t.pumpAndSettle();
      expect(find.text('Refugio'), findsOneWidget);
      expect(s.residents, hasLength(4));
    });
  }

  testWidgets('Se pueden dar órdenes de noche pero no cambiar los roles', (
    t,
  ) async {
    final s = _village(gates: false)..night = true;
    await _open(t, s);
    await _tap(t, 'Órdenes de escuadra');
    await _tap(t, GuardOrder.patrol.label);
    expect(find.textContaining('Construir → Muros → Puerta'), findsOneWidget);
    expect(_action(t, 'Aplicar a la escuadra 1').tap, isNull);
    await _tap(t, GuardOrder.rally.label);
    await _tap(t, 'Aplicar a la escuadra 1');
    expect(s.squadOrder(1), GuardOrder.rally);
    await _tap(t, 'Formación');
    expect(_action(t, GuardRole.infantry.label).tap, isNull);
    expect(_action(t, 'Escuadra 2').tap, isNull);
    expect(find.textContaining('Cambia la formación de día'), findsOneWidget);
  });

  testWidgets('El aviso de herida abre la ficha y las órdenes de su guardia', (
    t,
  ) async {
    final s = _wounded();
    final refresh = ValueNotifier(0);
    addTearDown(refresh.dispose);
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(568, 320);
    addTearDown(t.view.reset);
    Settler? selected;
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, update) {
              if (selected != null) {
                return SettlementPanel(
                  sim: s,
                  initialResident: selected,
                  close: () {},
                );
              }
              return GameHud(
                sim: s,
                scene: AltarScene(s),
                refresh: refresh,
                speed: 1,
                onPause: (_) {},
                onSpeed: (_) {},
                onPanel: (_) =>
                    fail('Debe abrir la ficha de la persona herida.'),
                onResident: (who) => update(() => selected = who),
              );
            },
          ),
        ),
      ),
    );
    await t.pump(const Duration(milliseconds: 120));
    await t.tap(find.text('Atender'));
    await t.pumpAndSettle();
    expect(selected, _tais);
    expect(s.noticeResident, isNull);
    expect(s.noticeAction, isNull);
    expect(find.text('Volver al frente'), findsOneWidget);
    await _tap(t, 'Órdenes de escuadra');
    await _tap(t, 'Formación');
    expect(find.textContaining('Tais · Arqueros'), findsOneWidget);
  });

  testWidgets(
    'El regreso con media vida exige confirmación y permite retirar o curar',
    (t) async {
      final s = _wounded();
      await _open(t, s, fromPost: true);
      await _tap(t, 'Volver al frente');
      expect(find.text('Confirmar el regreso de Tais'), findsOneWidget);
      expect(find.textContaining('hasta el 50 %'), findsOneWidget);
      expect(
        find.textContaining('morirá definitivamente en esta campaña'),
        findsOneWidget,
      );
      expect(s.guardRisk(_tais), isFalse);
      await _tap(t, 'Mantener en reposo');
      expect(s.guardRisk(_tais), isFalse);
      await _tap(t, 'Órdenes de escuadra');
      await _tap(t, 'Formación');
      await _tap(t, 'Volver al frente');
      await _tap(t, 'Sí, arriesgar su vida');
      expect(s.guardRisk(_tais), isTrue);
      expect(s.guardHealth(_tais), s.guardMaxHealth(_tais) / 2);
      expect(find.textContaining('35/70 de vida'), findsOneWidget);
      await _tap(t, 'Retirar del frente');
      expect(s.guardRisk(_tais), isFalse);
      expect(s.guardWounded(_tais), isTrue);
      final herbs = s.resources['herb']!;
      await _tap(t, 'Curar · 2 hierbas');
      expect(s.resources['herb'], herbs - 2);
      expect(s.guardWounded(_tais), isFalse);
      expect(s.guardReady(_tais), isTrue);
      expect(s.guardHealth(_tais), s.guardMaxHealth(_tais));
    },
  );

  testWidgets(
    'La baja diurna deja el cuartel libre y conserva el acceso a la cura',
    (t) async {
      final s = _wounded()..night = false;
      s.resources['herb'] = 1;
      await _open(t, s);
      expect(find.text('Volver al frente'), findsNothing);
      expect(_action(t, 'Curar · 2 hierbas').tap, isNull);
      expect(find.text('Hierbas disponibles · 1/2'), findsOneWidget);
      s.resources['herb'] = 2;
      await _tap(t, 'Retirar de la guardia');
      expect(s.workplace(_tais), isNull);
      expect(find.text('Órdenes de escuadra'), findsNothing);
      expect(s.guardWounded(_tais), isTrue);
      await _tap(t, 'Curar · 2 hierbas');
      expect(s.guardWounded(_tais), isFalse);
      expect(s.resources['herb'], 0);
    },
  );
}
