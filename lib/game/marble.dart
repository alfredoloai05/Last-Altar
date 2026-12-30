part of 'simulation.dart';

const marbleVow = Vow(
  'marble',
  'El Ojo de Mármol',
  'Busca la cantera',
  'Extrae la piedra de la cantera de Mármol. Lleva el Ojo al altar y entrégalo para marcar vetas de hierro y cristal.',
  'ritual',
  'crystal',
);

extension MarbleExpedition on Simulation {
  bool get hasMarbleQuest => _worldRevision >= 4 && _world.quarry != null;
  bool get quarryKnown => hasMarbleQuest && _known.contains(_world.quarry);
  bool get marbleCarried => extra['marbleEye'] == true && !fulfilled(marbleVow);

  bool isQuarry(int tx, int ty) =>
      !inDungeon &&
      _known.contains((tx, ty)) &&
      _world.quarry == (tx, ty) &&
      !marbleCarried &&
      !fulfilled(marbleVow);

  bool get canOfferMarble =>
      !_locked &&
      !showingBoss &&
      !inDungeon &&
      altarHp > 0 &&
      x * x + y * y <= 4 &&
      hasMarbleQuest &&
      marbleCarried;

  List<Cell> get marbleVeins =>
      _positions(extra['marbleVeins'] as List? ?? const []);

  bool offerMarble() {
    if (!canOfferMarble) return false;
    final veins = _surveyVeins();
    if (veins.isEmpty) {
      message = 'Conservas el Ojo. Abre paso o espera a que vuelvan las vetas.';
      return false;
    }
    extra.remove('marbleEye');
    extra['vow:${marbleVow.id}'] = true;
    if (extra['pinnedVow'] == marbleVow.id) pinVow(null);
    // Only these exact tiles, never a corridor of unrelated discoveries.
    extra['marbleVeins'] = _cells(veins);
    _known.addAll(veins);
    recordMilestone('Entregaste el Ojo de Mármol en el altar.');
    message = switch (veins.length) {
      1 => 'Ojo de Mármol · Una veta marcada',
      _ => 'Ojo de Mármol · ${veins.length} vetas marcadas',
    };
    return true;
  }

  // Search once, at the altar. Prefer unseen, usable deposits on accessible
  // ground. If a player has explored everything, still mark known deposits.
  List<Cell> _surveyVeins() {
    final hidden = <Cell>[], visible = <Cell>[];
    nearestPath(
      (x.round(), y.round()),
      (c) => c.$1 * c.$1 + c.$2 * c.$2 <= 24 * 24 && !_blocked(c),
      (c) {
        final kind = feature(c.$1, c.$2);
        if (kind == 'iron' || kind == 'crystal') {
          (_known.contains(c) ? visible : hidden).add(c);
        }
        return hidden.length >= 4;
      },
    );
    return [...hidden, ...visible].take(4).toList();
  }
}
