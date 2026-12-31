import 'package:material_ui/material_ui.dart' hide Simulation;

import '../domain/workshop.dart';
import '../game/simulation.dart';
import 'bronze.dart';
import 'forge_progress.dart';
import 'hud_kit.dart';
import 'relics.dart';
import 'venue.dart';
import 'vow_actions.dart';

const _tabs = {
  'alchemy': ('Alquimia', 'heart'),
  'spells': ('Hechizos', 'library'),
  'runes': ('Runas', 'shield'),
  'flame': ('Llama', 'flame'),
  'goals': ('Objetivos', 'wreath'),
};

/// One workshop for preparing the four combat slots, the flask and the blade.
/// The row of commands stays fixed even when a small screen needs scrolling.
class Sanctum extends StatefulWidget {
  const Sanctum({
    super.key,
    required this.sim,
    required this.start,
    required this.close,
    required this.open,
    this.onSuccess,
  });
  final Simulation sim;
  final String start;
  final VoidCallback close;
  final ValueChanged<String> open;
  final VoidCallback? onSuccess;
  @override
  State<Sanctum> createState() => _SanctumState();
}

class _SanctumState extends State<Sanctum> {
  Simulation get s => widget.sim;
  // The guide previews the Néctar recipe without replacing the equipped flask.
  late String tab = switch (widget.start) {
    'nectar' => 'alchemy',
    'anvil' => 'runes',
    'marble' => 'goals',
    _ => widget.start,
  };
  late int index = switch (widget.start) {
    'nectar' => nectarSlot,
    'anvil' => _anvilSlot,
    'marble' => goals.contains(marbleVow) ? goals.indexOf(marbleVow) : 0,
    _ => _initial(),
  };
  int get _anvilSlot =>
      inscriptions.indexWhere((f) => f.seal == hephaestusVow.id);
  String? success;
  int? confirmed;
  late List<Vow> goals = _sortGoals();
  List<Vow> _sortGoals() {
    final pinned = s.pinnedVow;
    final rest = s.objectives.toList();
    // Keep the first expedition beside the introductory crafting task.
    if (rest.remove(hephaestusVow)) {
      rest.insert(rest.indexWhere((v) => v.id == 'salve') + 1, hephaestusVow);
    }
    if (rest.remove(marbleVow)) {
      rest.insert(rest.indexOf(hephaestusVow) + 1, marbleVow);
    }
    rest.remove(pinned);
    return [
      if (pinned != null) pinned,
      ...rest.where((v) => !s.fulfilled(v) && s.earned(v)),
      ...rest.where((v) => !s.earned(v)),
      ...rest.where(s.fulfilled),
    ];
  }

  List<Formula> get recipes => switch (tab) {
    'alchemy' => brews,
    'spells' => grimoire,
    'runes' => inscriptions,
    _ => const [],
  };
  int _initial() => switch (tab) {
    'alchemy' => s.brewSlot == 0 ? nectarSlot : s.brewSlot,
    'flame' => s.flameLevel - 1,
    _ => 0,
  };
  void _select(int i, {String? section}) {
    setState(() {
      if (section != null) {
        tab = section;
        goals = _sortGoals();
      }
      index = section == null ? i : _initial();
      confirmed = null;
      success = null;
    });
  }

  void _travel(String route) {
    if (route == 'nectar') {
      setState(() {
        tab = 'alchemy';
        index = nectarSlot;
        confirmed = null;
        success = null;
      });
    } else if (_tabs.containsKey(route)) {
      _select(0, section: route);
    } else {
      widget.open(route);
    }
  }

  void _act(bool ok, String text) {
    if (ok) widget.onSuccess?.call();
    setState(() {
      confirmed = null;
      success = ok ? text : 'No se pudo realizar esta acción.';
    });
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xa5030816),
      child: SafeArea(
        minimum: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 915, maxHeight: 470),
            child: HudTablet(
              highlight: true,
              background: hudInk,
              padding: const EdgeInsets.fromLTRB(11, 8, 11, 10),
              Column(
                children: [
                  Row(
                    children: [
                      for (final t in _tabs.entries)
                        Expanded(
                          child: HudAction.illustrated(
                            t.value.$1,
                            t.key == 'alchemy'
                                ? const SkillArt('Poción', size: 24)
                                : Sigil(t.value.$2, size: 24),
                            () => _select(0, section: t.key),
                            emphasis: tab == t.key,
                            selected: tab == t.key,
                          ),
                        ),
                      const SizedBox(width: 5),
                      HudAction(
                        'Cerrar',
                        Icons.close,
                        widget.close,
                        tooltip: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Expanded(
                    child: Row(
                      children: [
                        Expanded(flex: 34, child: _catalog()),
                        const SizedBox(width: 9),
                        Expanded(
                          flex: 66,
                          child: switch (tab) {
                            'goals' => _goal(),
                            'flame' => _flame(),
                            _ => _formula(),
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  int get _count => tab == 'goals'
      ? goals.length
      : tab == 'flame'
      ? 5
      : recipes.length;
  String _name(int i) => switch (tab) {
    'goals' => goals[i].title,
    'flame' => '${i + 1}  ·  ${flameNames[i]}',
    _ => recipes[i].name,
  };
  Widget _image(int i, double size) => switch (tab) {
    'goals' => Sigil(goals[i].icon, size: size),
    'flame' => Sigil(
      const ['dusk', 'altar', 'flame', 'ritual', 'horn'][i],
      size: size,
    ),
    'alchemy' =>
      i == 0 ? ResourceArt('herb', size: size) : FlaskArt(i, size: size),
    'runes' => SkillArt(
      const ['Esencia', 'Centella', 'Drenaje', 'Artesano'][i],
      size: size,
    ),
    _ => SkillArt(recipes[i].name, size: size),
  };
  bool _locked(int i) {
    if (tab == 'goals') return false;
    if (tab == 'flame') return s.day < flameDays[i];
    final f = recipes[i];
    return f.seal != null && !s.legendSolved(f.seal!);
  }

  bool _active(int i) => switch (tab) {
    'goals' => s.fulfilled(goals[i]),
    'flame' => s.flameLevel == i + 1,
    'alchemy' => s.brewSlot == i,
    'runes' => s.sigil == recipes[i].name,
    _ => s.abilities.contains(recipes[i].name),
  };
  Widget _catalog() => Column(
    children: [
      Expanded(
        child: Scrollbar(
          child: ListView.builder(
            key: ValueKey(tab),
            padding: const EdgeInsets.only(right: 4),
            itemCount: _count,
            itemExtent: 50,
            itemBuilder: (_, i) {
              final current = index == i;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: BronzeButton(
                  Row(
                    children: [
                      _image(i, 32),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _name(i),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: hudLetter(
                            14,
                            current ? hudGold : hudCream,
                            true,
                          ),
                        ),
                      ),
                      if (_locked(i))
                        const Icon(
                          Icons.lock_outline,
                          size: 16,
                          color: hudMuted,
                        )
                      else if (_active(i))
                        const Icon(
                          Icons.check_circle_outline,
                          size: 18,
                          color: hudCyan,
                        )
                      else if (tab == 'goals' && goals[i] == s.pinnedVow)
                        const Icon(Icons.push_pin, size: 17, color: hudGold)
                      else if (tab == 'goals' && s.earned(goals[i]))
                        const Sigil('chest', size: 21)
                      else if (tab == 'alchemy')
                        Text('×${s.bottles(i)}', style: hudLetter(12, hudMuted))
                      else if (tab == 'spells' && s.knows(recipes[i]))
                        const Icon(Icons.menu_book, size: 16, color: hudGold),
                    ],
                  ),
                  () => _select(i),
                  active: current,
                  inset: const EdgeInsets.symmetric(horizontal: 8),
                ),
              );
            },
          ),
        ),
      ),
      const SizedBox(height: 4),
      FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(switch (tab) {
          'goals' =>
            '${s.objectives.where(s.fulfilled).length} de ${s.objectives.length} resueltos',
          'flame' => 'Activa · ${flameNames[s.flameLevel - 1]}',
          'spells' =>
            '${grimoire.where(s.knows).length} de ${grimoire.length} aprendidos',
          'alchemy' => 'En el cinto · ${s.brewName} ×${s.brewCount}',
          _ =>
            s.runeWeapon == null
                ? 'Arma sin equipar'
                : '${itemTitle(s.runeWeapon!)} · ${s.sigil.isEmpty ? 'Sin runa' : s.sigil}',
        }, style: hudLetter(12, hudCyan, true)),
      ),
    ],
  );

  Widget _card({
    required String kind,
    required String body,
    required List<Widget> details,
    required List<Widget> actions,
  }) {
    final (place, accent) = switch (tab) {
      'alchemy' => (Venue.alchemy, const Color(0xff92ffd2)),
      'spells' => (Venue.spells, hudCyan),
      'runes' => (Venue.runes, hudTwilight),
      'flame' => (Venue.flame, hudGold),
      _ => (Venue.world, hudGold),
    };
    return HudTablet(
      background: const Color(0xeb0c192e),
      IllustratedPanel(
        place,
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 7, 12, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: SingleChildScrollView(
                  key: ValueKey('$tab-$index'),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          DecoratedBox(
                            decoration: const BoxDecoration(
                              gradient: RadialGradient(
                                colors: [Color(0x664f96b3), Color(0x00417298)],
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(4),
                              child: _image(index, 63),
                            ),
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(kind, style: hudLetter(12, accent, true)),
                                const SizedBox(height: 3),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    _name(index),
                                    style: hudTitle(25),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: const Color(0xb0071122),
                          border: Border(
                            left: BorderSide(color: accent, width: 2),
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(8, 5, 8, 5),
                          child: Text(body, style: hudLetter(14, hudCream)),
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Divider(height: 9, color: Color(0x526691b7)),
                      ...details,
                    ],
                  ),
                ),
              ),
              if (success != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4, bottom: 2),
                  child: Text(
                    success!,
                    style: hudLetter(13, hudCyan, true),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              const SizedBox(height: 3),
              Row(children: [for (final a in actions) Expanded(child: a)]),
            ],
          ),
        ),
      ),
    );
  }

  Widget _note(String text, [Color shade = hudMuted]) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Text(text, style: hudLetter(13, shade)),
  );
  Widget _cost(Formula f) {
    final missing = f.price.keys
        .where((k) => s.stock(k) < f.price[k]!)
        .firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 15,
          runSpacing: 3,
          children: [
            for (final e in f.price.entries)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  switch (e.key) {
                    'dew' => const SkillArt('Aurora', size: 24),
                    'ember' => const Sigil('flame', size: 24),
                    'shard' => const Sigil('star', size: 24),
                    'ichor' => const SkillArt('Drenaje', size: 24),
                    'bronze' => const Sigil('shield', size: 24),
                    _ => ResourceArt(e.key),
                  },
                  const SizedBox(width: 5),
                  Text(
                    '${s.ingredientName(e.key)}  ${s.stock(e.key)}/${e.value}',
                    style: hudLetter(
                      13,
                      s.stock(e.key) < e.value ? hudRose : hudCyan,
                      true,
                    ),
                  ),
                ],
              ),
          ],
        ),
        if (missing != null) _note(ingredientSources[missing]!, hudGold),
      ],
    );
  }

  Widget _formula() {
    final f = recipes[index];
    final active = _active(index);
    final locked = _locked(index);
    final known = tab == 'spells' && s.knows(f);
    final weapon = s.runeWeapon;
    final showCost = !known && !(tab == 'runes' && active);
    final use = tab == 'alchemy' && (s.bottles(index) > 0 || index == 0);
    final making = s.canMake(f);
    final replace = tab == 'runes' && !active && s.sigil.isNotEmpty;
    final slot = f.slot == 3 ? 'Definitiva' : 'Habilidad ${f.slot + 1}';
    final kind = switch (tab) {
      'spells' =>
        '$slot   ·   ${f.slot == 3 ? '100 % de carga' : '${f.energy} de energía'}   ·   ${f.delay % 1 == 0 ? f.delay.toInt() : f.delay} s',
      'alchemy' =>
        index == 0
            ? 'Cura básica'
            : 'Poción   ·   ${s.bottles(index)} en reserva',
      _ =>
        'Inscripción   ·   ${weapon == null ? 'Requiere un arma' : classes[weapon['id']]}',
    };
    return _card(
      kind: kind,
      body: f.description,
      details: [
        if (locked) _note('Recupera el sello de ${f.requirement}.', hudGold),
        if (showCost) _cost(f),
        if (s.pinnedReaction case final Reaction r when tab != 'runes')
          _note('Fijada · ${r.pair} · ${r.hint}', hudCyan),
        if (tab == 'spells') ...[
          _note(
            active
                ? 'Ya ocupa este espacio.'
                : 'Sustituye a ${s.abilities[f.slot]}. Puedes volver a equipar lo aprendido sin coste.',
            hudCream,
          ),
          Wrap(
            spacing: 7,
            children: [
              for (int i = 0; i < 4; i++)
                Tooltip(
                  message: s.abilities[i],
                  child: HudTablet(
                    highlight: i == f.slot,
                    padding: const EdgeInsets.all(3),
                    SkillArt(s.abilities[i], size: 28),
                  ),
                ),
            ],
          ),
        ],
        if (tab == 'alchemy')
          _note(
            index == 0
                ? 'Se consumen directamente desde el cinto.'
                : 'Preparar una mezcla la equipa. Usa el frasco junto a la espada para beber.',
          ),
        if (tab == 'runes')
          _note(
            weapon == null
                ? 'Equipa un arma con durabilidad en Equipo.'
                : replace
                ? 'Se perderá la runa ${s.sigil} del arma actual.'
                : 'La runa queda en el arma hasta que la reemplaces.',
            replace ? hudRose : hudMuted,
          ),
      ],
      actions: [
        if (locked)
          HudAction.illustrated(
            'Ver leyendas',
            const Sigil('scroll', size: 24),
            s.inDungeon ? null : () => widget.open('discovery'),
            emphasis: true,
          )
        else if (tab == 'alchemy') ...[
          if (index != 0)
            HudAction(
              'Preparar y equipar',
              Icons.add,
              making
                  ? () => _act(
                      s.brew(index),
                      '${f.name} en el cinto · ${s.brewCount} en reserva',
                    )
                  : null,
              emphasis: making,
            ),
          if (use)
            HudAction(
              active ? 'En el cinto' : 'Equipar',
              Icons.check,
              active
                  ? null
                  : () => _act(s.selectBrew(index), '${f.name} en el cinto'),
            ),
        ] else if (tab == 'spells')
          HudAction(
            active
                ? 'En uso'
                : known
                ? 'Equipar'
                : 'Aprender y equipar',
            Icons.auto_awesome,
            active || !known && !making
                ? null
                : () => _act(s.prepareSpell(f), '${f.name} · $slot'),
            emphasis: !active && (known || making),
          )
        else if (weapon == null)
          HudAction.illustrated(
            'Abrir equipo',
            const Sigil('bag', size: 25),
            () => widget.open('equipment'),
          )
        else
          HudAction(
            active
                ? 'Grabada'
                : replace && confirmed == index
                ? 'Confirmar reemplazo'
                : 'Grabar runa',
            Icons.build_outlined,
            active || !making
                ? null
                : () {
                    if (replace && confirmed != index) {
                      setState(() => confirmed = index);
                      return;
                    }
                    _act(
                      s.inscribe(f),
                      '${f.name} grabada en ${classes[weapon['id']]}',
                    );
                  },
            emphasis: making && !active,
          ),
      ],
    );
  }

  Widget _flame() {
    final level = index + 1;
    final active = s.flameLevel == level;
    final allowed = !s.flameLocked && !active && !_locked(index);
    String pct(int n) => '${n > 0 ? '+' : ''}$n %';
    final label = _locked(index)
        ? 'Día ${flameDays[index]}'
        : active
        ? 'Intensidad actual'
        : s.flameLocked
        ? 'Espera al amanecer'
        : confirmed == index
        ? 'Confirmar hasta el alba'
        : 'Elegir intensidad';
    return _card(
      kind:
          'Noche ${s.day}  ·  ${s.night && s.nightEvent.isNotEmpty ? s.nightEvent : s.forecast}',
      body: s.omenHint,
      details: [
        Row(
          children: [
            Expanded(
              child: _metric('Invasores', pct(flameWaves[index]), hudRose),
            ),
            Expanded(
              child: _metric('Producción', pct(flameYields[index]), hudCyan),
            ),
          ],
        ),
        _note(
          level <= 2
              ? 'Sin materiales extra al alba.'
              : 'Al alba · ${level - 2} de brasa${level >= 4 ? ' + 1 de polvo astral' : ''}${level == 5 ? ' + 1 de icor' : ''}',
          hudGold,
        ),
        _note(
          'Solo puedes cambiar la llama una vez al día. Al amanecer vuelve a Equilibrio.',
        ),
      ],
      actions: [
        HudAction.illustrated(
          label,
          const Sigil('flame', size: 26),
          allowed
              ? () {
                  if (confirmed != index) {
                    setState(() => confirmed = index);
                    return;
                  }
                  _act(s.setFlame(level), 'La llama arderá hasta el amanecer.');
                }
              : null,
          emphasis: allowed,
        ),
      ],
    );
  }

  Widget _metric(String what, String number, Color color) => Row(
    children: [
      Text(number, style: hudLetter(18, color, true)),
      const SizedBox(width: 6),
      Flexible(child: Text(what, style: hudLetter(13, hudCream))),
    ],
  );
  Widget _goal() {
    final v = goals[index];
    final done = s.fulfilled(v), ready = s.earned(v);
    final pinned = s.pinnedVow == v;
    final (label, route) = s.vowAction(v);
    if (v == marbleVow) return _marbleGoal(done, pinned);
    return _card(
      kind: done
          ? 'Completado'
          : ready
          ? 'Recompensa disponible'
          : pinned
          ? 'Objetivo fijado'
          : 'Objetivo opcional',
      body: v == hephaestusVow && done
          ? 'Plano de Yunque desbloqueado'
          : s.vowHeading(v),
      details: [
        if (v == hephaestusVow && !done)
          ForgeProgress(s)
        else
          _note('${s.vowZone(v)}  ·  ${s.vowPrize(v)}', hudGold),
        if (s.vowTotal(v) > 1 && v != hephaestusVow)
          HudMeter(
            s.vowProgress(v).toDouble(),
            s.vowTotal(v).toDouble(),
            hudCyan,
          ),
        _note(
          v == hephaestusVow
              ? done
                    ? 'Ya tienes el sello. Grabar la runa en tu arma requiere sus propios materiales.'
                    : 'Extrae 4 de hierro en Ceniza. Entrega 4 de hierro y 1 cristal en la fragua para obtener el plano de Yunque.'
              : v.hint,
          hudCream,
        ),
      ],
      actions: [
        if (!done)
          HudAction(
            pinned
                ? 'Quitar'
                : s.pinnedVow == null
                ? 'Fijar objetivo'
                : 'Fijar este',
            pinned ? Icons.push_pin : Icons.push_pin_outlined,
            () => setState(() {
              s.pinVow(pinned ? null : v);
              success = null;
            }),
            selected: pinned,
          ),
        if (done && v == hephaestusVow)
          HudAction('Ver Yunque', Icons.auto_awesome, () {
            _travel('runes');
            _select(_anvilSlot);
          }, emphasis: true)
        else if (done || ready)
          HudAction.illustrated(
            done ? 'Cobrado' : 'Cobrar recompensa',
            const Sigil('chest', size: 26),
            done
                ? null
                : () => _act(s.claimVow(v), '${s.ingredientName(v.reward)} +1'),
            emphasis: !done,
          )
        else
          HudAction.illustrated(
            label,
            Sigil(route == 'map' ? 'map' : v.icon, size: 22),
            route == 'play' ? widget.close : () => _travel(route),
            emphasis: true,
          ),
      ],
    );
  }

  Widget _marbleGoal(bool done, bool pinned) {
    final count = s.marbleVeins.length;
    final atAltar = s.canOfferMarble;
    return _card(
      kind: done
          ? 'Reliquia entregada'
          : pinned
          ? 'Objetivo fijado'
          : 'Reliquia única',
      body: done
          ? (count == 1 ? 'Una veta marcada' : '$count vetas marcadas')
          : s.vowHeading(marbleVow),
      details: [
        for (final (icon, label, completed) in [
          (
            'tools',
            s.marbleCarried || done
                ? 'Ojo de Mármol recuperado'
                : s.quarryKnown
                ? 'Cantera localizada · Extrae la piedra'
                : 'Localiza la cantera de Mármol',
            s.marbleCarried || done,
          ),
          (
            'altar',
            done
                ? 'El Ojo descansa en el altar'
                : 'Entrega la reliquia en el altar',
            done,
          ),
        ])
          Row(
            children: [
              Sigil(icon, size: 28),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  label,
                  style: hudLetter(14, completed ? hudCyan : hudCream, true),
                ),
              ),
              if (completed)
                const Icon(
                  Icons.check_circle_outline,
                  size: 17,
                  color: hudCyan,
                ),
            ],
          ),
        _note(
          done
              ? 'El mapa señala las vetas. Explora la zona para abrirte camino hasta ellas.'
              : 'El Ojo revela hasta cuatro vetas de hierro o cristal cerca del altar. Solo puedes ofrecerlo una vez.',
          hudGold,
        ),
      ],
      actions: [
        if (!done)
          HudAction(
            pinned
                ? 'Quitar'
                : s.pinnedVow == null
                ? 'Fijar objetivo'
                : 'Fijar este',
            pinned ? Icons.push_pin : Icons.push_pin_outlined,
            () => setState(() {
              s.pinVow(pinned ? null : marbleVow);
              success = null;
            }),
            selected: pinned,
          ),
        if (done)
          HudAction(
            'Ver vetas',
            Icons.map_outlined,
            s.inDungeon ? null : () => widget.open('survey'),
            emphasis: !s.inDungeon,
          )
        else if (atAltar)
          HudAction('Entregar el Ojo', Icons.auto_awesome, () {
            if (s.offerMarble()) {
              widget.onSuccess?.call();
              setState(() => success = null);
            } else {
              setState(() => success = s.message);
            }
          }, emphasis: true)
        else if (pinned && !s.inDungeon)
          HudAction(
            'Ver ruta',
            Icons.map_outlined,
            () => widget.open('map'),
            emphasis: true,
          )
        else
          HudAction('Volver al juego', Icons.chevron_right, widget.close),
      ],
    );
  }
}
