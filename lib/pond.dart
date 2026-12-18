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

// The opening, as fractions of the intro animation. The menu uses the
// later ones for the title and buttons.
abstract final class Opening {
  static const duration = Duration(milliseconds: 3800);
  static double at(double value, double begin, double end, [Curve? curve]) =>
      (curve ?? Curves.easeOutCubic).transform(
        ((value - begin) / (end - begin)).clamp(0.0, 1.0),
      );
}

class Pond extends CustomPainter {
  final Palette theme;
  final Animation<double> time;
  // The opening: 0 is a dark, still pond and 1 the finished scene.
  final Animation<double> intro;
  Pond(this.theme, this.time, [this.intro = const AlwaysStoppedAnimation(1.0)])
    : super(repaint: Listenable.merge([time, intro]));
  @override
  bool shouldRepaint(Pond old) =>
      old.theme != theme || old.time != time || old.intro != intro;

  @override
  void paint(Canvas c, Size size) {
    c.save();
    c.scale(size.width / 380, size.height / 258);
    final phase = time.value * math.pi * 2;
    final rnd = math.Random(234);
    double stage(double begin, double end, [Curve? curve]) =>
        Opening.at(intro.value, begin, end, curve);
    // Night lifts, the sun rises behind the hills and its light runs down
    // the lake. Ripples spread, the bud rises and opens, then sparkles.
    final dawn = stage(0, .32);
    final sunrise = stage(.02, .44);
    final glitter = stage(.22, .5);
    final rise = stage(.2, .46, Curves.easeOutBack);
    final pads = stage(.3, .56);
    final open = stage(.42, .86);
    final heart = stage(.68, .9, Curves.easeOutBack);
    final sides = stage(.55, .92);
    final burst = stage(.74, 1, Curves.easeOut);
    final flies = stage(.6, 1);
    Color alpha(Color color, double f) =>
        color.withValues(alpha: color.a * f.clamp(0.0, 1.0));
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

    final sun = Offset(190, 117 + (1 - sunrise) * 100);
    halo(sun, 125, alpha(theme.horizon.withAlpha(96), dawn));
    for (final radius in [89.0, 95.0]) {
      c.drawArc(
        Rect.fromCircle(center: sun, radius: radius),
        -math.pi,
        math.pi,
        false,
        line(alpha(gold.withAlpha(105), sunrise), .8),
      );
    }
    halo(sun, 80, alpha(gold.withAlpha(150), sunrise));
    c.drawCircle(sun, 56, fill(alpha(cream.withAlpha(205), .3 + .7 * sunrise)));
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
        fill(
          Color.lerp(
            Color.lerp(theme.horizon, theme.sky, .5 + j * .2),
            ink,
            (1 - dawn) * .75,
          )!,
        ),
      );
    }
    const lake = Rect.fromLTWH(0, 154, 380, 104);
    c.drawRect(
      lake,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(
              Color.lerp(theme.sky, theme.horizon, .32),
              ink,
              (1 - dawn) * .8,
            )!,
            Color.lerp(theme.sky, ink, 1 - dawn)!,
            ink,
          ],
        ).createShader(lake),
    );
    // Glints on the water. The sun's path runs down the lake as it rises.
    for (int i = 0; i < 90; i++) {
      final y = 156 + rnd.nextDouble() * 85;
      final x = rnd.nextDouble() * 380 + math.sin(phase + i) * 3;
      final width = 2 + rnd.nextDouble() * 18;
      final strength = 35 + rnd.nextInt(80);
      final path = x > 140 && x < 240;
      final shown = path
          ? ((glitter * 1.25 - (y - 156) / 85) * 4).clamp(0.0, 1.0)
          : dawn;
      oval(
        x,
        y,
        width,
        .65,
        fill(alpha((path ? gold : theme.horizon).withAlpha(strength), shown)),
      );
    }
    for (int i = 0; i < 3; i++) {
      oval(
        190,
        188,
        85 + i * 13 + 3 * math.sin(phase + i),
        10 + i * 4,
        line(alpha(theme.horizon.withAlpha(100 - i * 22), pads), 1),
      );
    }
    // Rings spreading where the bud breaks the surface.
    for (int i = 0; i < 3; i++) {
      final ring = stage(.24 + i * .08, .62 + i * .08, Curves.easeOut);
      if (ring <= 0 || ring >= 1) continue;
      oval(
        190,
        190,
        16 + ring * 150,
        3 + ring * 30,
        line(alpha(cream.withAlpha(150), 1 - ring), 1.4),
      );
    }
    void lotus(
      double x,
      double y,
      double scale, {
      double grow = 1,
      double open = 1,
      double leaves = 1,
      double heart = 1,
    }) {
      if (grow <= 0) return;
      c.save();
      c.translate(x, y + 2 * math.sin(phase + x) + (1 - grow) * 18);
      c.scale(scale * grow);
      halo(const Offset(0, -30), 90, alpha(theme.flower.withAlpha(88), open));
      for (final side in [-1, 1]) {
        if (leaves <= 0) break;
        c.save();
        c.scale(side * leaves, 1);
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
        // Outer petals open first, like a real lotus.
        final o = Curves.easeOutCubic.transform(
          ((open - (.39 - depth) * 1.1) / (1 - .39 * 1.1)).clamp(0.0, 1.0),
        );
        final reach = length * (.6 + .4 * o), girth = width * (.62 + .38 * o);
        c.save();
        c.rotate(angle * o * (1 + .018 * math.sin(phase)));
        final p = Path()
          ..moveTo(0, 1)
          ..cubicTo(-girth, -13, -girth, -reach * .62, 0, -reach)
          ..cubicTo(girth, -reach * .62, girth, -13, 0, 1);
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
          Offset(0, -reach + 4),
          const Offset(0, -8),
          line(cream.withAlpha(90), .9),
        );
        c.restore();
      }
      if (heart > 0) {
        c.save();
        c.translate(0, -17);
        c.scale(heart);
        halo(Offset.zero, 27, gold);
        for (int i = -3; i <= 3; i++) {
          final tip = Offset(i * 4, -5 + i.abs() * 2);
          c.drawLine(const Offset(0, 12), tip, line(gold, 1.3));
          c.drawCircle(tip, 2, fill(cream));
        }
        c.restore();
      }
      c.restore();
    }

    lotus(48, 177, .31, grow: sides, open: sides, leaves: sides, heart: sides);
    lotus(
      340,
      192,
      .38,
      grow: stage(.6, .96),
      open: stage(.6, .96),
      leaves: stage(.6, .96),
      heart: stage(.6, .96),
    );
    lotus(190, 188, 1, grow: rise, open: open, leaves: pads, heart: heart);
    // A ring of sparkles as the lotus finishes opening.
    if (burst > 0 && burst < 1) {
      final spark = math.Random(7);
      for (int i = 0; i < 28; i++) {
        final angle = i / 28 * math.pi * 2 + spark.nextDouble() * .3;
        final distance = (36 + spark.nextDouble() * 120) * burst;
        final p =
            const Offset(190, 150) +
            Offset(math.cos(angle), math.sin(angle) * .62) * distance;
        final fade = 1 - burst;
        halo(p, 8, alpha(gold.withAlpha(160), fade));
        c.drawCircle(p, 1.7, fill(alpha(cream, fade)));
      }
    }
    for (int i = 0; i < 36; i++) {
      final p = Offset(
        rnd.nextDouble() * 380,
        14 + rnd.nextDouble() * 180 + 5 * math.sin(phase + i),
      );
      final radius = 1.1 + .85 * math.cos(phase + i);
      final shown = ((flies * 1.4 - i / 36 * .4)).clamp(0.0, 1.0);
      if (shown <= 0) continue;
      halo(p, radius * 5, alpha(gold.withAlpha(90), shown));
      c.drawCircle(p, radius, fill(alpha(cream, shown)));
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
