import '../game/simulation.dart';

/// One action for the HUD, the journal and the objective detail. Browsing an
/// untracked task must not open a map route for a different, pinned task.
extension VowActions on Simulation {
  (String, String) vowAction(Vow v) {
    if (earned(v)) return ('Ver recompensa', 'goals');
    if (pinnedVow == v && vowTarget(v) != null) {
      return ('Ver ruta', 'map');
    }
    if (inDungeon) return ('Mapa de la sala', 'map');
    if (v == marbleVow && canOfferMarble) return ('Ver ofrenda', 'marble');
    if (v == hephaestusVow) {
      return (atLegend(v.id) ? 'Abrir fragua' : 'Ver fragua', 'hephaestus');
    }
    return switch (v.route) {
      'alchemy' => ('Preparar Néctar', 'nectar'),
      'runes' => ('Runas', 'runes'),
      'spells' => ('Hechizos', 'spells'),
      'pets' => ('Compañeros', 'pets'),
      'discovery' => ('Leyendas', 'discovery'),
      'settlement' => ('Refugio', 'settlement'),
      'flame' => ('Llama', 'flame'),
      'map' when pinnedVow == null || pinnedVow == v => ('Mapa', 'map'),
      null when v.id == 'fire' || v.id == 'hunt' => ('Ver pronóstico', 'flame'),
      _ => ('Volver al juego', 'play'),
    };
  }
}
