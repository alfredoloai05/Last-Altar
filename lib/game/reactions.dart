part of 'simulation.dart';

/// Discoveries belong to the current world. Enum names are save keys.
enum Reaction {
  frostfire(
    'Choque térmico',
    'Hielo + fuego',
    'Usa Escarcha y luego Pira. El bastón también alterna hielo y fuego.',
    'Pira duplica el daño. El bastón añade un 25 % y salpica.',
  ),
  storm(
    'Conductor',
    'Agua + rayo',
    'Lanza Rayo o Cadena bajo la lluvia, en la marea de Poseidón o tras mojar al rival con Rompeolas.',
    'El relámpago añade un 30 % de daño.',
  ),
  venom(
    'Combustión',
    'Veneno + fuego',
    'Usa Áspid, una trampa de veneno o Cataclismo antes de Pira.',
    'Consume el veneno para aumentar el daño un 55 %.',
  ),
  fracture(
    'Fractura',
    'Hielo + martillo',
    'Ralentiza con Escarcha. Cambia al martillo antes de que se deshiele.',
    'Consume el frío, añade un 50 % de daño y retrasa el ataque rival.',
  ),
  gust(
    'Soplo de Céfiro',
    'Viento + llama',
    'Lanza Pira con brisa o bebe Céfiro antes de usar fuego.',
    'Aumenta el daño de fuego un 20 %.',
  ),
  lava(
    'Vidrio ardiente',
    'Tierra + fuego',
    'Usa Falla para cubrir a un rival de tierra. En 4 s, lanza Pira.',
    'Convierte la tierra en vidrio y añade un 65 % de daño.',
  ),
  blood(
    'Diezmo',
    'Sangre + magia oscura',
    'Después de Sangría, golpea con Hoja corrupta o Laberinto en 4 s.',
    'Añade un 40 % de daño y devuelve hasta 5 de vida por rival.',
  ),
  eclipse(
    'Eclipse',
    'Divinidad + corrupción',
    'Alterna un impacto de luz y uno del Vacío sobre el mismo rival en 4 s.',
    'La unión de opuestos añade un 45 % de daño y 3 de energía.',
  );

  const Reaction(this.title, this.pair, this.hint, this.reward);
  final String title, pair, hint, reward;
}

extension Reactions on Simulation {
  int reactionsMade(Reaction r) => _count('reaction:${r.name}');
  int get discoveredReactions =>
      Reaction.values.where((r) => reactionsMade(r) > 0).length;
  Reaction? get pinnedReaction =>
      Reaction.values.where((r) => r.name == extra['pinReaction']).firstOrNull;

  void pinReaction(Reaction? r) {
    if (over) return;
    if (r == null) {
      extra.remove('pinReaction');
    } else if (reactionsMade(r) > 0) {
      extra['pinReaction'] = r.name;
    }
  }

  double _combine(Reaction r, double damage, double multiplier) {
    final first = reactionsMade(r) == 0;
    _increment('reaction:${r.name}');
    if (first && noticeAction == null && message.isEmpty) {
      message = 'Descubriste ${r.title} · Forja → Códice';
    }
    return damage * multiplier;
  }

  void _trace(Unit u, String trace) {
    u.trace = trace;
    u.traceLeft = trace.isEmpty ? 0 : 4;
  }

  // Exactly one reaction per target and direct hit. No new projectiles,
  // recursive damage, secondary rewards or rolls against the world RNG.
  double _react(Unit u, String element, double damage, HeroStrike? swing) {
    if (swing?.weapon == 'Martillo') {
      if (swing!.charged && extra['breakerHammer'] == true) _trace(u, 'water');
      if (u.slow > 0) {
        u.slow = 0;
        u.cd = math.max(u.cd, u.boss ? .35 : 1.1);
        return _combine(Reaction.fracture, damage, 1.5);
      }
    }
    if (element == 'fire') {
      if (u.slow > 0) {
        u.slow = 0;
        return _combine(Reaction.frostfire, damage, swing == null ? 2 : 1.25);
      }
      if (u.poison > 0) {
        u.poison = 0;
        return _combine(Reaction.venom, damage, 1.55);
      }
      if (u.trace == 'earth') {
        _trace(u, '');
        return _combine(Reaction.lava, damage, 1.65);
      }
      if (_left('windUntil') > 0 || (!inDungeon && weather == Weather.breeze)) {
        return _combine(Reaction.gust, damage, 1.2);
      }
    }
    if (element == 'void' && u.trace == 'blood') {
      _trace(u, '');
      if (hp > 0) hp = math.min(maxHp, hp + 5);
      return _combine(Reaction.blood, damage, 1.4);
    }
    if (element == 'divine' || element == 'void') {
      if (u.trace == (element == 'divine' ? 'void' : 'divine')) {
        _trace(u, '');
        energy = math.min(maxEnergy, energy + 3);
        return _combine(Reaction.eclipse, damage, 1.45);
      }
      final wet =
          u.trace == 'water' ||
          (!inDungeon && (weather.wet || _inField('poseidon', u.x, u.y)));
      _trace(u, element);
      if (element == 'divine' && wet)
        return _combine(
          Reaction.storm,
          damage,
          _mod('forgeSet') >= 3 ? 1.50 : 1.30,
        );
    }
    return damage;
  }
}
