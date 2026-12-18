import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'board.dart';
import 'grove.dart';

void main() => runApp(const BloomFlow());

class BloomFlow extends StatelessWidget {
  const BloomFlow({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Bloom Flow: Garden Puzzle',
    debugShowCheckedModeBanner: false,
    theme: ThemeData.dark().copyWith(
      scaffoldBackgroundColor: ink,
      colorScheme: ColorScheme.fromSeed(
        seedColor: gold,
        brightness: Brightness.dark,
        primary: gold,
        surface: ink,
      ),
    ),
    home: const Garden(),
  );
}

class Garden extends StatefulWidget {
  const Garden({super.key});
  @override
  State<Garden> createState() => _GardenState();
}

class _GardenState extends State<Garden> with TickerProviderStateMixin {
  int index = 0, fresh = 0;
  int? hint;
  bool sound = false;
  final scores = <int, int>{};
  Grove get l => groves[index];
  Position state = groves.first.start;
  final history = <Position>[];
  late final pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat();
  late final growth = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 590),
    value: 1,
  );
  @override
  void dispose() {
    pulse.dispose();
    growth.dispose();
    super.dispose();
  }

  void start(int i) => setState(() {
    index = i;
    history.clear();
    state = l.start;
    hint = null;
    fresh = 0;
  });
  void turn(int i) {
    if (l.won(state)) return;
    if (sound) SystemSound.play(SystemSoundType.click);
    setState(() {
      history.add(state);
      hint = null;
      state = l.play(state, i);
      fresh = state.grown ^ history.last.grown;
      if (fresh != 0) {
        growth.forward(from: 0);
        HapticFeedback.lightImpact();
      }
      if (l.won(state))
        scores[index] = math.min(scores[index] ?? 99999, history.length);
    });
  }

  void undo() => setState(() {
    state = history.removeLast();
    hint = null;
    fresh = 0;
  });
  void menu() async {
    final picked = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (int i = 0; i < groves.length; i++)
              ListTile(
                leading: Text('0${i + 1}'),
                title: Text(groves[i].name),
                selected: i == index,
                trailing: Text(
                  scores[i] == null
                      ? 'Par ${groves[i].par}'
                      : '✓ ${scores[i]} moves',
                ),
                onTap: () => Navigator.pop(ctx, i),
              ),
          ],
        ),
      ),
    );
    if (picked != null && mounted) start(picked);
  }

  void help() => showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('How to play'),
      scrollable: true,
      content: const Text(
        'Turn gold mirrors to guide light and blue valves to steer water. Arrows show which way each stream travels. Rocks block both.\n\nA pink bud needs sunlight and water together. A lilac bud needs moonlight and water. Switch the sky from the second grove onward.\n\nOpen flowers let water through and split light into three paths. They stay open.\n\nPar is the shortest solution. Hint suggests a move from your current position.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Got it'),
        ),
      ],
    ),
  );
  String get message {
    if (l.won(state))
      return history.length == l.par
          ? 'Grove restored in the fewest possible moves!'
          : 'Every flower is open. Grove restored!';
    if (hint != null)
      return hint == l.phase
          ? 'Switch the sky.'
          : 'Turn the highlighted ${hint! < l.mirrors ? "mirror" : "valve"} once.';
    if (index == 0)
      return state.grown == 0
          ? 'Turn gold mirrors and blue valves to give each bud light and water together.'
          : 'The flower splits light and lets water through. Guide both to the last bud.';
    if (index == 1)
      return 'Pink needs sun. Lilac needs moonlight. Both need water to bloom.';
    if (index == 5)
      return 'Follow the arrows. Light and water travel side by side on shared paths.';
    return [
      '',
      '',
      'Use the bottom valve to feed both sides, one at a time.',
      'Grow flowers to split light toward the other buds.',
      'Your flowers stay open when day turns to night.',
    ][index];
  }

  Widget board(double size) {
    final unit = size / (l.n * 100 + pad * 2);
    return SizedBox.square(
      dimension: size,
      child: Stack(
        children: [
          Positioned.fill(
            child: RepaintBoundary(
              child: CustomPaint(
                painter: GardenPainter(l, state, hint, pulse, growth, fresh),
              ),
            ),
          ),
          for (final (i, p) in l.controls.indexed)
            Positioned(
              left: (pad + cell(p).dx - 50) * unit,
              top: (pad + cell(p).dy - 50) * unit,
              width: 100 * unit,
              height: 100 * unit,
              child: Semantics(
                button: true,
                label:
                    '${i < l.mirrors ? "Mirror" : "Valve"} at row ${p ~/ 10}, column ${p % 10}',
                child: GestureDetector(
                  key: ValueKey('tile$i'),
                  behavior: HitTestBehavior.opaque,
                  onTap: () => turn(i),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget action(IconData icon, String title, VoidCallback? onTap) => Expanded(
    child: TextButton(
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        minimumSize: const Size(0, 46),
        backgroundColor: const Color(0xaa163e48),
        foregroundColor: cream,
        side: const BorderSide(color: Color(0x506dc3b4)),
      ),
      onPressed: onTap,
      child: FittedBox(
        child: Row(
          children: [
            Icon(icon, size: 18),
            const SizedBox(width: 5),
            Text(title),
          ],
        ),
      ),
    ),
  );
  @override
  Widget build(BuildContext context) {
    final done = l.won(state);
    final count = state.grown.toRadixString(2).replaceAll('0', '').length;
    final header = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.wb_sunny_outlined, color: gold, size: 28),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                'Bloom Flow',
                style: TextStyle(
                  fontFamily: 'serif',
                  fontSize: 30,
                  color: cream,
                  letterSpacing: -1,
                ),
              ),
            ),
            IconButton(
              tooltip: sound ? 'Mute' : 'Enable sound',
              onPressed: () => setState(() => sound = !sound),
              icon: Icon(
                sound ? Icons.volume_up_outlined : Icons.volume_off_outlined,
              ),
            ),
            IconButton(
              tooltip: 'How to play',
              onPressed: help,
              icon: const Icon(Icons.help_outline),
            ),
          ],
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: TextButton.icon(
                key: const ValueKey('menu'),
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  foregroundColor: const Color(0xffbfe2ce),
                ),
                onPressed: menu,
                icon: const Icon(Icons.grid_view_rounded, size: 17),
                label: Text(
                  'GROVE 0${index + 1} / 0${groves.length}',
                  style: const TextStyle(letterSpacing: 1.6, fontSize: 13),
                ),
              ),
            ),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  state.night ? 'MOONLIGHT' : 'SUNLIGHT',
                  style: TextStyle(
                    color: state.night ? violet : gold,
                    letterSpacing: 1.8,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
        Text(
          l.name,
          style: const TextStyle(
            fontSize: 29,
            fontFamily: 'serif',
            color: cream,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            const Icon(Icons.local_florist_outlined, color: gold, size: 19),
            const SizedBox(width: 6),
            Flexible(
              flex: 4,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text('$count / ${l.flowers.length} open'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 6,
              child: FittedBox(
                alignment: Alignment.centerRight,
                fit: BoxFit.scaleDown,
                child: Text('${history.length} moves  ·  par ${l.par}'),
              ),
            ),
          ],
        ),
      ],
    );
    final footer = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Center(
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                height: 1.33,
                fontSize: 15,
                color: Color(0xffe7f4ea),
              ),
            ),
          ),
        ),
        if (done || l.moon != 0)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: SizedBox(
              width: double.infinity,
              height: 46,
              child: FilledButton.icon(
                key: const ValueKey('sky'),
                style: FilledButton.styleFrom(
                  backgroundColor: done || hint == l.phase
                      ? gold
                      : const Color(0xff20515b),
                  foregroundColor: done || hint == l.phase ? ink : cream,
                ),
                onPressed: done
                    ? (index == groves.length - 1
                          ? menu
                          : () => start(index + 1))
                    : () => turn(l.phase),
                icon: Icon(
                  done
                      ? Icons.spa_outlined
                      : state.night
                      ? Icons.wb_sunny_outlined
                      : Icons.nightlight_outlined,
                ),
                label: Text(
                  done
                      ? (index == groves.length - 1
                            ? 'Choose a grove'
                            : 'Next grove')
                      : state.night
                      ? 'Switch to day'
                      : 'Switch to night',
                ),
              ),
            ),
          ),
        Row(
          children: [
            action(Icons.undo, 'Undo', history.isEmpty ? null : undo),
            const SizedBox(width: 8),
            action(
              Icons.refresh,
              'Reset',
              history.isEmpty ? null : () => start(index),
            ),
            const SizedBox(width: 8),
            action(
              Icons.lightbulb_outline,
              'Hint',
              done
                  ? null
                  : () {
                      final path = l.solve(state);
                      if (path != null && path.isNotEmpty)
                        setState(() => hint = path.first);
                    },
            ),
          ],
        ),
      ],
    );
    Widget inset(Widget w) =>
        Padding(padding: const EdgeInsets.symmetric(horizontal: 18), child: w);
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: RepaintBoundary(
              child: CustomPaint(painter: Sky(state.night)),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, b) {
                final wide = b.maxWidth > 730 && b.maxWidth > b.maxHeight;
                final size = wide
                    ? math.min(b.maxWidth * .54, b.maxHeight)
                    : math.min(b.maxWidth, math.max(330.0, b.maxHeight - 348));
                final layout = wide
                    ? Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: math.min(b.maxWidth * .44, 420),
                            child: inset(
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  header,
                                  const SizedBox(height: 20),
                                  footer,
                                ],
                              ),
                            ),
                          ),
                          board(size),
                        ],
                      )
                    : SizedBox(
                        width: math.min(b.maxWidth, 570),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [inset(header), board(size), inset(footer)],
                        ),
                      );
                return Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: layout,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class Sky extends CustomPainter {
  final bool night;
  Sky(this.night);
  @override
  bool shouldRepaint(Sky old) => night != old.night;
  @override
  void paint(Canvas c, Size s) {
    final r = Offset.zero & s;
    c.drawRect(
      r,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: const [0, .39, .78],
          colors: night
              ? const [Color(0xff0d172e), Color(0xff594d78), Color(0xff071c2b)]
              : const [Color(0xff0a313f), Color(0xff697e67), Color(0xff062530)],
        ).createShader(r),
    );
    final rnd = math.Random(213);
    final o = Offset(s.width * .86, s.height * .25);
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
            night ? const Color(0xff3f3657) : const Color(0xff406565),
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
