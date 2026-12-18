import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'audio.dart';
import 'celebration.dart';
import 'board.dart';
import 'grove.dart';

import 'package:shared_preferences/shared_preferences.dart';
import 'progress.dart';
import 'menus.dart';
import 'pond.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final progress = Progress.read(await SharedPreferences.getInstance());
  runApp(
    BloomFlow(
      progress: progress,
      audio: GardenAudio(progress.music, progress.sound),
    ),
  );
}

class BloomFlow extends StatelessWidget {
  final Progress? progress;
  final GardenAudio? audio;
  const BloomFlow({super.key, this.progress, this.audio});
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
    home: Garden(progress: progress, audio: audio),
  );
}

class Garden extends StatefulWidget {
  final Progress? progress;
  final GardenAudio? audio;
  const Garden({super.key, this.progress, this.audio});
  @override
  State<Garden> createState() => _GardenState();
}

class _GardenState extends State<Garden> with TickerProviderStateMixin {
  int index = 0, moves = 0;
  int? hint;
  late final p = widget.progress ?? Progress();
  bool playing = false;
  int reward = 0, stars = 0;
  Palette get palette => palettes[p.theme];
  void save() async {
    try {
      if (await p.save()) return;
    } catch (_) {}
    if (mounted)
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not save progress on this device.'),
        ),
      );
  }

  void update(VoidCallback change) {
    setState(change);
    save();
  }

  void home() => setState(() => playing = false);
  void settings() => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => SafeArea(
      child: StatefulBuilder(
        builder: (ctx, refresh) {
          void change(VoidCallback action) {
            update(action);
            widget.audio?.configure(p.music, p.sound);
            refresh(() {});
          }

          return SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      const Expanded(child: Text('Settings', style: serif)),
                      CloseButton(onPressed: () => Navigator.pop(ctx)),
                    ],
                  ),
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.music_note_rounded, color: mint),
                  title: const Text('Music'),
                  value: p.music,
                  onChanged: (v) => change(() => p.music = v),
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.volume_up_rounded, color: mint),
                  title: const Text('Sound effects'),
                  value: p.sound,
                  onChanged: (v) {
                    change(() => p.sound = v);
                    if (v) widget.audio?.play(Cue.bloom);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.help_outline, color: mint),
                  title: const Text('How to play'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.pop(ctx);
                    help();
                  },
                ),
                const SizedBox(height: 16),
              ],
            ),
          );
        },
      ),
    ),
  );
  void showHint() {
    final path = l.solve(state);
    hint = path?.firstOrNull;
    if (hint != null) p.assisted = true;
  }

  void guide() {
    if (p.guides == 0 || p.guided || l.won(state)) return;
    update(() {
      p.guides--;
      p.guided = true;
      showHint();
    });
  }

  Grove get l => groves[index];
  Position state = groves.first.start;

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
  late final celebration = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2350),
  );
  // Plays the latest move: 0 when it starts, 1 when every stream has arrived.
  late final flow = AnimationController(vsync: this, value: 1)
    ..addListener(advance)
    ..addStatusListener((status) {
      if (status == AnimationStatus.completed) arrive();
    });
  late Motion motion = Motion.still(l, state);
  // Flowers that bloomed on this move but whose streams are still flowing.
  final pending = <int>{};
  // The move won, and the celebration waits for the streams to finish.
  bool waiting = false;
  static const cellTime = 40, longestMove = 650;

  // Opens each flower once both streams have flowed to it.
  void advance() {
    final t = flow.value * motion.end;
    for (final k in [...pending]) {
      if (t < (motion.blooms[k] ?? 0)) continue;
      pending.remove(k);
      growth[k].forward(from: 0);
      if (!l.won(state)) {
        widget.audio?.play(Cue.bloom);
        HapticFeedback.lightImpact();
      }
    }
  }

  void arrive() {
    for (final k in pending) {
      growth[k].forward(from: 0);
    }
    pending.clear();
    if (!waiting) return;
    waiting = false;
    celebration.forward(from: 0);
    widget.audio?.play(Cue.finish);
    HapticFeedback.mediumImpact();
  }

  @override
  void dispose() {
    flow.dispose();
    pulse.dispose();
    for (final controller in growth) {
      controller.dispose();
    }
    celebration.dispose();
    widget.audio?.dispose();
    super.dispose();
  }

  void start(int i, {bool reset = false}) => update(() {
    if (!p.unlocked(i)) return;
    if (p.active != i || reset) {
      if (p.active != i) p.guided = false;
      p.actions.clear();
      p.assisted = p.guided;
    }
    p.active = i;
    playing = true;
    index = i;
    moves = p.actions.length;
    state = l.start;
    for (final action in p.actions) {
      state = l.play(state, action);
    }
    hint = null;
    for (final controller in growth) {
      controller.value = 1;
    }
    pending.clear();
    waiting = false;
    motion = Motion.still(l, state);
    flow.value = 1;
    celebration.reset();
    if (reset) widget.audio?.play(Cue.reset);
    reward = 0;
    if (p.guided) showHint();
  });

  void turn(int i) {
    if (l.won(state)) return;
    final reduce = MediaQuery.disableAnimationsOf(context);
    update(() {
      final previous = state;
      p.actions.add(i);
      moves++;
      hint = null;
      // Finish showing the previous move first.
      flow.value = 1;
      state = l.play(state, i);
      final fresh = state.grown ^ previous.grown;
      final won = l.won(state);
      if (won) {
        stars = Progress.rate(l.par, moves, assisted: p.assisted);
        reward = p.finish(index, moves);
      }
      final cue = i == l.phase
          ? (state.night ? Cue.night : Cue.day)
          : i < l.mirrors
          ? Cue.mirror
          : Cue.valve;
      if (reduce) {
        motion = Motion.still(l, state);
        if (won) {
          celebration.value = 1;
          widget.audio?.play(Cue.finish);
          HapticFeedback.mediumImpact();
        } else if (fresh != 0) {
          widget.audio?.play(Cue.bloom);
          HapticFeedback.lightImpact();
        } else {
          widget.audio?.play(cue);
        }
      } else {
        final sky = i == l.phase;
        motion = Motion(l, previous, state, lead: sky ? 1.5 : 3);
        for (int k = 0; k < l.flowers.length; k++) {
          if (fresh & (1 << k) == 0) continue;
          growth[k].value = 0;
          pending.add(k);
        }
        waiting = won;
        widget.audio?.play(cue);
        flow.duration = Duration(
          milliseconds: math.min(motion.end * cellTime, longestMove).round(),
        );
        flow.forward(from: 0);
      }
      if (!won && p.guided) showHint();
    });
  }

  void menu() {
    openLevels(context, p, start, index ~/ 6);
  }

  void help() => showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('How to play'),
      scrollable: true,
      content: const Text(
        'Turn gold mirrors to guide light and blue valves to steer water. Arrows show which way each stream travels. Rocks block both.\n\nA pink bud needs sunlight and water together. A lilac bud needs moonlight and water. Switch the sky from the second grove onward.\n\nOpen flowers let water through and split light into three paths. They stay open.\n\nDials joined by a vine always turn together: tapping either one turns both.\n\nPar is the shortest solution. Earn three stars at par, two within two extra moves or one for finishing. Improve your best to earn more coins.\n\nHint is free. A guide from the shop highlights every move for one grove until you finish or switch groves. Using either limits that attempt to two stars. Reset to try again without help.',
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
    if (hint != null) {
      final step = hint == l.phase
          ? 'Switch the sky.'
          : 'Turn the highlighted ${hint! < l.mirrors ? "mirror" : "valve"} once.';
      return '$step Help limits this grove to two stars.';
    }
    if (index == 0)
      return state.grown == 0
          ? 'Turn gold mirrors and blue valves to give each bud light and water together.'
          : 'The flower splits light and lets water through. Guide both to the last bud.';
    return l.tip ??
        const [
          'Trace the water first. Open flowers let it through.',
          'Each open flower sends light in three directions.',
          'Follow the check marks. Each bud needs light and water together.',
          'Lilac buds open at night. Pink buds open by day.',
        ][index % 4];
  }

  // Screen-reader description of a mirror or valve: where it is, which way
  // it slants and whether its stream currently reaches it.
  String describe(int i, int at, FlowMap light, FlowMap water) {
    final mirror = i < l.mirrors;
    final slant = (state.bits >> i) & 1 == 1 ? 'down' : 'up';
    final reached = (mirror ? light : water).paths.any((e) => e.$2 == at);
    final other = l.partner(i);
    final joined = other == null
        ? ''
        : ', joined by a vine to the ${other < l.mirrors ? "mirror" : "valve"} '
              'at row ${l.controls[other] ~/ 10}, column ${l.controls[other] % 10}';
    return '${mirror ? "Mirror" : "Valve"} at row ${at ~/ 10}, column ${at % 10}, '
        'slanting $slant to the right'
        '${reached ? ", ${mirror ? "lit" : "wet"}" : ""}'
        '$joined'
        '${hint == i ? ", suggested move" : ""}';
  }

  Widget board(double size) {
    final unit = size / (l.n * 100 + pad * 2);
    final light = motion.light, water = motion.water;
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
                  palette.leaf,
                  motion,
                  flow,
                ),
              ),
            ),
          ),
          for (final (i, p) in l.controls.indexed)
            Positioned(
              left: (pad + cell(p).dx - 50) * unit,
              top: (topPad + cell(p).dy - 50) * unit,
              width: 100 * unit,
              height: 100 * unit,
              child: Semantics(
                button: true,
                label: describe(i, p, light, water),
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
    child: OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 52),
        padding: const EdgeInsets.symmetric(horizontal: 7),
        foregroundColor: cream,
        backgroundColor: const Color(0xcc123a43),
        side: const BorderSide(color: Color(0x606dc3b4)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
      icon: Icon(icon, size: 21),
      label: FittedBox(fit: BoxFit.scaleDown, child: Text(title)),
      onPressed: onTap,
    ),
  );

  Widget stat(String title, String value, {bool first = false}) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: first
        ? CrossAxisAlignment.start
        : CrossAxisAlignment.end,
    children: [
      Text(
        title,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          color: mint,
          fontSize: 15,
        ),
      ),
      Text(
        value,
        style: const TextStyle(
          fontSize: 29,
          fontWeight: FontWeight.w700,
          color: cream,
          height: 1.15,
          fontFeatures: [FontFeature.tabularFigures()],
        ),
      ),
    ],
  );

  Widget header(int count) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Row(
        children: [
          IconButton(
            tooltip: 'Main menu',
            onPressed: home,
            icon: const Icon(Icons.home_outlined, size: 27, color: cream),
          ),
          Expanded(
            child: TextButton(
              key: const ValueKey('menu'),
              onPressed: menu,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 3, horizontal: 6),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'CHAPTER ${index ~/ 6 + 1}',
                        style: caption.copyWith(
                          color: gold,
                          letterSpacing: 1.7,
                        ),
                      ),
                      const Icon(
                        Icons.expand_more_rounded,
                        color: gold,
                        size: 17,
                      ),
                    ],
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'Level ${index + 1}',
                      style: serif.copyWith(fontSize: 25, height: 1.18),
                    ),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: 'Settings',
            onPressed: settings,
            icon: const Icon(Icons.tune_rounded, size: 26, color: cream),
          ),
        ],
      ),
      const SizedBox(height: 12),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Row(
          children: [
            Icon(Icons.local_florist_rounded, color: palette.flower, size: 32),
            const SizedBox(width: 9),
            Expanded(
              flex: 5,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: stat(
                  'Open',
                  '$count / ${l.flowers.length}',
                  first: true,
                ),
              ),
            ),
            Expanded(
              flex: 3,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: stat('Moves', '$moves'),
              ),
            ),
            const SizedBox(width: 18),
            Expanded(
              flex: 2,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: stat('Par', '${l.par}'),
              ),
            ),
          ],
        ),
      ),
    ],
  );

  Widget footer() {
    if (l.won(state))
      return Results(
        animation: celebration,
        earned: reward,
        stars: stars,
        helped: stars < Progress.rate(l.par, moves),
        last: index == groves.length - 1,
        next: index == groves.length - 1 ? menu : () => start(index + 1),
        replay: () => start(index, reset: true),
      );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Center(
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, height: 1.32, color: cream),
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (l.moon != 0) ...[
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton.icon(
              key: const ValueKey('sky'),
              onPressed: () => turn(l.phase),
              style: FilledButton.styleFrom(
                backgroundColor: hint == l.phase
                    ? cream
                    : state.night
                    ? gold
                    : const Color(0xffd4c9ff),
                foregroundColor: ink,
                textStyle: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              icon: Icon(
                state.night ? Icons.wb_sunny_rounded : Icons.nightlight_round,
              ),
              label: Text(state.night ? 'Switch to day' : 'Switch to night'),
            ),
          ),
          const SizedBox(height: 12),
        ],
        Row(
          children: [
            action(
              Icons.refresh_rounded,
              'Reset',
              moves == 0 ? null : () => start(index, reset: true),
            ),
            const SizedBox(width: 10),
            action(
              Icons.lightbulb_outline,
              'Hint',
              p.guided
                  ? null
                  : () {
                      widget.audio?.play(Cue.hint);
                      update(showHint);
                    },
            ),
            if (p.guides > 0 || p.guided) ...[
              const SizedBox(width: 10),
              action(
                Icons.route_outlined,
                p.guided ? 'Guided' : 'Guide ${p.guides}',
                p.guided ? null : guide,
              ),
            ],
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!playing)
      return MainMenu(
        p: p,
        start: start,
        help: help,
        toggleSound: settings,
        update: update,
      );
    final count = state.grown.toRadixString(2).replaceAll('0', '').length;
    Widget inset(Widget child) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: child,
    );
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) home();
      },
      child: Scaffold(
        body: Stack(
          children: [
            Positioned.fill(
              child: RepaintBoundary(
                child: CustomPaint(painter: Sky(state.night, palette)),
              ),
            ),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, b) {
                  final wide = b.maxWidth >= 590 && b.maxWidth > b.maxHeight;
                  final width = math.min(b.maxWidth, 580.0);
                  final size = wide
                      ? math.min(b.maxHeight * 1.06, b.maxWidth * .52)
                      : math.min(
                          width,
                          math.max(300.0, (b.maxHeight - 335) * 1.09),
                        );
                  final gap = wide
                      ? 14.0
                      : ((b.maxHeight - size * .92 - 318) / 3).clamp(8.0, 32.0);
                  final panel = Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      inset(header(count)),
                      SizedBox(height: gap),
                      if (!wide) board(size),
                      if (!wide) SizedBox(height: gap * .5),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 22),
                        child: footer(),
                      ),
                    ],
                  );
                  return Align(
                    alignment: wide ? Alignment.center : Alignment.topCenter,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: wide
                          ? Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                SizedBox(
                                  width: math.min(b.maxWidth - size, 420),
                                  child: panel,
                                ),
                                board(size),
                              ],
                            )
                          : SizedBox(width: width, child: panel),
                    ),
                  );
                },
              ),
            ),
            if (l.won(state))
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(painter: PetalShower(celebration)),
                ),
              ),
          ],
        ),
      ),
    );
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
