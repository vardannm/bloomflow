import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'audio.dart';
import 'grove.dart';

const gold = Color(0xffffcb61),
    blue = Color(0xff52dcff),
    violet = Color(0xffc8b3ff),
    ink = Color(0xff092430),
    cream = Color(0xfffff5db);
// Keep pair colors separate from the gold/blue dial faces and the
// sun and moon buds. The same pair index colors its vine and both tags.
const _vineAccents = [
  Color(0xff83e79d), // mint
  Color(0xffff9366), // tangerine
  Color(0xffe694ff), // orchid
];
Color _vineAccent(int index) => _vineAccents[index % _vineAccents.length];

const pad = 91.0, topPad = 22.0;
Offset cell(int p) => Offset((p % 10) * 100.0 - 50, (p ~/ 10) * 100.0 - 50);
Offset direction(int a, int b) => (cell(b) - cell(a)) / 100;
Offset emitter(Grove l, Position s, bool wet) {
  final p = cell(l.source(s, wet));
  return p +
      (wet
          ? const Offset(0, 4)
          : s.night
          ? const Offset(4, 0)
          : const Offset(-4, 0));
}

// Offsets are tied to the axis, not the travel direction. Opposing
// currents therefore stay on different lanes as well.
Offset lane(Offset d, bool wet, bool shared) {
  final amount = shared ? (wet ? 12.0 : -12.0) : 0.0;
  return d.dx == 0 ? Offset(amount, 0) : Offset(0, amount);
}

Paint fill(Color c) => Paint()..color = c;
Paint line(Color c, double w) => fill(c)
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;
Paint shade(Rect r, Color a, Color b) => Paint()
  ..shader = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [a, b],
  ).createShader(r);

// How the board changes from one position to the next. Times are in cells:
// a stream takes one unit to cross a cell. During the lead the turned dials
// rotates and streams the move cut off fade out. Then the new streams flow
// out from where they changed. A bud that blooms opens once both streams
// reach it, and light or water continues past it only after that.
class Motion {
  final Position before, after;
  final double lead;
  late final FlowMap light, water, oldLight, oldWater;
  // Start time of each segment the move added. Missing means it was
  // already there.
  final _start = <bool, Map<Edge, double>>{false: {}, true: {}};
  // Flower index to the time it opens, for flowers that bloom on this move.
  final blooms = <int, double>{};
  double end = 0;

  Motion.still(Grove l, Position s) : this(l, s, s);

  Motion(Grove l, this.before, this.after, {this.lead = 0}) {
    light = l.trace(after, false);
    water = l.trace(after, true);
    oldLight = before == after ? light : l.trace(before, false);
    oldWater = before == after ? water : l.trace(before, true);
    if (before != after) _time(l);
  }

  bool get _skyChanged => before.night != after.night;

  // For each segment, the segments whose stream continues into it.
  final _feeders = <bool, Map<Edge, List<Edge>>>{false: {}, true: {}};

  void _time(Grove l) {
    for (final wet in [false, true]) {
      final paths = (wet ? water : light).paths, present = paths.toSet();
      for (final e in paths) {
        final (p, q) = e;
        final d = Grove.steps.indexOf(q - p);
        for (final next in l.onward(after, wet, q, d)) {
          final f = (q, q + Grove.steps[next]);
          if (present.contains(f)) (_feeders[wet]![f] ??= []).add(e);
        }
      }
    }
    for (final wet in [false, true]) {
      // Sunlight and moonlight differ, so after a sky switch every light
      // segment is new even where it follows the old path.
      final old = !wet && _skyChanged
          ? const <Edge>{}
          : (wet ? oldWater : oldLight).paths.toSet();
      for (final e in (wet ? water : light).paths) {
        if (!old.contains(e)) _start[wet]![e] = double.infinity;
      }
    }
    final fresh = [
      for (var k = 0; k < l.flowers.length; k++)
        if ((after.grown & ~before.grown) >> k & 1 == 1) k,
    ];
    // Relax until nothing gets earlier. Times only decrease, in whole
    // cells from the lead, so this stops.
    for (var changed = true; changed;) {
      changed = false;
      for (final k in fresh) {
        final at = math.max(
          reach(false, l.flowers[k]),
          l.needsWater ? reach(true, l.flowers[k]) : double.negativeInfinity,
        );
        if (blooms[k] != at) {
          blooms[k] = at;
          changed = true;
        }
      }
      for (final wet in [false, true]) {
        final starts = _start[wet]!, source = l.source(after, wet);
        for (final e in starts.keys.toList()) {
          final p = e.$1, k = l.flowers.indexOf(p);
          // Starts once a stream heading into it has crossed the cell before.
          var from = p == source ? 0.0 : double.infinity;
          for (final f in _feeders[wet]![e] ?? const <Edge>[]) {
            from = math.min(from, start(wet, f) + 1);
          }
          if (blooms.containsKey(k)) from = math.max(from, blooms[k]!);
          final time = math.max(lead, from);
          if (time < starts[e]!) {
            starts[e] = time;
            changed = true;
          }
        }
      }
    }
    end = lead;
    for (final times in [
      ..._start.values.map((m) => m.values),
      blooms.values,
    ]) {
      for (final time in times) {
        if (time.isFinite) end = math.max(end, time + 1);
      }
    }
  }

  // When a stream has fully arrived at a cell: minus infinity if it was
  // already there, infinity if it never gets there.
  double reach(bool wet, int cell) {
    var best = double.infinity;
    for (final e in (wet ? water : light).paths) {
      if (e.$2 != cell) continue;
      final start = _start[wet]![e];
      if (start == null) return double.negativeInfinity;
      best = math.min(best, start + 1);
    }
    return best;
  }

  double start(bool wet, Edge e) => _start[wet]![e] ?? double.negativeInfinity;

  // How much of a segment to draw at time t, from 0 to 1.
  double shown(bool wet, Edge e, double t) =>
      (t - start(wet, e)).clamp(0.0, 1.0);

  bool reached(bool wet, int cell, double t) => reach(wet, cell) <= t;

  // Old segments the move took away, which fade during the lead.
  Iterable<Edge> removed(bool wet) {
    if (!wet && _skyChanged) return oldLight.paths;
    final now = (wet ? water : light).paths.toSet();
    return (wet ? oldWater : oldLight).paths.where((e) => !now.contains(e));
  }

  double fade(double t) => lead == 0 ? 0 : 1 - (t / lead).clamp(0.0, 1.0);
  double turn(double t) => lead == 0 ? 1 : (t / lead).clamp(0.0, 1.0);
}

class GardenPainter extends CustomPainter {
  final Grove l;
  final Position s;
  final FlowMap light, water;
  final int? hint;
  final Animation<double> pulse, flow;
  final List<Animation<double>> growth;
  final Color leaf;
  final Motion motion;
  GardenPainter(
    this.l,
    this.s,
    this.hint,
    this.pulse,
    this.growth,
    this.leaf,
    this.motion,
    this.flow,
  ) : light = motion.light,
      water = motion.water,
      super(repaint: Listenable.merge([pulse, flow, ...growth]));
  late Canvas c;
  late double board;
  late Rect grid;
  double get t => flow.value * motion.end;
  Color get ray => s.night ? violet : gold;
  void circle(Offset p, double r, Color color) =>
      c.drawCircle(p, r, fill(color));
  void at(Offset p, void Function() draw) {
    c.save();
    c.translate(p.dx, p.dy);
    draw();
    c.restore();
  }

  void pill(Rect r, double radius, Paint paint) =>
      c.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(radius)), paint);
  void glow(Offset o, double r, Color color) {
    c.drawCircle(
      o,
      r,
      Paint()
        ..shader = RadialGradient(
          colors: [color.withValues(alpha: .48), color.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: o, radius: r)),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    c = canvas;
    board = l.n * 100.0;
    c.save();
    c.scale(size.width / (board + 2 * pad));
    c.translate(pad, topPad);
    grid = Rect.fromLTWH(0, 0, board, board);
    pill(
      grid.inflate(10).shift(const Offset(0, 7)),
      27,
      fill(const Color(0xff051923)),
    );
    pill(grid.inflate(9), 26, fill(ink));
    pill(grid.inflate(8), 25, line(const Color(0xffbd9d61), 3));
    for (int y = 1; y <= l.n; y++) {
      for (int x = 1; x <= l.n; x++) {
        final p = cell(y * 10 + x),
            r = Rect.fromCenter(center: p, width: 98, height: 98);
        pill(
          r,
          10,
          shade(r, Color.lerp(leaf, ink, .35)!, Color.lerp(leaf, ink, .79)!),
        );
        circle(p + const Offset(26, -27), 2, const Color(0xff39605c));
        if ((x * y + y) % 3 == 1)
          at(p + const Offset(-23, 23), () {
            c.scale(.38);
            leaves(.23);
          });
      }
    }
    // Vines sit under the streams. One brightens while its dials turn.
    final changed = motion.before.bits ^ motion.after.bits;
    for (final (index, (a, b)) in l.links.indexed) {
      final busy = changed >> a & 1 == 1;
      vine(
        cell(l.controls[a]),
        cell(l.controls[b]),
        _vineAccent(index),
        busy ? math.sin(math.pi * motion.turn(t)) : 0,
      );
    }
    // Streams the move cut off fade while the dial turns, then the new ones
    // flow out from where they changed.
    final fade = motion.fade(t);
    if (fade > 0) {
      final was = motion.oldWater.edges.intersection(motion.oldLight.edges);
      for (final wet in [true, false]) {
        for (final e in motion.removed(wet)) {
          segment(e, wet, motion.before, was, 1, fade);
        }
      }
    }
    final shared = water.edges.intersection(light.edges);
    for (final wet in [true, false]) {
      for (final e in (wet ? water : light).paths) {
        final shown = motion.shown(wet, e, t);
        if (shown > 0) segment(e, wet, s, shared, shown, 1);
      }
    }
    for (final p in l.rocks) {
      at(cell(p), () {
        c.drawOval(const Rect.fromLTWH(-35, 1, 70, 32), fill(ink));
        c.drawPath(
          Path()
            ..moveTo(-34, 4)
            ..lineTo(-20, -22)
            ..lineTo(7, -30)
            ..lineTo(30, -6)
            ..lineTo(34, 14)
            ..lineTo(10, 27)
            ..lineTo(-26, 20)
            ..close(),
          shade(
            const Rect.fromLTWH(0, -29, 0.1, 56),
            const Color(0xff91a59a),
            const Color(0xff334757),
          ),
        );
        c.drawPath(
          Path()
            ..moveTo(-30, 9)
            ..lineTo(11, -9)
            ..lineTo(30, -5)
            ..lineTo(17, 20)
            ..lineTo(3, 25)
            ..close(),
          fill(const Color(0x71506371)),
        );
        c.translate(-6, -17);
        c.scale(.62);
        leaves(1);
      });
    }
    for (var i = 0; i < l.controls.length; i++) {
      at(cell(l.controls[i]), () => dial(i));
    }
    for (var i = 0; i < l.flowers.length; i++) {
      at(cell(l.flowers[i]), () => plant(i));
    }
    for (final (p, type) in l.hazards) {
      at(cell(p), () => hazard(p, type));
    }
    // The resting sky waits faintly on its side of the board, so players can
    // see where its light will come from after a switch.
    if (l.moon != 0) {
      final other = (
        bits: s.bits,
        grown: s.grown,
        night: !s.night,
        awake: s.awake,
        failed: 0,
      );
      final rest = emitter(l, other, false);
      c.saveLayer(
        Rect.fromCircle(center: rest, radius: 40),
        Paint()..color = const Color(0x6b000000),
      );
      circle(rest, 32, other.night ? violet : gold);
      circle(rest, 28, ink);
      at(rest, () => symbol(false, other.night));
      c.restore();
    }
    for (final wet in [true, false]) {
      if (wet && !l.needsWater) continue;
      final source = emitter(l, s, wet);
      final color = wet ? blue : ray;
      glow(source, 46, color);
      circle(source, 32, color);
      circle(source, 28, ink);
      at(source, () => symbol(wet, s.night));
      final data = wet ? water : light;
      for (final (a, b) in data.paths) {
        final d = direction(a, b);
        final side = lane(d, wet, shared.contains(a < b ? (a, b) : (b, a)));
        final first = a == l.source(s, wet);
        final back = data.paths.contains((b, a));
        final end = cell(b);
        if (!grid.contains(end)) continue;
        if (motion.shown(wet, (a, b), t) < 1) continue;
        final shift = math.sin(pulse.value * 2 * math.pi) * (back ? 1 : 3.5);
        final center = first ? source + d * 54 : cell(a) + d * (back ? 39 : 50);
        at(center + side + d * shift, () {
          c.rotate(d.direction);
          final path = Path()
            ..moveTo(-5, -8)
            ..lineTo(5, 0)
            ..lineTo(-5, 8);
          c.drawPath(path, line(const Color(0xf0051927), 10));
          c.drawPath(path, line(Color.lerp(color, Colors.white, .52)!, 5.5));
        });
      }
    }
    c.restore();
  }

  // One step of a stream from cell a to cell b in position [at], drawn up to
  // [shown] of its length with the given opacity.
  void segment(
    Edge e,
    bool wet,
    Position at,
    Set<Edge> shared,
    double shown,
    double alpha,
  ) {
    final (a, b) = e;
    final d = direction(a, b);
    final shift = lane(d, wet, shared.contains(a < b ? (a, b) : (b, a)));
    var start = cell(a), end = cell(b);
    if (a == l.source(at, wet)) start = emitter(l, at, wet);
    if (!grid.contains(end)) end = cell(a) + d * 54;
    final length = (end - start).distance;
    final k = math.min(length * .30, 31.0);
    final from = start + (l.controls.contains(a) ? Offset.zero : shift);
    final to = end + (l.controls.contains(b) ? Offset.zero : shift);
    var path = Path()..moveTo(from.dx, from.dy);
    for (final p in [start + d * k + shift, end - d * k + shift, to]) {
      path.lineTo(p.dx, p.dy);
    }
    if (shown < 1) {
      final metric = path.computeMetrics().first;
      path = metric.extractPath(0, metric.length * shown);
    }
    final color = wet ? blue : (at.night ? violet : gold);
    final core = wet ? const Color(0xffb2faff) : cream;
    c.drawPath(path, line(color.withValues(alpha: .15 * alpha), wet ? 21 : 17));
    c.drawPath(path, line(color.withValues(alpha: alpha), wet ? 11 : 8));
    c.drawPath(path, line(core.withValues(alpha: alpha), 3));
  }

  // A vine between two dials that turn together, gently curved so it does
  // not hide a stream running along the same row or column.
  void vine(Offset a, Offset b, Color accent, double lively) {
    final d = b - a;
    final bend =
        (a + b) / 2 +
        Offset(-d.dy, d.dx) / d.distance * math.min(30.0, d.distance * .16);
    final path = Path()
      ..moveTo(a.dx, a.dy)
      ..quadraticBezierTo(bend.dx, bend.dy, b.dx, b.dy);
    final color = Color.lerp(accent, Colors.white, .3 * lively)!;
    c.drawPath(path, line(const Color(0xc0051923), 12 + 4 * lively));
    c.drawPath(path, line(color, 7 + 2 * lively));
    final metric = path.computeMetrics().first;
    final count = math.max(2, metric.length ~/ 70);
    for (var j = 1; j <= count; j++) {
      final tangent = metric.getTangentForOffset(
        metric.length * j / (count + 1),
      )!;
      at(tangent.position, () {
        c.rotate(-tangent.angle);
        c.scale(1, j.isEven ? 1 : -1);
        c.rotate(-.6);
        final leaf = Path()
          ..moveTo(0, 0)
          ..quadraticBezierTo(5, -11, 17, -11)
          ..quadraticBezierTo(14, -1, 0, 0);
        c.drawPath(leaf, fill(const Color(0xff051923)));
        c.translate(1, -1);
        c.drawPath(leaf, fill(color));
      });
    }
  }

  void symbol(bool wet, bool moon) {
    if (wet) {
      c.drawPath(
        Path()
          ..moveTo(0, -22)
          ..quadraticBezierTo(-29, 13, -7, 20)
          ..quadraticBezierTo(28, 26, 12, -4)
          ..close(),
        shade(const Rect.fromLTWH(-19, -14, 38, 26), cream, blue),
      );
      circle(const Offset(-6, 9), 3, Colors.white);
    } else if (moon) {
      c.drawPath(
        Path.combine(
          PathOperation.difference,
          Path()..addOval(const Rect.fromLTWH(-19, -19, 38, 38)),
          Path()..addOval(const Rect.fromLTWH(-7, -26, 34, 34)),
        ),
        fill(violet),
      );
      circle(const Offset(11, -10), 3, cream);
    } else {
      for (var i = 0; i < 10; i++) {
        c.drawLine(
          Offset.fromDirection(math.pi * i / 5, 17),
          Offset.fromDirection(math.pi * i / 5, 22),
          line(gold, 3),
        );
      }
      circle(Offset.zero, 12, gold);
      circle(Offset.zero, 8, cream);
    }
  }

  void leaves(double a) {
    for (final f in [-1.0, 1.0]) {
      c.save();
      c.scale(f, 1);
      c.drawPath(
        Path()
          ..moveTo(0, 0)
          ..quadraticBezierTo(4, -22, 34, -22)
          ..quadraticBezierTo(31, 2, 0, 0),
        shade(
          const Rect.fromLTWH(0, -20, 29, 20),
          const Color(0xffbee479).withValues(alpha: a),
          const Color(0xff3f9461).withValues(alpha: a),
        ),
      );
      c.restore();
    }
  }

  void dial(int i) {
    final wet = i >= l.mirrors, hue = wet ? blue : gold;
    if (hint == i) c.drawCircle(Offset.zero, 43, line(cream, 4));
    circle(const Offset(0, 4), 37, ink);
    c.drawCircle(
      Offset.zero,
      36,
      shade(const Rect.fromLTWH(-34, -35, 70, 70), cream, hue),
    );
    circle(
      Offset.zero,
      30,
      wet ? const Color(0xff103f59) : const Color(0xff463730),
    );
    for (var k = 0; k < 8; k++) {
      circle(Offset.fromDirection(math.pi * k / 4, 33), 1.7, ink);
    }
    final p = l.controls[i];
    // The other stream passes straight through.
    for (final (a, b) in (wet ? light : water).paths) {
      if (b == p && motion.shown(!wet, (a, b), t) >= 1)
        c.drawLine(
          direction(a, b) * -36,
          direction(a, b) * 36,
          line(wet ? ray : blue, 5),
        );
    }
    final angle = (s.bits >> i & 1) == 1 ? math.pi / 4 : -math.pi / 4;
    final turned = (motion.before.bits ^ motion.after.bits) >> i & 1 == 1;
    final turn = turned ? motion.turn(t) : 1.0;
    c.rotate(angle * (2 * Curves.easeOutBack.transform(turn) - 1));
    const r = Rect.fromLTWH(-38, -8, 76, 16);
    pill(r.inflate(2), 6, fill(ink));
    pill(r, 6, shade(r, cream, hue));
    c.drawLine(
      const Offset(-31, -4),
      const Offset(31, -4),
      line(Colors.white, 2),
    );
    if (wet) {
      circle(Offset.zero, 12, ink);
      c.scale(.42);
      symbol(true, false);
    }
  }

  void hazard(int p, Hazard type) {
    final lit = motion.reached(false, p, t);
    final wet = motion.reached(true, p, t);
    final lost = s.failed == p && flow.value == 1;
    final wave = math.sin(pulse.value * 2 * math.pi);
    const scarlet = Color(0xffff5261);
    if (lost) {
      glow(Offset.zero, 63, scarlet);
      circle(Offset.zero, 43, ink);
      c.drawCircle(Offset.zero, 43 + 2 * wave, line(scarlet, 5));
    } else {
      circle(Offset.zero, 36, ink.withAlpha(210));
    }
    switch (type) {
      case Hazard.frost:
        // Six faceted ice petals with a star of dark veins.
        final edge = lost ? scarlet : const Color(0xff8ae4ef);
        for (var i = 0; i < 6; i++) {
          c.rotate(math.pi / 3);
          final petal = Path()
            ..moveTo(0, -37)
            ..lineTo(12, -17)
            ..lineTo(0, -4)
            ..lineTo(-12, -17)
            ..close();
          c.drawPath(
            petal,
            shade(const Rect.fromLTWH(-12, -37, 24, 31), Colors.white, edge),
          );
          c.drawPath(petal, line(ink, 2));
          c.drawLine(
            const Offset(0, -10),
            const Offset(0, -24),
            line(const Color(0xff36768b), 2.5),
          );
        }
        circle(Offset.zero, 10, edge);
        circle(Offset.zero, 6, ink);
        break;
      case Hazard.poison:
        // A toothed corolla and a skull distinguish this from a pink bud.
        for (var i = 0; i < 8; i++) {
          c.rotate(math.pi / 4);
          c.drawPath(
            Path()
              ..moveTo(-12, -13)
              ..quadraticBezierTo(-18, -26, 0, -39)
              ..lineTo(10, -14)
              ..close(),
            shade(
              const Rect.fromLTWH(-14, -36, 28, 26),
              scarlet,
              const Color(0xff8e153e),
            ),
          );
        }
        circle(Offset.zero, 21, const Color(0xff540e2f));
        circle(const Offset(0, -3), 13, cream);
        pill(const Rect.fromLTWH(-8, 3, 16, 12), 3, fill(cream));
        for (final side in [-1.0, 1.0]) {
          circle(Offset(6 * side, -4), 4.5, ink);
          c.drawLine(Offset(3 * side, 11), Offset(3 * side, 15), line(ink, 2));
        }
        for (final water in [false, true]) {
          if (water ? wet : lit)
            at(Offset(water ? 26 : -26, -26), () {
              circle(Offset.zero, 14, ink);
              c.scale(.52);
              symbol(water, s.night);
            });
        }
        break;
      case Hazard.butterfly:
        final awake =
            !lost && (flow.value == 1 || lit ? s.awake : motion.before.awake);
        for (final side in [-1.0, 1.0]) {
          c.save();
          c.scale(side * (awake ? 1 + .09 * wave : .58), 1);
          c.drawLine(
            const Offset(0, -11),
            const Offset(12, -26),
            line(cream, 2),
          );
          circle(const Offset(12, -26), 3, cream);
          final wing = Path()
            ..moveTo(2, 4)
            ..cubicTo(12, -31, 46, -39, 35, -10)
            ..quadraticBezierTo(33, -2, 23, 1)
            ..cubicTo(43, 21, 12, 35, 2, 10)
            ..close();
          c.drawPath(
            wing,
            shade(
              const Rect.fromLTWH(0, -25, 35, 50),
              awake ? const Color(0xfffff1a0) : const Color(0xffd5baff),
              awake ? const Color(0xffff883a) : const Color(0xff7752bc),
            ),
          );
          c.drawPath(wing, line(cream, 2));
          circle(const Offset(25, -12), 6, ink);
          circle(const Offset(25, -12), 3, cream);
          circle(const Offset(18, 13), 4, ink);
          c.restore();
        }
        c.drawLine(const Offset(0, -10), const Offset(0, 17), line(ink, 10));
        c.drawLine(const Offset(0, -10), const Offset(0, 15), line(cream, 5));
        if (!awake) {
          at(Offset(25, -27 + 2 * wave), () {
            circle(Offset.zero, 16, ink);
            c.drawPath(
              Path()
                ..moveTo(-6, -7)
                ..lineTo(6, -7)
                ..lineTo(-6, 7)
                ..lineTo(6, 7),
              line(cream, 4),
            );
          });
        }
        break;
    }
  }

  void plant(int k) {
    final p = l.flowers[k], moon = l.moonBud(k);
    // A flower that bloomed this move stays a bud until both streams reach it.
    final waiting = growth[k].value == 0 && growth[k].isDismissed;
    final opened = s.grown >> k & 1 == 1 && !waiting;
    final tint = moon ? violet : const Color(0xffff7796);
    at(const Offset(0, 25), () => leaves(1));
    if (opened) {
      final t = growth[k].value;
      final burst = math.sin(t * math.pi);
      glow(Offset.zero, 51 + 36 * burst, gold);
      if (t < 1) {
        final spread = Curves.easeOut.transform(t);
        c.drawCircle(
          Offset.zero,
          22 + 62 * spread,
          line(cream.withValues(alpha: .68 * (1 - t)), 3 * (1 - t)),
        );
        for (int j = 0; j < 15; j++) {
          final o =
              Offset.fromDirection(
                j * 2.4 + k,
                24 + spread * (39 + 13 * (j % 4)),
              ) -
              Offset(0, t * t * 42);
          final color = (j % 3 == 0 ? tint : gold).withValues(alpha: 1 - t);
          at(o, () {
            c.rotate(j + 3 * t);
            final r = (3 + j % 5) * burst;
            if (j.isEven) {
              c.drawOval(
                Rect.fromCenter(center: Offset.zero, width: r, height: 2 * r),
                fill(color),
              );
            } else {
              c.drawLine(Offset(-r, 0), Offset(r, 0), line(color, 2));
              c.drawLine(Offset(0, -r), Offset(0, r), line(color, 2));
            }
          });
        }
      }
      for (var j = 0; j < 10; j++) {
        final f = Curves.easeOutBack.transform(
          ((t - .026 * j) / .50).clamp(0.0, 1.0),
        );
        c.save();
        c.rotate(j * math.pi / 5 + (1 - f) * .78);
        c.scale(.2 + .8 * f, .24 + .76 * f);
        final r = Rect.fromLTWH(
          -11,
          j.isEven ? -42 : -36,
          22,
          j.isEven ? 40 : 34,
        );
        final petal = Path()
          ..moveTo(0, -4)
          ..cubicTo(-23, -23, -7, r.top, 0, r.top)
          ..cubicTo(7, r.top, 23, -23, 0, -4);
        c.drawPath(petal, shade(r, cream, tint));
        c.drawPath(petal, line(cream.withAlpha(145), 1));
        c.restore();
      }
      final center =
          .5 + .5 * Curves.easeOutBack.transform((t * 1.9).clamp(0.0, 1.0));
      circle(Offset.zero, 14 * center, const Color(0xffba5734));
      circle(Offset.zero, 11 * center, gold);
      circle(const Offset(-3, -3), 4 * center, cream);
    } else {
      c.drawLine(
        const Offset(0, 23),
        Offset.zero,
        line(const Color(0xffacd374), 5),
      );
      for (var i = -1; i < 2; i++) {
        c.save();
        c.rotate(i * .68);
        const r = Rect.fromLTWH(-9, -22, 18, 39);
        c.drawOval(r, shade(r, cream, tint));
        c.restore();
      }
      for (final wet in [false, if (l.needsWater) true]) {
        final ok = motion.reached(wet, p, t) && (wet || moon == s.night);
        at(
          Offset(
            !l.needsWater
                ? 0
                : wet
                ? 25
                : -25,
            -27,
          ),
          () {
            circle(Offset.zero, 16, ink);
            if (ok) {
              c.drawPath(
                Path()
                  ..moveTo(-8, 0)
                  ..lineTo(-2, 6)
                  ..lineTo(8, -6),
                line(const Color(0xffb1ff9a), 4),
              );
            } else {
              c.scale(.56);
              symbol(wet, moon);
            }
          },
        );
      }
    }
  }

  @override
  bool shouldRepaint(GardenPainter old) => true;
}

// Plays moves on a board: the turned dials rotate, streams flow out from
// where they changed and buds open once both streams reach them. Shared by
// the game and the tutorial.
mixin Playback<T extends StatefulWidget> on TickerProviderStateMixin<T> {
  Grove get l;
  Position get state;
  GardenAudio? get audio;
  // Called once the winning move has finished. instant is true when
  // animations are off and nothing flowed.
  void finished({required bool instant});

  static const cellTime = 40, longestMove = 650;
  late final pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat();
  late final growth = List.generate(
    groves.map((g) => g.flowers.length).reduce(math.max),
    (_) => AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1060),
      value: 1,
    ),
  );
  // Plays the latest move: 0 when it starts, 1 when every stream has arrived.
  late final flow = AnimationController(vsync: this, value: 1)
    ..addListener(_advance)
    ..addStatusListener((status) {
      if (status == AnimationStatus.completed) _arrive();
    });
  late Motion motion = Motion.still(l, state);
  // Flowers that bloomed on this move but whose streams are still flowing.
  final _pending = <int>{};
  // The move won, and the finish waits for the streams to arrive.
  bool _waiting = false;

  // Opens each flower once both streams have flowed to it.
  void _advance() {
    final t = flow.value * motion.end;
    for (final k in [..._pending]) {
      if (t < (motion.blooms[k] ?? 0)) continue;
      _pending.remove(k);
      growth[k].forward(from: 0);
      if (state.failed == 0 && !l.won(state)) {
        audio?.play(Cue.bloom);
        HapticFeedback.lightImpact();
      }
    }
  }

  void _arrive() {
    for (final k in _pending) {
      growth[k].forward(from: 0);
    }
    _pending.clear();
    if (state.failed != 0) HapticFeedback.heavyImpact();
    if (!_waiting) return;
    _waiting = false;
    _finish(instant: false);
  }

  void _finish({required bool instant}) {
    audio?.play(Cue.finish);
    HapticFeedback.mediumImpact();
    finished(instant: instant);
  }

  // Shows the board as it is now, with nothing left to animate.
  void settle() {
    _pending.clear();
    _waiting = false;
    flow.value = 1;
    motion = Motion.still(l, state);
    for (final controller in growth) {
      controller.value = 1;
    }
  }

  // Finishes showing the previous move at once. Call before changing state.
  void flush() => flow.value = 1;

  // Shows the move that took the board from previous to state.
  void show(Position previous, int action) {
    final fresh = state.grown ^ previous.grown;
    final won = l.won(state);
    final cue = action == l.phase
        ? (state.night ? Cue.night : Cue.day)
        : action < l.mirrors
        ? Cue.mirror
        : Cue.valve;
    if (MediaQuery.disableAnimationsOf(context)) {
      motion = Motion.still(l, state);
      if (won) {
        _finish(instant: true);
      } else if (state.failed != 0) {
        HapticFeedback.heavyImpact();
      } else if (fresh != 0) {
        audio?.play(Cue.bloom);
        HapticFeedback.lightImpact();
      } else {
        audio?.play(cue);
      }
      return;
    }
    motion = Motion(l, previous, state, lead: action == l.phase ? 1.5 : 3);
    for (var k = 0; k < l.flowers.length; k++) {
      if (fresh & (1 << k) == 0) continue;
      growth[k].value = 0;
      _pending.add(k);
    }
    _waiting = won;
    audio?.play(cue);
    flow.duration = Duration(
      milliseconds: math.min(motion.end * cellTime, longestMove).round(),
    );
    flow.forward(from: 0);
  }

  // Screen-reader description of a mirror or valve: where it is, which way
  // it slants and whether its stream currently reaches it.
  String describe(int i, int at, int? hint) {
    final mirror = i < l.mirrors;
    final slant = (state.bits >> i) & 1 == 1 ? 'down' : 'up';
    final reached = (mirror ? motion.light : motion.water).paths.any(
      (e) => e.$2 == at,
    );
    var joined = '';
    for (final (index, (a, b)) in l.links.indexed) {
      if (i != a && i != b) continue;
      final other = i == a ? b : a;
      joined =
          ', vine ${index + 1}, paired with the '
          '${other < l.mirrors ? "mirror" : "valve"} at '
          'row ${l.controls[other] ~/ 10}, column ${l.controls[other] % 10}';
      break;
    }
    return '${mirror ? "Mirror" : "Valve"} at row ${at ~/ 10}, column ${at % 10}, '
        'slanting $slant to the right'
        '${reached ? ", ${mirror ? "lit" : "wet"}" : ""}'
        '$joined'
        '${hint == i ? ", suggested move" : ""}';
  }

  // The board with a tap target over each dial, keyed '$key$i'.
  Widget board(
    double size, {
    required Color leaf,
    required void Function(int) onTap,
    int? hint,
    String key = 'tile',
  }) {
    final unit = size / (l.n * 100 + pad * 2);
    return SizedBox(
      width: size,
      height: size - (pad - topPad) * unit,
      child: Stack(
        children: [
          Positioned.fill(
            child: RepaintBoundary(
              child: CustomPaint(
                painter: GardenPainter(
                  l,
                  state,
                  hint,
                  MediaQuery.disableAnimationsOf(context)
                      ? const AlwaysStoppedAnimation(0.0)
                      : pulse,
                  growth,
                  leaf,
                  motion,
                  flow,
                ),
              ),
            ),
          ),
          // Screen-upright number tags sit inside each linked tile, away
          // from its center. They stay put as the dial (or sky) changes.
          for (final (index, (a, b)) in l.links.indexed)
            for (final i in [a, b])
              Positioned(
                left: (pad + cell(l.controls[i]).dx + 8) * unit,
                top: (topPad + cell(l.controls[i]).dy - 49) * unit,
                width: 41 * unit,
                height: 41 * unit,
                child: ExcludeSemantics(
                  child: DecoratedBox(
                    key: ValueKey('${key}Vine$i'),
                    decoration: BoxDecoration(
                      color: _vineAccent(index),
                      shape: BoxShape.circle,
                      border: Border.all(color: ink, width: 3.5 * unit),
                    ),
                    child: Center(
                      child: Text(
                        '${index + 1}',
                        textScaler: TextScaler.noScaling,
                        style: TextStyle(
                          color: ink,
                          fontSize: 29 * unit,
                          height: 1,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          for (final (p, type) in l.hazards)
            Positioned(
              left: (pad + cell(p).dx - 50) * unit,
              top: (topPad + cell(p).dy - 50) * unit,
              width: 100 * unit,
              height: 100 * unit,
              child: Semantics(
                label: '${type.label} at row ${p ~/ 10}, column ${p % 10}',
                child: Tooltip(
                  triggerMode: TooltipTriggerMode.tap,
                  message: switch (type) {
                    Hazard.frost => 'Keep the frost flower out of sunlight.',
                    Hazard.poison =>
                      'Never bring light and water here together.',
                    Hazard.butterfly =>
                      state.awake && state.failed != p
                          ? (l.moon == 0
                                ? 'Awake. Water can pass.'
                                : 'Awake. Moonlight puts it to sleep.')
                          : 'Asleep. Send sunlight before water.',
                  },
                  child: const SizedBox.expand(),
                ),
              ),
            ),
          if (state.failed == 0)
            for (final (i, p) in l.controls.indexed)
              Positioned(
                left: (pad + cell(p).dx - 50) * unit,
                top: (topPad + cell(p).dy - 50) * unit,
                width: 100 * unit,
                height: 100 * unit,
                child: Semantics(
                  button: true,
                  label: describe(i, p, hint),
                  child: GestureDetector(
                    key: ValueKey('$key$i'),
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onTap(i),
                  ),
                ),
              ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    flow.dispose();
    pulse.dispose();
    for (final controller in growth) {
      controller.dispose();
    }
    super.dispose();
  }
}
