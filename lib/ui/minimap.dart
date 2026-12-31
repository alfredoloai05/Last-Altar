import 'dart:math' as math;

import 'package:flutter/widgets.dart' hide Simulation;
import 'package:last_altar/game/simulation.dart' show Exploration;
import 'package:last_altar/render/scene.dart';

import 'bronze.dart';
import 'hud_kit.dart';

/// The overworld follows the hero. A dungeon is small enough to keep the
/// entire room on the chart, including the exit behind the player.
class MiniMap extends StatelessWidget {
  const MiniMap({super.key, required this.scene});
  final AltarScene scene;

  @override
  Widget build(BuildContext context) {
    final sim = scene.sim;
    final focus = scene.viewFocus;
    final cx = sim.inDungeon ? 0 : focus.dx.round();
    final cy = sim.inDungeon ? 0 : focus.dy.round();
    final pan = sim.inDungeon
        ? Offset.zero
        : mapProjection(cx - focus.dx, cy - focus.dy);
    return SizedBox(
      width: 92,
      height: 79,
      child: Bronze(
        active: true,
        inset: const EdgeInsets.all(1),
        ClipPath.shape(
          shape: const BeveledRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(5)),
          ),
          child: Stack(
            alignment: Alignment.center,
            fit: StackFit.expand,
            children: [
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    radius: .8,
                    colors: [Color(0xff30455E), Color(0xff040B1C)],
                  ),
                ),
              ),
              Positioned.fill(
                left: -4,
                right: -4,
                top: -2,
                bottom: -2,
                child: Transform.translate(
                  offset: pan,
                  child: RepaintBoundary(
                    child: CustomPaint(painter: _Landscape(scene, cx, cy)),
                  ),
                ),
              ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    radius: .75,
                    colors: [Color(0x00070C1C), Color(0xBD040819)],
                    stops: [.36, 1],
                  ),
                ),
              ),
              if (sim.night && !sim.inDungeon)
                const ColoredBox(color: Color(0x420C1448)),
              CustomPaint(painter: _Markers(scene)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Record the terrain once when entering a cell, then pan the existing layer.
/// Units move in the separate foreground. Only the cell beneath the hero can
/// be harvested, and the dungeon's treasure appears after the final kill.
class _Landscape extends CustomPainter {
  _Landscape(this.scene, this.cx, this.cy)
    : revision = _revision(scene, cx, cy);
  final AltarScene scene;
  final int cx, cy, revision;

  static int _revision(AltarScene scene, int x, int y) {
    final s = scene.sim;
    if (s.inDungeon) {
      return Object.hash(scene.mapArtReady, s.room, s.feature(0, -3));
    }
    return Object.hash(
      scene.mapArtReady,
      s.day,
      s.affinity,
      s.extra['style'],
      s.revealed(x, y) ? s.feature(x, y) : null,
      Object.hashAll(s.portals),
      Object.hashAll(
        s.structures
            .where((e) => e.hp > 0)
            .map((e) => (e.type, e.x, e.y, e.level)),
      ),
    );
  }

  @override
  bool shouldRepaint(_Landscape old) =>
      old.scene != scene ||
      old.cx != cx ||
      old.cy != cy ||
      old.revision != revision;

  @override
  void paint(Canvas c, Size size) {
    c.translate(size.width / 2, size.height / 2);
    scene.paintMapTerrain(c, cx, cy);
  }
}

class _Markers extends CustomPainter {
  _Markers(this.scene) : stationary = _snapshot(scene);
  final AltarScene scene;
  final Object? stationary;

  // In an empty field a HUD pulse need not repaint even the foreground.
  static Object? _snapshot(AltarScene scene) {
    final s = scene.sim;
    if (s.units.isNotEmpty || guardMarkers(s).isNotEmpty) return null;
    return (
      scene.mapArtReady,
      s.inDungeon,
      s.x,
      s.y,
      s.facingX,
      s.facingY,
      s.targetX,
      s.targetY,
      scene.viewFocus,
      scene.pending,
      scene.preview,
    );
  }

  @override
  bool shouldRepaint(_Markers old) =>
      stationary == null || old.scene != scene || old.stationary != stationary;

  @override
  void paint(Canvas c, Size size) {
    final sim = scene.sim;
    final center = size.center(Offset.zero);
    final focus = scene.viewFocus;
    final sx = sim.inDungeon ? 0.0 : focus.dx;
    final sy = sim.inDungeon ? 0.0 : focus.dy;
    Offset at(num x, num y) => center + mapProjection(x - sx, y - sy);
    final p = Paint();
    final area = Offset.zero & size;
    if (!sim.inDungeon) {
      final home = at(0, 0);
      if (!area.deflate(5).contains(home) || home.dy < 10) {
        final d = home - center;
        final t = math.min(
          (center.dx - 9) / d.dx.abs(),
          (center.dy - 9) / d.dy.abs(),
        );
        final pos = center + d * t;
        final head = Path()
          ..moveTo(8, 0)
          ..lineTo(4, 3)
          ..lineTo(4, -3)
          ..close();
        c.save();
        c.translate(pos.dx, pos.dy);
        c.rotate(d.direction);
        c.drawCircle(Offset.zero, 5.5, p..color = hudInk);
        c.drawPath(head, p..color = hudGold);
        c.restore();
        scene.paintMapBeacon(c, pos);
      }
    }
    final tx = sim.targetX, ty = sim.targetY;
    if (tx != null && ty != null && sim.revealed(tx.round(), ty.round())) {
      final pos = at(tx, ty);
      c.drawRect(
        Rect.fromLTWH(pos.dx - .5, pos.dy - 9, 1, 9),
        p..color = hudCream,
      );
      c.drawRect(Rect.fromLTWH(pos.dx, pos.dy - 9, 5, 3), p..color = hudGold);
    }
    // At most one ordinary hostile per small area. Keep the boss visible
    // without redrawing the same pixels hundreds of times during a siege.
    final plotted = <(int, int)>{};
    final bosses = <Offset>[];
    final diamond = Path()
      ..moveTo(0, -2.1)
      ..lineTo(2.1, 0)
      ..lineTo(0, 2.1)
      ..lineTo(-2.1, 0)
      ..close();
    void badge(Path shape, Color color) {
      c.drawPath(
        shape,
        p
          ..color = hudInk
          ..strokeWidth = 1.5
          ..strokeJoin = StrokeJoin.round
          ..style = PaintingStyle.stroke,
      );
      c.drawPath(
        shape,
        p
          ..color = color
          ..style = PaintingStyle.fill,
      );
    }

    final shield = Path()
      ..moveTo(-1.9, -2)
      ..lineTo(1.9, -2)
      ..lineTo(1.7, .5)
      ..lineTo(0, 2.2)
      ..lineTo(-1.7, .5)
      ..close();
    for (final guard in guardMarkers(sim)) {
      final q = at(guard.x, guard.y);
      if (area.contains(q)) {
        badge(shield.shift(q), guard.atRisk ? hudGold : hudCyan);
      }
    }
    for (final u in sim.units) {
      if (u.hp <= 0) continue;
      final q = at(u.x, u.y);
      if (!area.contains(q)) continue;
      if (u.friendly) {
        badge(shield.shift(q), hudCyan);
        continue;
      }
      if (!sim.revealed(u.x.round(), u.y.round())) continue;
      if (u.boss) {
        bosses.add(q);
      } else if (plotted.add((q.dx ~/ 4, q.dy ~/ 4))) {
        badge(diamond.shift(q), const Color(0xFFFF4B4A));
      }
    }
    for (final pos in bosses) {
      final crown = Path()
        ..moveTo(-4, -3)
        ..lineTo(-1.5, -.5)
        ..lineTo(0, -4)
        ..lineTo(1.5, -.5)
        ..lineTo(4, -3)
        ..lineTo(3, 2.5)
        ..lineTo(-3, 2.5)
        ..close();
      badge(crown.shift(pos), const Color(0xFFFF415B));
      c.drawRect(
        Rect.fromCenter(center: pos.translate(0, 1), width: 4, height: 1),
        p..color = hudGold,
      );
    }
    if (scene.preview != null) {
      final tile = scene.pending;
      final aim = tile == null ? center : at(tile.dx, tile.dy);
      c.drawRect(
        Rect.fromCenter(center: aim, width: 7, height: 7),
        Paint()
          ..color = hudGold
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
    }
    final hero = at(sim.x, sim.y);
    c.save();
    c.translate(hero.dx, hero.dy);
    c.rotate(mapProjection(sim.facingX, sim.facingY).direction);
    final arrow = Path()
      ..moveTo(4.6, 0)
      ..lineTo(-3.4, 3.1)
      ..lineTo(-1.9, 0)
      ..lineTo(-3.4, -3.1)
      ..close();
    badge(arrow, const Color(0xFFFFFFFF));
    c.drawPath(
      Path()
        ..moveTo(3, 0)
        ..lineTo(-2.5, 2.2)
        ..lineTo(-1.2, 0)
        ..close(),
      p..color = hudCyan,
    );
    c.restore();
  }
}
