import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:last_altar/game/simulation.dart';

Simulation _start([String difficulty = 'Héroe']) =>
    Simulation(seed: 144, difficulty: difficulty);

Simulation _resume(Simulation s) =>
    Simulation.fromJson(jsonDecode(jsonEncode(s.toJson())));

void main() {
  test('La guía avanza al descubrir terreno, incluso si está oculta', () {
    final s = _start();
    expect(s.showOuting, isTrue);
    expect(s.outingStep, OutingStep.walk);
    expect(s.revealed(13, 1), isFalse);
    s.setOutingHidden(true);
    s.target(1, 1);
    s.step(.1);
    expect(s.outingStep, OutingStep.walk);
    s.move(1, 0);
    s.step(.25);
    expect(s.revealed(13, 1), isTrue);
    final loaded = _resume(s);
    expect(loaded.outingStep, OutingStep.wood);
    expect(loaded.showOuting, isFalse);
    loaded.setOutingHidden(false);
    expect(_resume(loaded).showOuting, isTrue);
  });

  test('Recibir madera o cancelar la tala conserva el objetivo', () {
    final s = _start()..gain('wood', 12);
    expect(s.outingStep, OutingStep.walk);
    s.target(1, 4);
    s.step(1.1);
    expect(s.gathering, isTrue);
    expect(s.showOuting, isFalse);
    s.move(1, 0);
    s.step(.3);
    expect(s.gathering, isFalse);
    expect(s.outingStep, OutingStep.wood);
    expect(s.outingWood, 0);
    expect(s.feature(1, 4), 'wood');
  });

  test('Talar por adelantado guarda el rendimiento real del primer árbol', () {
    for (final difficulty in ['Aprendiz', 'Héroe', 'Pesadilla']) {
      final s = _start(difficulty)..setOutingHidden(true);
      final stock = s.resources['wood']!;
      s.target(1, 4);
      s.step(1.1);
      final loaded = _resume(s)..step(1);
      final amount = loaded.resources['wood']! - stock;
      expect(amount, greaterThan(0));
      expect(loaded.outingWood, amount);
      expect(loaded.message, contains('Madera +$amount'));
      expect(loaded.message, contains('Almacén central'));
      loaded.setOutingHidden(false);
      loaded.step(4);
      expect(loaded.showOuting, isFalse);
      expect(loaded.outingStep, OutingStep.done);
      loaded.extra['tools'] = 4;
      loaded.target(-4, -1);
      loaded.step(5);
      expect(loaded.resources['wood']! - stock, greaterThan(2 * amount));
      final again = _resume(loaded);
      expect(again.outingWood, amount);
      expect(again.showOuting, isFalse);
    }
  });

  test('La guía cede el espacio a mensajes y amenazas sin perder el paso', () {
    final s = _start();
    s.notifyAction('Santuario descubierto', NoticeAction.companions);
    expect(s.showOuting, isFalse);
    s.dismissNotice();
    s.units.add(Unit('wolf', 2, 2, 100, friendly: true));
    expect(s.showOuting, isTrue);
    s.units.add(Unit('skeleton', 3, 1, 100));
    expect(s.showOuting, isFalse);
    s.units.removeLast();
    expect(s.showOuting, isTrue);
    s.skipDay();
    expect(s.showOuting, isFalse);
    expect(s.outingStep, OutingStep.walk);
  });

  test('Partidas anteriores conservan sus talas sin inventar cantidades', () {
    final data = _start().toJson();
    final extra = data['extra'] as Data;
    extra.remove('outingHidden');
    final old = Simulation.fromJson(data);
    expect(old.outingHidden, isTrue);
    old.setOutingHidden(false);
    expect(old.showOuting, isTrue);
    extra['gather:wood'] = 7;
    final veteran = Simulation.fromJson(data);
    expect(veteran.outingStep, OutingStep.done);
    expect(veteran.outingWood, 0);
    expect(veteran.showOuting, isFalse);
  });
}
