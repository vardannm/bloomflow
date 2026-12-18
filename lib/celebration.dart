import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'board.dart';
import 'menus.dart';

class Results extends StatelessWidget {
  final Animation<double> animation;
  final int earned, stars;
  // helped: a hint or guide kept this run below its earned stars.
  final bool last, helped;
  final VoidCallback next, replay;
  const Results({
    super.key,
    required this.animation,
    required this.earned,
    required this.stars,
    required this.last,
    this.helped = false,
    required this.next,
    required this.replay,
  });

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: animation,
    builder: (context, _) {
      final t = animation.value;
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (int i = 0; i < 3; i++)
                Transform.translate(
                  offset: Offset(0, i == 1 ? -5 : 2),
                  child: Transform.scale(
                    scale: Curves.easeOutBack.transform(
                      ((t - .09 - i * .065) / .14).clamp(0.0, 1.0),
                    ),
                    child: Icon(
                      i < stars
                          ? Icons.star_rounded
                          : Icons.star_border_rounded,
                      size: i == 1 ? 52 : 42,
                      color: i < stars ? gold : mint,
                      shadows: i < stars
                          ? const [
                              Shadow(color: Color(0x80ffac44), blurRadius: 14),
                            ]
                          : null,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              children: [
                Text(
                  last
                      ? 'Garden complete!'
                      : stars == 3
                      ? 'Perfect bloom!'
                      : 'Grove restored!',
                  style: serif.copyWith(fontSize: 27),
                ),
                if (earned > 0) ...[
                  const SizedBox(width: 12),
                  Coins(earned, plus: true),
                ],
              ],
            ),
          ),
          if (helped)
            const Text(
              'Finished with help. Replay without hints for three stars.',
              textAlign: TextAlign.center,
              style: TextStyle(color: mint, fontSize: 14),
            ),
          const SizedBox(height: 16),
          Row(
            children: [
              IconButton.filledTonal(
                tooltip: 'Replay level',
                onPressed: replay,
                icon: const Icon(Icons.refresh_rounded),
                style: IconButton.styleFrom(minimumSize: const Size.square(52)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  onPressed: next,
                  icon: const Icon(Icons.arrow_forward_rounded),
                  label: Text(last ? 'Choose a grove' : 'Next grove'),
                  style: FilledButton.styleFrom(
                    backgroundColor: gold,
                    foregroundColor: ink,
                    minimumSize: const Size(0, 52),
                    textStyle: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      );
    },
  );
}

class PetalShower extends CustomPainter {
  final Animation<double> animation;
  PetalShower(this.animation) : super(repaint: animation);
  @override
  bool shouldRepaint(PetalShower old) => old.animation != animation;
  @override
  void paint(Canvas c, Size size) {
    if (animation.isCompleted) return;
    final rand = math.Random(154);
    for (int i = 0; i < 78; i++) {
      final t = (animation.value - .06 - rand.nextDouble() * .13) / .81;
      final side = i.isEven ? 1 : -1;
      final dx = .12 + rand.nextDouble() * .87;
      final lift = 1.25 + rand.nextDouble() * 1.45;
      final radius = 2 + rand.nextDouble() * 4;
      if (t <= 0 || t >= 1) continue;
      final x =
          size.width * ((side == 1 ? 0 : 1) + side * dx * t) +
          13 * math.sin(i + 8 * t);
      final y = size.height * (.68 - lift * t + 2.65 * t * t);
      final color = const [
        gold,
        cream,
        violet,
        Color(0xffff8fa1),
        mint,
      ][i % 5].withValues(alpha: .93 * (1 - t * t));
      c.save();
      c.translate(x, y);
      c.rotate(i + t * side * 7);
      c.scale(radius * (.22 + .78 * math.cos(t * 10 + i).abs()), radius);
      c.drawPath(
        Path()
          ..moveTo(0, -1.6)
          ..quadraticBezierTo(1.7, 0, 0, 1.6)
          ..quadraticBezierTo(-1.7, 0, 0, -1.6),
        fill(color),
      );
      c.restore();
    }
  }
}
