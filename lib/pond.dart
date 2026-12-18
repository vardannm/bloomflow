import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'board.dart';

class Palette {
  const Palette(this.name, this.sky, this.horizon, this.leaf, this.flower);
  final String name;
  final Color sky, horizon, leaf, flower;
}

const palettes = [
  Palette(
    'Jade lake',
    Color(0xff092e39),
    Color(0xff79c6ac),
    Color(0xff227065),
    Color(0xffff819c),
  ),
  Palette(
    'Wisteria',
    Color(0xff292045),
    Color(0xffbc9de1),
    Color(0xff60598f),
    Color(0xffb595ff),
  ),
  Palette(
    'Apricot dusk',
    Color(0xff492738),
    Color(0xffffb67b),
    Color(0xff95576a),
    Color(0xffff9271),
  ),
  Palette(
    'Glacier bay',
    Color(0xff10294d),
    Color(0xff7bddf4),
    Color(0xff326d95),
    Color(0xff75edff),
  ),
];

class Pond extends CustomPainter {
  final Palette theme;
  final Animation<double> time;
  Pond(this.theme, this.time) : super(repaint: time);
  @override
  bool shouldRepaint(Pond old) => old.theme != theme || old.time != time;

  @override
  void paint(Canvas c, Size size) {
    c.save();
    c.scale(size.width / 380, size.height / 258);
    final phase = time.value * math.pi * 2;
    final rnd = math.Random(234);
    void halo(Offset o, double radius, Color color) {
      final r = Rect.fromCircle(center: o, radius: radius);
      c.drawCircle(
        o,
        radius,
        Paint()
          ..shader = RadialGradient(
            colors: [color, color.withAlpha(0)],
          ).createShader(r),
      );
    }

    void oval(double x, double y, double rx, double ry, Paint p) {
      c.drawOval(
        Rect.fromCenter(center: Offset(x, y), width: rx * 2, height: ry * 2),
        p,
      );
    }

    const sun = Offset(190, 117);
    halo(sun, 125, theme.horizon.withAlpha(96));
    for (final radius in [89.0, 95.0]) {
      c.drawArc(
        Rect.fromCircle(center: sun, radius: radius),
        -math.pi,
        math.pi,
        false,
        line(gold.withAlpha(105), .8),
      );
    }
    halo(sun, 80, gold.withAlpha(150));
    c.drawCircle(sun, 56, fill(cream.withAlpha(205)));
    // Layered hills behind the water.
    for (int j = 0; j < 3; j++) {
      final path = Path()..moveTo(0, 165);
      for (int x = 0; x <= 380; x += 4) {
        final y =
            84 +
            j * 14 +
            40 * math.sin(x / 380 * math.pi) +
            12 * math.sin(x / 31 + j * 3) +
            rnd.nextDouble() * 3;
        path.lineTo(x.toDouble(), y);
      }
      path.lineTo(380, 165);
      path.close();
      c.drawPath(
        path,
        fill(Color.lerp(theme.horizon, theme.sky, .5 + j * .2)!),
      );
    }
    const lake = Rect.fromLTWH(0, 154, 380, 104);
    c.drawRect(
      lake,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color.lerp(theme.sky, theme.horizon, .32)!, theme.sky, ink],
        ).createShader(lake),
    );
    for (int i = 0; i < 90; i++) {
      final y = 156 + rnd.nextDouble() * 85;
      final x = rnd.nextDouble() * 380 + math.sin(phase + i) * 3;
      oval(
        x,
        y,
        2 + rnd.nextDouble() * 18,
        .65,
        (fill(
          (x > 140 && x < 240 ? gold : theme.horizon).withAlpha(
            35 + rnd.nextInt(80),
          ),
        )),
      );
    }
    for (int i = 0; i < 3; i++) {
      oval(
        190,
        188,
        85 + i * 13 + 3 * math.sin(phase + i),
        10 + i * 4,
        line(theme.horizon.withAlpha(100 - i * 22), 1),
      );
    }
    void lotus(double x, double y, double scale) {
      c.save();
      c.translate(x, y + 2 * math.sin(phase + x));
      c.scale(scale);
      halo(const Offset(0, -30), 90, theme.flower.withAlpha(88));
      for (final side in [-1, 1]) {
        c.save();
        c.scale(side.toDouble(), 1);
        c.rotate(-.1);
        final leaf = Path()
          ..moveTo(-6, 0)
          ..quadraticBezierTo(45, -23, 100, 1)
          ..quadraticBezierTo(55, 26, -6, 0);
        c.drawPath(leaf, shade(leaf.getBounds(), theme.horizon, theme.leaf));
        c.drawPath(
          Path()
            ..moveTo(0, 0)
            ..quadraticBezierTo(47, 4, 94, 1),
          line(cream.withAlpha(125), 1),
        );
        c.restore();
      }
      for (final (angle, length, width, depth) in [
        (0.0, 105.0, 31.0, .0),
        (-.52, 101.0, 28.0, .15),
        (.52, 101.0, 28.0, .15),
        (-1.12, 94.0, 26.0, .28),
        (1.12, 94.0, 26.0, .28),
        (-.33, 77.0, 28.0, .18),
        (.33, 77.0, 28.0, .18),
        (-1.49, 79.0, 20.0, .39),
        (1.49, 79.0, 20.0, .39),
        (-.83, 65.0, 21.0, .25),
        (.83, 65.0, 21.0, .25),
        (0.0, 57.0, 23.0, .12),
      ]) {
        c.save();
        c.rotate(angle * (1 + .018 * math.sin(phase)));
        final p = Path()
          ..moveTo(0, 1)
          ..cubicTo(-width, -13, -width, -length * .62, 0, -length)
          ..cubicTo(width, -length * .62, width, -13, 0, 1);
        c.drawPath(
          p,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                cream,
                theme.flower,
                Color.lerp(theme.flower, theme.sky, .48 + depth)!,
              ],
              stops: const [0, .45, 1],
            ).createShader(p.getBounds()),
        );
        c.drawPath(p, line(cream.withAlpha(185), 1));
        c.drawLine(
          Offset(0, -length + 4),
          const Offset(0, -8),
          line(cream.withAlpha(90), .9),
        );
        c.restore();
      }
      halo(const Offset(0, -17), 27, gold);
      for (int i = -3; i <= 3; i++) {
        final tip = Offset(i * 4, -22 + i.abs() * 2);
        c.drawLine(const Offset(0, -5), tip, line(gold, 1.3));
        c.drawCircle(tip, 2, fill(cream));
      }
      c.restore();
    }

    lotus(48, 177, .31);
    lotus(340, 192, .38);
    lotus(190, 188, 1);
    for (int i = 0; i < 36; i++) {
      final p = Offset(
        rnd.nextDouble() * 380,
        14 + rnd.nextDouble() * 180 + 5 * math.sin(phase + i),
      );
      final radius = 1.1 + .85 * math.cos(phase + i);
      halo(p, radius * 5, gold.withAlpha(90));
      c.drawCircle(p, radius, fill(cream));
    }
    c.restore();
  }
}

class Sky extends CustomPainter {
  final bool night;
  final Palette palette;
  Sky(this.night, this.palette);
  @override
  bool shouldRepaint(Sky old) => night != old.night || palette != old.palette;
  @override
  void paint(Canvas c, Size s) {
    final r = Offset.zero & s;
    c.drawRect(
      r,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: const [.10, .42, .77],
          colors: night
              ? const [Color(0xff0d172e), Color(0xff594d78), Color(0xff071c2b)]
              : [
                  palette.sky,
                  Color.lerp(palette.leaf, palette.horizon, .19)!,
                  ink,
                ],
        ).createShader(r),
    );
    final rnd = math.Random(213);
    final o = Offset(s.width * .86, s.height * .35);
    c.drawCircle(
      o,
      112,
      Paint()
        ..shader = RadialGradient(
          colors: [
            (night ? violet : gold).withValues(alpha: .45),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: o, radius: 112)),
    );
    for (int j = 0; j < 5; j++) {
      final path = Path()..moveTo(0, s.height);
      for (double x = 0; x <= s.width + 5; x += 4) {
        final y =
            s.height *
                (.34 +
                    j * .09 +
                    .043 * math.sin(x * .017 + j) +
                    .065 * math.sin(x * .009 + j * 3)) +
            rnd.nextDouble() * 9;
        path.lineTo(x, y);
        if (j > 0 && rnd.nextDouble() < .38) {
          final h = j * (5 + rnd.nextDouble() * 11);
          path.lineTo(x - h * .16, y);
          path.lineTo(x, y - h);
          path.lineTo(x + h * .16, y);
        }
      }
      path.lineTo(s.width, s.height);
      path.close();
      c.drawPath(
        path,
        fill(
          Color.lerp(
            night ? const Color(0xff3f3657) : palette.leaf,
            const Color(0xff051e28),
            j * .25,
          )!,
        ),
      );
    }
    for (int i = 0; i < 125; i++) {
      c.drawCircle(
        Offset(rnd.nextDouble() * s.width, rnd.nextDouble() * s.height),
        rnd.nextDouble() * 1.6,
        fill(const Color(0x64fff4a4)),
      );
    }
  }
}
