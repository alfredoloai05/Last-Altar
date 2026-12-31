import 'dart:math' as math;

import 'package:flame/game.dart' show GameWidget;
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/gestures.dart'
    show DragStartBehavior, PointerScrollEvent;
import 'package:material_ui/material_ui.dart' hide Simulation;
import 'package:flutter/services.dart';
import 'package:last_altar/domain/workshop.dart';
import 'package:last_altar/game/simulation.dart';
import 'package:last_altar/render/scene.dart';

import 'field_lessons.dart';
import 'first_night.dart';
import 'hud_kit.dart';
import 'minimap.dart';
import 'relics.dart';
import 'venue.dart';
import 'vow_actions.dart';

part 'hud_combat.dart';
part 'hud_guide.dart';
part 'hud_ornaments.dart';
part 'hud_panels.dart';

/// The world stays at device resolution. Only the HUD scales to fit the
/// safe rectangle, so touches on the ground remain in Flame coordinates.
class GameHud extends StatefulWidget {
  const GameHud({
    super.key,
    required this.sim,
    required this.scene,
    required this.refresh,
    required this.onPanel,
    required this.onSpeed,
    required this.speed,
    required this.onPause,
    this.worldKey,
    this.onAttack,
    this.onBuilt,
    this.onEffect,
    this.houseRequest = 0,
    this.onResident,
    this.onPost,
  });

  final GlobalKey? worldKey;
  final int houseRequest;
  final ValueChanged<Settler>? onResident;
  final ValueChanged<Structure>? onPost;
  final Simulation sim;
  final AltarScene scene;
  final ValueListenable<int> refresh;
  final ValueChanged<String> onPanel;
  final ValueChanged<int> onSpeed;
  final int speed;
  final ValueChanged<bool> onPause;
  final VoidCallback? onAttack, onBuilt;
  final ValueChanged<String>? onEffect;

  @override
  State<GameHud> createState() => _GameHudState();
}

enum _Sheet { commands, help, night, home, dismantle, fuse }

class _GameHudState extends State<GameHud> {
  _Sheet? _sheet;
  String? _tool;
  Structure? _selection;
  double _baseZoom = 1;
  Offset? _pinnedWorld;
  bool _paletteOpen = true;
  bool _firstDefensePlaced = false;
  bool _shortcutsOpen = false;
  bool _pinnedSpells = false;
  void _toggleSpells() => setState(() => _pinnedSpells = !_pinnedSpells);
  void _togglePlans() => setState(() => _paletteOpen = !_paletteOpen);
  void _hideGuide() =>
      setState(() => sim.setOutingHidden(true, announce: true));
  void _unpinGoal() => setState(() => sim.pinVow(null));

  void _beginTrip() {
    _stop();
    sim.startTrip();
    setState(() {});
  }

  int _category = 0;
  final Set<LogicalKeyboardKey> _held = {};
  final _keys = FocusNode(
    debugLabel: 'Controles de campaña',
    skipTraversal: true,
  );
  Simulation get sim => widget.sim;
  AltarScene get scene => widget.scene;
  bool get _canAct =>
      !sim.over && !sim.showingBoss && sim.respawn <= 0 && sim.choices.isEmpty;

  @override
  void initState() {
    super.initState();
    widget.refresh.addListener(_validateSelection);
  }

  @override
  void didUpdateWidget(GameHud oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.houseRequest != oldWidget.houseRequest && !sim.inDungeon) {
      _category = _groups.indexWhere((g) => g.types.contains('house'));
      _toolMode('house');
    }
    if (oldWidget.refresh != widget.refresh) {
      oldWidget.refresh.removeListener(_validateSelection);
      widget.refresh.addListener(_validateSelection);
    }
  }

  void _validateSelection() {
    if ((_tool != null || _selection != null) &&
        (sim.respawn > 0 || sim.showingBoss || sim.over)) {
      _toolMode(null);
    }
    if (!_canAct && sim.charging) sim.cancelCharge();
    final s = _selection ?? scene.relocating;
    if ((s != null && (s.hp <= 0 || !sim.structures.contains(s))) ||
        (sim.inDungeon && (_tool != null || s != null))) {
      _toolMode(null);
    }
  }

  @override
  void dispose() {
    sim.cancelCharge();
    widget.refresh.removeListener(_validateSelection);
    _keys.dispose();
    super.dispose();
  }

  void _stop() {
    sim.cancelCharge();
    _held.clear();
    sim.move(0, 0);
  }

  void _show(_Sheet? sheet) {
    _stop();
    _shortcutsOpen = false;
    if ((_sheet == null) != (sheet == null)) widget.onPause(sheet != null);
    setState(() => _sheet = sheet);
  }

  void _panel(String name, {Settler? resident, Structure? post}) {
    _stop();
    if (_shortcutsOpen) setState(() => _shortcutsOpen = false);
    final action = sim.noticeAction;
    if (action != null &&
        (action.target.route == name ||
            name == 'equipment' && action.opensBag)) {
      sim.dismissNotice();
    }
    if (_sheet != null) _show(null);
    if (post != null && widget.onPost != null) {
      widget.onPost!(post);
    } else if (resident != null && widget.onResident != null) {
      widget.onResident!(resident);
    } else {
      widget.onPanel(name);
    }
  }

  bool get _canStrike =>
      _canAct && _sheet == null && _tool == null && _selection == null;

  void _strike({bool charged = false}) {
    if (!_canStrike) {
      sim.cancelCharge();
      return;
    }
    if (charged ? sim.releaseCharge() : sim.attack()) {
      final swing = sim.shots.reversed.whereType<HeroStrike>().firstOrNull;
      if (swing != null && swing.landed && sim.extra['haptics'] != false) {
        if (swing.execution || swing.charged && swing.weapon == 'Martillo') {
          HapticFeedback.heavyImpact();
        } else if (swing.heavy) {
          HapticFeedback.mediumImpact();
        } else {
          HapticFeedback.lightImpact();
        }
      }
      widget.onAttack?.call();
      setState(() {});
    }
  }

  void _drink() {
    final before = sim.extra['drinks'];
    sim.potion();
    if (sim.extra['drinks'] != before) widget.onEffect?.call('sip');
  }

  void _cast(int slot) {
    final before = sim.extra['casts'];
    sim.cast(slot);
    if (sim.extra['casts'] == before) return;
    widget.onEffect?.call(switch (sim.abilities[slot]) {
      'Escarcha' => 'frost',
      'Pira' => 'flame',
      'Rayo' || 'Cadena' || 'Tempestad' => 'bolt',
      'Corte' => 'cut',
      'Jardín' || 'Bálsamo' || 'Apoteosis' => 'gain',
      _ => 'rift',
    });
  }

  void _toolMode(String? value, {Structure? moving, bool fromGuide = false}) {
    _stop();
    setState(() {
      _firstDefensePlaced = false;
      _paletteOpen = !fromGuide;
      _shortcutsOpen = false;
      _pinnedWorld = null;
      _selection = null;
      _tool = value;
      scene.relocating = moving;
      scene.preview = value;
      scene.pending = null;
      if (fromGuide) {
        _category = _groups.indexWhere((g) => g.types.contains(value));
        scene.focusBuild(Offset.zero);
      }
    });
  }

  void _place() {
    final tile = scene.pending;
    final tool = _tool;
    if (tile == null || tool == null || !_canAct) return;
    final moving = scene.relocating;
    if (moving != null) {
      if (sim.relocate(moving, tile.dx.round(), tile.dy.round()))
        _toolMode(null);
      return;
    }
    final first = sim.showPreparation && sim.prepStep == PrepStep.defense;
    final ok = sim.build(tool, tile.dx.round(), tile.dy.round());
    if (ok) {
      widget.onBuilt?.call();
      if (sim.extra['haptics'] != false) HapticFeedback.selectionClick();
      setState(() {
        _firstDefensePlaced = first && sim.prepDefense;
        scene.pending = null;
      });
    }
  }

  void _improve(Structure site, {bool fusion = false}) {
    final before = (site.level, site.blessing);
    if (fusion) {
      sim.fuse(site);
    } else {
      sim.upgrade(site);
    }
    if ((site.level, site.blessing) != before) {
      widget.onEffect?.call('gain');
      if (sim.extra['haptics'] != false) HapticFeedback.mediumImpact();
    }
    setState(() {});
  }

  void _tapGround(TapUpDetails tap) {
    if (!_canAct || _sheet != null) return;
    if (_shortcutsOpen) {
      setState(() => _shortcutsOpen = false);
      return;
    }
    if (_tool == null && _selection == null) {
      final foe = scene.enemyAt(tap.localPosition);
      if (foe != null && sim.markEnemy(foe)) {
        setState(() {});
        return;
      }
    }
    final target = scene.preview == null
        ? scene.targetPoint(tap.localPosition)
        : scene.worldPoint(tap.localPosition);
    if (!target.dx.isFinite || !target.dy.isFinite) return;
    final tile = Offset(target.dx.roundToDouble(), target.dy.roundToDouble());
    if (_tool != null && !sim.inDungeon) {
      if (scene.pending == tile) {
        _place();
      } else {
        setState(() {
          scene.pending = tile;
          _paletteOpen = false;
        });
      }
      return;
    }
    final found = sim.inDungeon
        ? null
        : sim.structures
              .where((s) => s.x == tile.dx && s.y == tile.dy)
              .firstOrNull;
    if (found != null) {
      _stop();
      setState(() => _selection = found);
    } else {
      // Never intercept enemy targeting, placement, a building or a deposit.
      final who = _selection == null
          ? scene.residentAt(tap.localPosition)
          : null;
      if (who != null &&
          sim.feature(tile.dx.toInt(), tile.dy.toInt()).isEmpty) {
        _panel('settlement', resident: who);
        return;
      }
      if (_selection != null) setState(() => _selection = null);
      sim.target(target.dx, target.dy);
    }
  }

  void _speed() {
    if (!sim.bossAlive) widget.onSpeed(widget.speed % 3 + 1);
  }

  void _back() {
    if (_sheet != null) {
      _show(null);
    } else if (_shortcutsOpen) {
      setState(() => _shortcutsOpen = false);
    } else if (_tool != null || _selection != null) {
      _toolMode(null);
    } else if (sim.choices.isEmpty) {
      _panel('pause');
    }
  }

  KeyEventResult _key(FocusNode node, KeyEvent e) {
    if (!node.hasFocus || sim.choices.isNotEmpty || sim.over)
      return KeyEventResult.ignored;
    final k = e.logicalKey;
    if (sim.showingBoss && e is KeyDownEvent) {
      sim.skipAnnouncement();
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.escape && e is KeyDownEvent) {
      _back();
      return KeyEventResult.handled;
    }
    if (!_canAct || _sheet != null) return KeyEventResult.ignored;
    final movement = <LogicalKeyboardKey, Offset>{
      LogicalKeyboardKey.keyW: Offset(0, -1),
      LogicalKeyboardKey.arrowUp: Offset(0, -1),
      LogicalKeyboardKey.keyS: Offset(0, 1),
      LogicalKeyboardKey.arrowDown: Offset(0, 1),
      LogicalKeyboardKey.keyA: Offset(-1, 0),
      LogicalKeyboardKey.arrowLeft: Offset(-1, 0),
      LogicalKeyboardKey.keyD: Offset(1, 0),
      LogicalKeyboardKey.arrowRight: Offset(1, 0),
    };
    if (movement.containsKey(k)) {
      if (_tool != null) {
        if (e is! KeyUpEvent) {
          final d = _isoDirection(movement[k]!);
          scene.focusBuild(scene.viewFocus + d);
          _surveyControls();
        }
        return KeyEventResult.handled;
      }
      if (e is KeyUpEvent) {
        _held.remove(k);
      } else {
        _held.add(k);
      }
      final direction = _isoDirection(
        _held.fold<Offset>(Offset.zero, (a, b) => a + movement[b]!),
      );
      sim.move(direction.dx, direction.dy);
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.keyK && _canStrike) {
      if (e is KeyDownEvent) sim.beginCharge();
      if (e is KeyUpEvent) _strike(charged: true);
      return KeyEventResult.handled;
    }
    if (e is! KeyDownEvent) return KeyEventResult.ignored;
    const digits = [
      LogicalKeyboardKey.digit1,
      LogicalKeyboardKey.digit2,
      LogicalKeyboardKey.digit3,
      LogicalKeyboardKey.digit4,
    ];
    final i = digits.indexOf(k);
    if (i >= 0) {
      if (i < sim.abilities.length) _cast(i);
    } else if (k == LogicalKeyboardKey.keyB && !sim.inDungeon) {
      _toolMode(_tool == null ? 'archer' : null);
      _category = 0;
    } else if (k == LogicalKeyboardKey.keyM) {
      _panel('map');
    } else if (k == LogicalKeyboardKey.keyI) {
      _panel('equipment');
    } else if (k == LogicalKeyboardKey.keyC) {
      _panel('pets');
    } else if (k == LogicalKeyboardKey.keyT) {
      _panel('trade');
    } else if (k == LogicalKeyboardKey.keyJ) {
      _strike();
    } else if ((k == LogicalKeyboardKey.shiftLeft ||
            k == LogicalKeyboardKey.shiftRight) &&
        _canStrike) {
      sim.dodge();
    } else if (k == LogicalKeyboardKey.keyQ) {
      _drink();
    } else if (k == LogicalKeyboardKey.space) {
      sim.block();
    } else if (k == LogicalKeyboardKey.enter && _tool != null) {
      _place();
    } else if (k == LogicalKeyboardKey.keyF) {
      _speed();
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  void _centerSite(Offset? point) {
    setState(() {
      scene.focusBuild(point);
      scene.pending = null;
      _pinnedWorld = null;
    });
  }

  void _frame(Offset point, double zoom, {Offset? anchor}) {
    if (_sheet != null || !_canAct) return;
    if (_tool == null) {
      scene.zoom = zoom;
    } else {
      scene.surveyFrom(anchor ?? scene.worldPoint(point), point, zoom);
      _surveyControls();
    }
  }

  // Keep the blueprint, but never leave a confirmation for an invisible site.
  void _surveyControls() {
    final tile = scene.pending;
    final size = context.size;
    final offscreen =
        tile != null &&
        size != null &&
        !(Offset.zero & size).contains(scene.worldToScreen(tile));
    if (_paletteOpen || offscreen) {
      setState(() {
        _paletteOpen = false;
        if (offscreen) scene.pending = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    scene.reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Focus(
      focusNode: _keys,
      autofocus: true,
      onKeyEvent: _key,
      onFocusChange: (hasFocus) {
        if (!hasFocus && (_held.isNotEmpty || sim.charging)) _stop();
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            key: widget.worldKey,
            child: GameWidget(game: scene, autofocus: false),
          ),
          if (!scene.photographing)
            Listener(
              onPointerSignal: (e) {
                if (e is PointerScrollEvent) {
                  _frame(
                    e.localPosition,
                    scene.zoom * (e.scrollDelta.dy < 0 ? 1.1 : .9),
                  );
                }
              },
              child: GestureDetector(
                key: const ValueKey('world-tap'),
                behavior: HitTestBehavior.opaque,
                onTapUp: _tapGround,
                dragStartBehavior: DragStartBehavior.down,
                onScaleStart: (e) {
                  _baseZoom = scene.zoom;
                  _pinnedWorld = _tool == null
                      ? null
                      : scene.worldPoint(e.localFocalPoint);
                },
                onScaleUpdate: (e) {
                  if (e.pointerCount >= 2 || _pinnedWorld != null) {
                    _frame(
                      e.localFocalPoint,
                      _baseZoom * e.scale,
                      anchor: _pinnedWorld,
                    );
                  }
                },
                onScaleEnd: (_) => _pinnedWorld = null,
              ),
            ),
          if (!scene.photographing)
            SafeArea(
              child: LayoutBuilder(
                builder: (context, c) {
                  final scale = math.min(
                    1.45,
                    math.min(c.maxHeight / 322, c.maxWidth / 660),
                  );
                  if (scale <= 0) return const SizedBox.shrink();
                  final width = c.maxWidth / scale,
                      height = c.maxHeight / scale;
                  return FittedBox(
                    fit: BoxFit.contain,
                    child: SizedBox(
                      width: width,
                      height: height,
                      child: MediaQuery(
                        data: MediaQuery.of(
                          context,
                        ).copyWith(textScaler: TextScaler.noScaling),
                        child: ValueListenableBuilder<int>(
                          valueListenable: widget.refresh,
                          builder: (context, _, __) => _hud(width, height),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _hud(double w, double h) {
    if (sim.over) return const SizedBox.shrink();
    if (sim.choices.isNotEmpty) {
      return _Choices(
        sim: sim,
        choose: (i) {
          _stop();
          if (i < sim.choices.length) {
            final skill = sim.choosingSkill;
            sim.choose(i);
            if (skill) {
              widget.onEffect?.call('gain');
              if (sim.extra['haptics'] != false)
                HapticFeedback.selectionClick();
            }
          }
          if (mounted) setState(() {});
        },
      );
    }
    final selected = _selection;
    final inspect =
        selected != null && sim.structures.contains(selected) && !sim.inDungeon;
    final building = _tool != null && !sim.inDungeon;
    final boss = sim.units
        .where((u) => u.boss && !u.friendly && u.hp > 0)
        .firstOrNull;
    final down = sim.respawn > 0;
    final threatened = sim.threatened;
    final lowNotice =
        boss != null && sim.noticeAction == null && !building && !inspect;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(left: 9, top: 7, child: _vitals()),
        if (!building && !inspect && !down && !sim.showingBoss)
          Positioned(
            left: 9,
            top: 79,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _fieldGuide(w),
                if (!_shortcutsOpen && _sheet == null)
                  _campaignGuide(threatened),
              ],
            ),
          ),
        // Keep the speed target full size even with a long room or event name.
        Positioned(
          top: 7,
          left: 224,
          right: 239,
          child: Center(child: _clock()),
        ),
        Positioned(
          right: 10,
          top: 6,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (building) ...[
                HudAction(
                  'Centrar en el héroe',
                  Icons.my_location,
                  () => _centerSite(null),
                  tooltip: true,
                ),
                HudAction(
                  'Centrar en el altar',
                  Icons.temple_buddhist,
                  () => _centerSite(Offset.zero),
                  tooltip: true,
                ),
              ],
              if (!building && !inspect)
                Tooltip(
                  message: 'Menú del guardián',
                  child: SizedBox(
                    width: 85,
                    child: HudAction(
                      'Menú',
                      Icons.grid_view_rounded,
                      () => _show(_Sheet.commands),
                    ),
                  ),
                ),
              HudAction(
                'Pausa',
                Icons.pause_rounded,
                () => _panel('pause'),
                tooltip: true,
              ),
              const SizedBox(width: 5),
              Semantics(
                key: const ValueKey('minimap'),
                button: true,
                label: 'Mapa',
                child: GestureDetector(
                  onTap: () => _panel('map'),
                  behavior: HitTestBehavior.opaque,
                  child: RepaintBoundary(child: MiniMap(scene: scene)),
                ),
              ),
            ],
          ),
        ),
        if (boss != null && !sim.showingBoss)
          Positioned(
            top: sim.nightEvent.isNotEmpty ? 65 : 54,
            left: 0,
            right: 0,
            child: IgnorePointer(child: Center(child: _boss(boss))),
          ),
        if (!down && !building && !inspect) ...[
          Positioned(
            key: const ValueKey('stick-slot'),
            left: 12,
            bottom: 12,
            child: _Joystick(sim.move),
          ),
          Positioned(left: 115, bottom: 8, child: _quickTools()),
          Positioned(
            key: const ValueKey('combat-slot'),
            right: 8,
            bottom: 8,
            child: _combat(threatened),
          ),
        ],
        if (!down && building)
          Positioned(left: 8, right: 8, bottom: 7, child: _construction()),
        if (!down && !building && inspect)
          Positioned(left: 8, right: 8, bottom: 7, child: _structure(selected)),
        if (!down && sim.message.isNotEmpty && !sim.showingBoss)
          Positioned(
            top: lowNotice
                ? null
                : boss == null
                ? 71
                : 117,
            bottom: lowNotice ? h * .33 : null,
            left: lowNotice ? w * .30 : w * .19,
            right: lowNotice ? 248 : w * .19,
            child: _notice(),
          ),
        if (down)
          Positioned.fill(
            child: IgnorePointer(
              child: Center(
                child: HudTablet(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 23,
                    vertical: 14,
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (sim.heroFall case final attacker?)
                        Text(
                          'Te derribó $attacker',
                          style: hudLetter(14, hudRose, true),
                        ),
                      Text(
                        'Renaces en ${sim.respawn.ceil()} s',
                        style: hudTitle(24),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Altar al ${(100 * sim.altarHp / sim.altarMax).round().clamp(0, 100)} %',
                        style: hudLetter(14, hudCyan, true),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        if (sim.showingBoss)
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                sim.skipAnnouncement();
                setState(() {});
              },
              child: _bossAnnouncement(boss),
            ),
          ),
        if (_sheet != null) Positioned.fill(child: _overlay(w, h)),
      ],
    );
  }

  Widget _vitals() {
    final style = hudLetter(11, hudCream, true);
    Widget bar(Widget glyph, double value, double max, Color color) => SizedBox(
      height: 16,
      child: Row(
        children: [
          glyph,
          const SizedBox(width: 4),
          SizedBox(width: 78, child: HudMeter(value, max, color)),
          const SizedBox(width: 4),
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '${value.ceil().clamp(0, 1 << 30)} / ${max.ceil()}',
                  style: style,
                ),
              ),
            ),
          ),
        ],
      ),
    );
    return Semantics(
      label: 'Personaje. Salud ${sim.hp.ceil()}. Altar ${sim.altarHp.ceil()}',
      button: true,
      child: GestureDetector(
        onTap: () => _panel('hero'),
        child: HudTablet(
          padding: const EdgeInsets.fromLTRB(4, 3, 5, 4),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 45,
                height: 53,
                child: Stack(
                  children: [
                    RepaintBoundary(
                      child: CustomPaint(
                        size: const Size.square(42),
                        painter: HeroBadge(sim.extra, sim.affinity),
                      ),
                    ),
                    Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      child: Text(
                        'Nv. ${sim.level}',
                        style: hudLetter(11, hudGold, true),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 3),
              SizedBox(
                width: 151,
                child: Column(
                  children: [
                    bar(
                      const Sigil("heart", size: 15),
                      sim.hp,
                      sim.maxHp,
                      const Color(0xFFE3495F),
                    ),
                    bar(
                      const SkillArt("Rayo", size: 15),
                      sim.energy,
                      sim.maxEnergy,
                      const Color(0xFF2CC1CE),
                    ),
                    bar(
                      const Sigil("flame", size: 15),
                      sim.altarHp,
                      sim.altarMax,
                      const Color(0xFFE5B04E),
                    ),
                    const SizedBox(height: 2),
                    HudMeter(
                      sim.xp,
                      sim.xpNext,
                      const Color(0xFFAC8AE5),
                      height: 3,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _clock() {
    final t = math.max(0, sim.phaseLeft.ceil());
    final phase = sim.inDungeon
        ? 'Sala ${sim.room} / 3'
        : sim.night
        ? 'Noche ${sim.day}'
        : 'Día ${sim.day}';
    final subtitle = sim.inDungeon
        ? 'Exterior en pausa'
        : '${t ~/ 60}:${(t % 60).toString().padLeft(2, '0')}';
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Semantics(
              label: '$phase. $subtitle',
              child: HudTablet(
                padding: const EdgeInsets.only(
                  left: 9,
                  right: 12,
                  top: 4,
                  bottom: 4,
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      sim.inDungeon
                          ? Icons.blur_circular
                          : sim.night
                          ? Icons.nightlight_round
                          : Icons.wb_sunny,
                      color: hudGold,
                      size: 21,
                    ),
                    const SizedBox(width: 8),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(phase, style: hudTitle(17, hudCream)),
                        Text(subtitle, style: hudLetter(11, hudGold, true)),
                        if (!sim.inDungeon &&
                            sim.night &&
                            sim.nightEvent.isNotEmpty)
                          Text(
                            sim.nightEvent,
                            style: hudLetter(10, hudRose, true),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 3),
        HudAction(
          'Velocidad',
          Icons.fast_forward,
          sim.bossAlive ? null : _speed,
          tooltip: true,
          content: Text(
            '${sim.bossAlive ? 1 : widget.speed}×',
            style: hudTitle(18),
          ),
        ),
        if (!sim.night &&
            !sim.inDungeon &&
            _tool == null &&
            _selection == null &&
            sim.respawn <= 0)
          HudAction(
            'Anochecer',
            Icons.nightlight_round,
            () => _show(_Sheet.night),
            tooltip: true,
          ),
      ],
    );
  }

  Widget _boss(Unit boss) {
    final exposed = boss.coreOpen;
    final cue = boss.siegeCue;
    return SizedBox(
      width: 212,
      child: HudTablet(
        highlight: exposed,
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        Row(
          children: [
            SizedBox.square(
              dimension: 32,
              child: RepaintBoundary(
                child: bossPortrait(
                  boss.type,
                  enraged: boss.enraged,
                  charged: exposed,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      boss.enraged
                          ? '${boss.title} · Furia'
                          : boss.phase == 2
                          ? '${boss.title} · II'
                          : boss.title,
                      style: hudTitle(14, boss.enraged ? hudRose : hudCream),
                    ),
                  ),
                  const SizedBox(height: 2),
                  HudMeter(
                    boss.hp,
                    boss.maxHp,
                    boss.enraged ? hudRose : const Color(0xFFB74CDF),
                    height: 6,
                  ),
                  if (exposed || cue != null) ...[
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        cue ?? 'Vulnerable · Tus ataques ×2,1',
                        style: hudLetter(11, hudGold, true),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bossAnnouncement(Unit? boss) {
    // An old save can carry only the announcement text. Keep it readable
    // without inferring a portrait from a translated name.
    final type = sim.announcedBoss ?? boss?.type;
    final defeated = boss == null || boss.type != type;
    final siege = Siege.byType[type];
    final hint = defeated
        ? siege == null
              ? 'Jefes derrotados en esta partida · ${sim.bosses}'
              : '${siege.spoils} · Jefes derrotados en esta partida · ${sim.bosses}'
        : siege?.advice ??
              switch (type) {
                'minotaur' => 'Sal de la zona marcada antes de la embestida.',
                'hydra' => 'Se regenera al atacar. Usa fuego.',
                _ => '',
              };
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xDD050815), Color(0x66050815), Color(0xDD050815)],
        ),
      ),
      child: Center(
        child: HudTablet(
          background: hudInk,
          highlight: true,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (type != null) ...[
                SizedBox.square(
                  dimension: 128,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        colors: [
                          defeated
                              ? const Color(0x70FAC75C)
                              : const Color(0x807654CF),
                          const Color(0x0009172C),
                        ],
                      ),
                    ),
                    child: bossPortrait(type),
                  ),
                ),
                const SizedBox(width: 14),
              ],
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 384),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: type == null
                      ? CrossAxisAlignment.center
                      : CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(sim.announcement, style: hudTitle(28)),
                    ),
                    if (hint.isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Text(hint, style: hudLetter(14)),
                    ],
                    const SizedBox(height: 16),
                    Text('Toca para omitir', style: hudLetter(12, hudMuted)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _notice() {
    final action = sim.noticeAction;
    if (action != null) {
      final target = action.target;
      final resident = sim.noticeResident;
      final atForge =
          action == NoticeAction.discovery &&
          sim.latestLegend?.id == hephaestusVow.id &&
          sim.atLegend(hephaestusVow.id);
      return Center(
        child: HudTablet(
          highlight: true,
          padding: const EdgeInsets.fromLTRB(10, 1, 1, 1),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  sim.message,
                  style: hudLetter(13, hudCream, true),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              HudAction.illustrated(
                resident != null
                    ? 'Atender'
                    : atForge
                    ? 'Abrir fragua'
                    : target.label,
                Sigil(atForge ? hephaestusVow.icon : target.glyph, size: 25),
                () => _panel(target.route, resident: resident),
                emphasis: true,
              ),
              HudAction(
                'Ocultar aviso',
                Icons.close,
                () => setState(sim.dismissNotice),
                tooltip: true,
              ),
            ],
          ),
        ),
      );
    }
    return IgnorePointer(
      child: Center(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 150),
          child: DecoratedBox(
            key: ValueKey(sim.message),
            decoration: BoxDecoration(
              color: const Color(0xCF0A1220),
              borderRadius: BorderRadius.circular(5),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              child: Text(
                sim.message,
                style: hudLetter(13, hudCream, true),
                textAlign: TextAlign.center,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _fieldGuide(double width) {
    final buffs = sim.effects;
    final current = sim.pinnedVow == null ? sim.suggestedVow : null;
    final reward = current != null && sim.earned(current);
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: width * .19 - 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!sim.night && !sim.inDungeon && current != null)
            HudAction.illustrated(
              reward ? 'Cobrar' : 'Objetivos',
              Sigil(reward ? 'chest' : 'scroll', size: 23),
              () => _panel('goals'),
              tooltip: !reward,
              emphasis: reward,
              height: 38,
            ),
          if (buffs.isNotEmpty)
            GestureDetector(
              onTap: () => _panel('alchemy'),
              child: HudTablet(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final b in buffs)
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(b, style: hudLetter(11, hudCyan, true)),
                      ),
                  ],
                ),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              ),
            ),
        ],
      ),
    );
  }

  Widget _quickTools() => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (_shortcutsOpen)
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            HudAction.illustrated(
              'Compañeros',
              const Sigil('paw'),
              () => _panel('pets'),
              tooltip: true,
              height: 46,
            ),
            HudAction.illustrated(
              'Alquimia',
              const SkillArt('Poción', size: 30),
              () => _panel('alchemy'),
              tooltip: true,
              height: 46,
            ),
            if (!sim.inDungeon) ...[
              HudAction.illustrated(
                'Comercio',
                const Sigil('market'),
                () => _panel('trade'),
                tooltip: true,
                height: 46,
              ),
              HudAction(
                'Regresar al altar',
                Icons.temple_buddhist,
                () => _show(_Sheet.home),
                tooltip: true,
                height: 46,
              ),
            ],
          ],
        ),
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          HudAction(
            _shortcutsOpen ? 'Cerrar atajos' : 'Más atajos',
            _shortcutsOpen ? Icons.expand_more : Icons.expand_less,
            () => setState(() => _shortcutsOpen = !_shortcutsOpen),
            selected: _shortcutsOpen,
            tooltip: true,
            height: 44,
          ),
          HudAction.illustrated(
            'Equipo',
            const Sigil('bag', size: 29),
            () => _panel('equipment'),
            tooltip: true,
            height: 44,
          ),
          const SizedBox(width: 2),
          if (sim.canRide && !sim.inDungeon)
            HudAction.illustrated(
              sim.mounted ? 'Desmontar' : 'Montura',
              SizedBox.square(
                dimension: 32,
                child: RepaintBoundary(
                  child: petPortrait('horse', sim.affinity),
                ),
              ),
              sim.ride,
              selected: sim.mounted,
              tooltip: true,
              height: 44,
            ),
          if (sim.inDungeon)
            HudAction('Salir', Icons.logout, () => _show(_Sheet.home))
          else
            HudAction(
              'Construir',
              Icons.construction,
              () => _toolMode(_groups[_category].types.first),
              height: 44,
            ),
        ],
      ),
    ],
  );
}

extension _NoticeTarget on NoticeAction {
  bool get opensBag =>
      this == NoticeAction.equipment || this == NoticeAction.repair;

  ({String route, String label, String glyph}) get target => switch (this) {
    NoticeAction.companions => (
      route: 'pets',
      label: 'Compañeros',
      glyph: 'paw',
    ),
    NoticeAction.trade => (route: 'trade', label: 'Comerciar', glyph: 'market'),
    NoticeAction.equipment => (
      route: 'found',
      label: 'Ver equipo',
      glyph: 'bag',
    ),
    NoticeAction.repair => (route: 'repair', label: 'Ver arma', glyph: 'tools'),
    NoticeAction.settlement => (
      route: 'settlement',
      label: 'Refugio',
      glyph: 'temple',
    ),
    NoticeAction.discovery => (
      route: 'discovery',
      label: 'Leyendas',
      glyph: 'scroll',
    ),
    NoticeAction.alchemy => (
      route: 'alchemy',
      label: 'Alquimia',
      glyph: 'ritual',
    ),
  };
}
