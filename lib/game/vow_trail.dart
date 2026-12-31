part of 'simulation.dart';

/// A preview belongs to one objective. The map does not move the hero until
/// the player confirms this specific destination.
class VowTrail {
  const VowTrail._(
    this.vow,
    this.steps,
    this.frontier, {
    this.waypoint = false,
  });
  final Vow vow;
  final List<Cell> steps;
  final bool frontier;
  final bool waypoint;
  Cell get end => steps.last;
}

extension VowTracking on Simulation {
  /// This is cheap enough for the HUD. Pathfinding is reserved for the map.
  String? vowTarget(Vow v) {
    if (earned(v)) return null;
    if (inDungeon) {
      if (v.id != 'ruins' || !_cleared) return null;
      return room == 3 ? 'chest' : 'rift';
    }
    switch (v.id) {
      case 'marble':
        if (!hasMarbleQuest) return null;
        if (!marbleCarried) return 'quarry';
        return x * x + y * y > 4 ? 'altar' : null;
      case 'hephaestus':
        final offer = legends[v.id]!.offer;
        if (ashIron < vowTotal(v)) return 'ashIron';
        if (stock('iron') < offer['iron']!) return 'iron';
        if (stock('crystal') < offer['crystal']!) return 'crystal';
        return atLegend(v.id) ? null : 'forge';
      case 'salve':
        return canMake(brews[nectarSlot]) ? null : 'herb';
      case 'rune':
        if (stock('iron') < 2) return 'iron';
        return stock('dew') < 2 ? 'herb' : null;
      case 'breaker':
        if (!knows(grimoire.first)) {
          if (stock('dew') < 1) return 'herb';
          if (stock('crystal') < 1) return 'crystal';
        }
        return !knows(grimoire[1]) && stock('ember') < 2 ? 'iron' : null;
      case 'shelter':
        return !night && refugees.isEmpty ? 'village' : null;
      case 'pact':
        final companion = units.any((u) => u.friendly && u.hp > 0);
        return _count('taming') == 0 && !companion ? 'shrine' : null;
      case 'seal':
      case 'olympus':
        return 'legend';
      case 'ruins':
        return 'dungeon';
      case 'fire':
      case 'blaze':
      case 'outpost':
      case 'hunt':
        return x * x + y * y > 4 ? 'altar' : null;
      default:
        return null;
    }
  }

  String vowZone(Vow v) {
    if (inDungeon && v.id == 'ruins') return 'Sala $room de 3';
    return switch (vowTarget(v)) {
      'quarry' => 'Cantera de Mármol',
      'ashIron' || 'forge' => 'Fragua de Hefesto',
      'herb' => 'Flores rojas · Rocío',
      'iron' => 'Vetas de hierro',
      'crystal' => 'Cristales',
      'shrine' => 'Santuario',
      'village' => 'Aldea',
      'altar' => 'Altar',
      _ => switch (v.id) {
        'marble' => inDungeon ? 'Regresa al exterior' : 'Altar',
        'hephaestus' => inDungeon ? 'Regresa al exterior' : 'Fragua de Hefesto',
        'outpost' => 'Fortaleza',
        'salve' => 'Alquimia',
        'fire' => 'Altar · Noche',
        'rune' => 'Runas',
        'breaker' => 'Hechizos',
        'shelter' => 'Refugio · Día',
        'seal' || 'olympus' => 'Leyendas',
        'pact' => 'Compañeros · Vínculo',
        'hunt' => day < 5 ? 'Altar · Noche 5' : 'Asedio',
        'ruins' => 'Mazmorra o portal',
        'blaze' => day < 6 ? 'Altar · Día 6' : 'Altar · Llama V',
        _ => '',
      },
    };
  }

  String vowTask(Vow v) {
    if (v == marbleVow) {
      if (fulfilled(v)) return 'Ojo de Mármol entregado';
      if (marbleCarried) {
        return canOfferMarble ? 'Entrega el Ojo' : 'Lleva el Ojo al altar';
      }
      return quarryKnown ? 'Extrae el Ojo' : v.task;
    }
    if (v != hephaestusVow) return v.task;
    if (fulfilled(v)) return 'Sello de Hefesto';
    return switch (vowTarget(v)) {
      'iron' => 'Repón el hierro',
      'crystal' => 'Busca un cristal',
      'forge' => legendKnown(v.id) ? 'Ve a la fragua' : 'Localiza la fragua',
      null when !inDungeon => 'Entrega la ofrenda',
      _ => v.task,
    };
  }

  String vowCounter(Vow v) {
    if (v == hephaestusVow && !fulfilled(v)) {
      final target = vowTarget(v);
      if (target == 'iron' || target == 'crystal') {
        return '${stock(target!)}/${legends[v.id]!.offer[target]}';
      }
      if (!inDungeon && target != 'ashIron') return '';
    }
    return '${vowProgress(v)}/${vowTotal(v)}';
  }

  String vowHeading(Vow v) {
    final count = vowCounter(v);
    return count.isEmpty ? vowTask(v) : '${vowTask(v)}  ·  $count';
  }

  String vowPrize(Vow v) => switch (v.id) {
    'marble' => 'Vetas cercanas',
    'hephaestus' => 'Plano de Yunque',
    _ => '+1 ${ingredientName(v.reward)}',
  };

  VowTrail? planVowTrail() {
    final v = pinnedVow;
    if (v == null || _locked || showingBoss) return null;
    final kind = vowTarget(v);
    if (kind == null) return null;

    final from = (x.round(), y.round());
    bool passable(Cell c) =>
        revealed(c.$1, c.$2) && dist2(x, y, c.$1, c.$2) <= 6400 && !_blocked(c);

    if (!revealed(from.$1, from.$2)) return null;
    // On an already explored continent neither a reachable fog boundary nor
    // the final destination may be within one travel preview. In that case,
    // first shorten the journey on known ground. Avoid settling on a portal.
    if (v == marbleVow) {
      final goal = kind == 'altar' ? (0, 0) : _world.quarry!;
      var bestDistance = dist2(x, y, goal.$1, goal.$2);
      if (bestDistance > 6400) {
        var best = from;
        nearestPath(from, passable, (c) {
          final d = dist2(c.$1, c.$2, goal.$1, goal.$2);
          if (d < bestDistance && feature(c.$1, c.$2).isEmpty) {
            bestDistance = d;
            best = c;
          }
          return false;
        });
        if (best != from) {
          final path = findPath(from, best, (c) => !passable(c));
          if (path.isNotEmpty)
            return VowTrail._(v, path, false, waypoint: true);
        }
      }
    }
    // The altar itself blocks movement. A* reaches a free approach even
    // beyond the default breadth-first search radius in a large city.
    if (kind == 'altar') {
      final approaches = <Cell>[
        for (int i = -2; i <= 2; i++)
          for (int j = -2; j <= 2; j++)
            if (i * i + j * j <= 4 && passable((i, j)) && feature(i, j).isEmpty)
              (i, j),
      ];
      double distanceTo(Cell p) => dist2(x, y, p.$1, p.$2);
      approaches.sort((a, b) => distanceTo(a).compareTo(distanceTo(b)));
      for (final end in approaches) {
        final path = findPath(from, end, (c) => !passable(c));
        if (path.isNotEmpty) return VowTrail._(v, path, false);
      }
      return null;
    }

    final count = kind == 'legend' ? sealsFound : 0;
    bool match(Cell c) {
      final (tx, ty) = c;
      final tag = feature(tx, ty);
      if (kind == 'quarry') return tag == 'stone' && isQuarry(tx, ty);
      if (kind == 'ashIron') return tag == 'iron' && terrain(tx, ty) == 'ash';
      if (kind == 'forge') return tag == 'legend' && c == legendSite(v.id);
      if (kind == 'dungeon') return tag == 'dungeon' || tag == 'rift';
      if (tag != kind) return false;
      if (kind == 'village') {
        return (extra['camps'] as List?)?.contains('$tx,$ty') != true;
      }
      if (kind != 'legend') return true;
      final site = legendAt(tx, ty);
      return site != null && !legendSolved(site.id) && site.seals <= count;
    }

    final path = nearestPath(from, passable, match);
    if (path.isNotEmpty) return VowTrail._(v, path, false);
    if (inDungeon) return null;

    // Use the same clue as the Legends panel. An unknown site only guides
    // the choice of frontier. Its cell and name stay out of the preview.
    Cell? bearing;
    if (kind == 'ashIron' ||
        kind == 'forge' ||
        kind == 'quarry' ||
        kind == 'dungeon') {
      // Use the guaranteed destinations only to choose a direction. A closer
      // natural vein in explored Ceniza is just as good as a starter seam.
      final sites = switch (kind) {
        'dungeon' => _world.firstEntrances,
        'quarry' => [if (_world.quarry case final p?) p],
        'forge' => [if (legendSite(v.id) case final p?) p],
        _ => _world.ashVeins,
      };
      var nearest = double.infinity;
      for (final p in sites) {
        if ((_used[p] ?? 0) > day || _buildings.containsKey(p)) continue;
        if (passable(p) && match(p)) {
          final known = findPath(from, p, (c) => !passable(c));
          if (known.isNotEmpty) return VowTrail._(v, known, false);
        }
        final score = dist2(x, y, p.$1, p.$2);
        if (score < nearest) {
          bearing = p;
          nearest = score;
        }
      }
    }
    if (kind == 'legend') {
      var nearest = double.infinity;
      for (final site in legends.values) {
        if (site.seals > count || legendSolved(site.id)) continue;
        final p = legendSite(site.id);
        if (p == null) continue;
        if (passable(p) && match(p)) {
          final known = findPath(from, p, (c) => !passable(c));
          if (known.isNotEmpty) return VowTrail._(v, known, false);
        }
        if (revealed(p.$1, p.$2)) continue;
        final score = dist2(x, y, p.$1, p.$2);
        if (score < nearest) {
          nearest = score;
          bearing = p;
        }
      }
    }

    // Stop on empty, reachable ground at the edge of the known map. Never
    // query an unrevealed tile, or lead the hero into an incidental portal.
    final aim = bearing;
    var best = from;
    var score = double.infinity;
    final edge = nearestPath(from, passable, (c) {
      if (c == from || feature(c.$1, c.$2).isNotEmpty) return false;
      final (tx, ty) = c;
      if (revealed(tx + 1, ty) &&
          revealed(tx - 1, ty) &&
          revealed(tx, ty + 1) &&
          revealed(tx, ty - 1)) {
        return false;
      }
      if (aim == null) return true;
      final d = dist2(tx, ty, aim.$1, aim.$2);
      if (d < score) {
        best = c;
        score = d;
      }
      return false;
    });
    if (best != from) {
      final route = findPath(from, best, (c) => !passable(c));
      if (route.isNotEmpty) return VowTrail._(v, route, true);
    }
    return edge.isEmpty ? null : VowTrail._(v, edge, true);
  }

  bool followVowTrail(VowTrail preview) {
    if (pinnedVow != preview.vow) return false;
    final live = planVowTrail();
    if (live == null ||
        live.end != preview.end ||
        live.waypoint != preview.waypoint ||
        live.frontier != preview.frontier) {
      return false;
    }
    // target() may choose an unexplored shortcut. Use the checked path.
    _halt();
    _path = live.steps;
    targetX = live.end.$1.toDouble();
    targetY = live.end.$2.toDouble();
    return true;
  }
}
