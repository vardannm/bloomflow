import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'grove.dart';

const gold = Color(0xffffcb61),
    blue = Color(0xff52dcff),
    violet = Color(0xffc8b3ff),
    ink = Color(0xff092430),
    cream = Color(0xfffff5db);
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

class GardenPainter extends CustomPainter {
  final Grove l;
  final Position s;
  final FlowMap light, water;
  final int? hint;
  final Animation<double> pulse;
  final List<Animation<double>> growth;
  final Color leaf;
  GardenPainter(this.l, this.s, this.hint, this.pulse, this.growth, this.leaf)
    : light = l.trace(s, false),
      water = l.trace(s, true),
      super(repaint: Listenable.merge([pulse, ...growth]));
  late Canvas c;
  late double board;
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
    final grid = Rect.fromLTWH(0, 0, board, board);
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
    final shared = water.edges.intersection(light.edges);
    for (final wet in [true, false]) {
      final data = wet ? water : light;
      for (final (a, b) in data.paths) {
        final d = direction(a, b);
        final shift = lane(d, wet, shared.contains(a < b ? (a, b) : (b, a)));
        var start = cell(a), end = cell(b);
        final entry = a == l.source(s, wet);
        if (entry) start = emitter(l, s, wet);
        if (!grid.contains(end)) end = cell(a) + d * 54;
        final length = (end - start).distance;
        final k = math.min(length * .30, 31.0);
        final from = start + (l.controls.contains(a) ? Offset.zero : shift);
        final to = end + (l.controls.contains(b) ? Offset.zero : shift);
        final path = Path()..moveTo(from.dx, from.dy);
        for (final p in [start + d * k + shift, end - d * k + shift, to]) {
          path.lineTo(p.dx, p.dy);
        }
        final color = wet ? blue : ray;
        c.drawPath(path, line(color.withValues(alpha: .15), wet ? 21 : 17));
        c.drawPath(path, line(color, wet ? 11 : 8));
        c.drawPath(path, line(wet ? const Color(0xffb2faff) : cream, 3));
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
    for (final wet in [true, false]) {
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
    for (final (a, b) in (wet ? light : water).paths) {
      if (b == p)
        c.drawLine(
          direction(a, b) * -36,
          direction(a, b) * 36,
          line(wet ? ray : blue, 5),
        );
    }
    c.rotate((s.bits >> i & 1) == 1 ? math.pi / 4 : -math.pi / 4);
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

  void plant(int k) {
    final p = l.flowers[k], moon = l.moonBud(k), opened = s.grown >> k & 1 == 1;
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
      for (final wet in [false, true]) {
        final ok = wet
            ? water.targets.contains(p)
            : light.targets.contains(p) && moon == s.night;
        at(Offset(wet ? 25 : -25, -27), () {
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
        });
      }
    }
  }

  @override
  bool shouldRepaint(GardenPainter old) => true;
}
