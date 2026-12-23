import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'audio.dart';
import 'celebration.dart';
import 'board.dart';
import 'grove.dart';

import 'package:shared_preferences/shared_preferences.dart';
import 'progress.dart';
import 'menus.dart';
import 'pond.dart';
import 'tutorial.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // A plugin that stalls or fails on some phone must not keep the game from
  // starting: without storage it plays without saving, and without audio it
  // plays silently.
  Progress progress;
  try {
    progress = Progress.read(
      await SharedPreferences.getInstance().timeout(const Duration(seconds: 3)),
    );
  } catch (e) {
    debugPrint('Saving unavailable: $e');
    progress = Progress();
  }
  GardenAudio? audio;
  try {
    audio = GardenAudio(progress.music, progress.sound);
  } catch (e) {
    debugPrint('Audio unavailable: $e');
  }
  runApp(BloomFlow(progress: progress, audio: audio));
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

class _GardenState extends State<Garden>
    with TickerProviderStateMixin, Playback<Garden> {
  int index = 0, moves = 0;
  int? hint;
  late final p = widget.progress ?? Progress();
  // opened: the menu has played its opening, which shows only at launch.
  bool playing = false, opened = false;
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

  @override
  Grove get l => groves[index];
  @override
  Position state = groves.first.start;
  @override
  GardenAudio? get audio => widget.audio;

  late final celebration = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2350),
  );
  @override
  void finished({required bool instant}) =>
      instant ? celebration.value = 1 : celebration.forward(from: 0);

  @override
  void dispose() {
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
    opened = true;
    index = i;
    moves = p.actions.length;
    state = l.start;
    for (final action in p.actions) {
      state = l.play(state, action);
    }
    hint = null;
    settle();
    celebration.reset();
    if (reset) widget.audio?.play(Cue.reset);
    reward = 0;
    if (p.guided) showHint();
  });

  void turn(int i) {
    if (state.failed != 0 || l.won(state)) return;
    update(() {
      final previous = state;
      p.actions.add(i);
      moves++;
      hint = null;
      flush();
      state = l.play(state, i);
      final won = l.won(state);
      if (state.failed != 0) {
        // Continue after a loss starts this grove fresh, retaining a paid guide.
        p.actions.clear();
        p.assisted = p.guided;
      } else if (won) {
        stars = Progress.rate(l.par, moves, assisted: p.assisted);
        reward = p.finish(index, moves);
      }
      show(previous, i);
      if (!won && state.failed == 0 && p.guided) showHint();
    });
  }

  void menu() {
    openLevels(context, p, start, index ~/ grovesPerChapter);
  }

  Future<void> tutorial({String finish = 'Got it'}) async {
    await openTutorial(
      context,
      palette: palette,
      audio: widget.audio,
      finish: finish,
      level: playing ? index + 1 : (p.next < 0 ? groves.length : p.next + 1),
    );
    if (mounted) update(() => p.taught = true);
  }

  void help() => tutorial();

  // New players learn the rules before their first grove.
  void begin(int i) {
    if (p.taught || p.best.isNotEmpty) return start(i);
    tutorial(finish: 'Start playing').then((_) {
      if (mounted) start(i);
    });
  }

  String get message {
    if (hint != null) {
      final step = hint == l.phase
          ? 'Switch the sky.'
          : 'Turn the highlighted ${hint! < l.mirrors ? "mirror" : "valve"} once.';
      return '$step Help limits this grove to two stars.';
    }
    if (l.tip != null && (moves == 0 || l.butterfly == 0)) return l.tip!;
    if (l.butterfly != 0) {
      if (!state.awake)
        return 'The butterfly is asleep. Wake it with sunlight before water reaches it.';
      if (l.moon != 0)
        return 'The butterfly is awake. Moonlight will put it back to sleep.';
      if (l.poison == 0 && l.frost.isEmpty)
        return 'The butterfly is awake. Water can pass safely now.';
    }
    if (l.poison != 0)
      return 'Protect the red flower. Keep light and water apart on its tile.';
    if (l.frost.isNotEmpty)
      return 'Keep sunlight off the white frost flowers, including rays from open blooms.';
    if (!l.needsWater) {
      if (l.links.isNotEmpty)
        return 'Vines turn both mirrors together. Trace the light from each end.';
      return 'Open flowers split sunlight three ways and stay open when the light moves.';
    }
    return l.moon == 0
        ? 'Bring sunlight and water to each bud together.'
        : 'Pink buds need sun, lilac buds need moonlight. Both need water.';
  }

  Widget grove(double size) =>
      board(size, leaf: palette.leaf, hint: hint, onTap: turn);

  Widget action(IconData icon, String title, VoidCallback? onTap) => Expanded(
    child: OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 52),
        padding: const EdgeInsets.symmetric(horizontal: 7),
        foregroundColor: cream,
        backgroundColor: const Color(0xcc123a43),
        side: const BorderSide(color: Color(0x606dc3b4)),
        textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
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
                        'CHAPTER ${index ~/ grovesPerChapter + 1}',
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
    final hazard = l.failure(state);
    if (hazard != null) {
      final reason =
          hazard == Hazard.butterfly &&
              state.night &&
              motion.light.targets.contains(l.butterfly)
          ? 'Moonlight put the butterfly to sleep in the water. Redirect the stream first.'
          : hazard.reason;
      return Semantics(
        liveRegion: true,
        child: TweenAnimationBuilder<double>(
          duration: const Duration(milliseconds: 420),
          tween: Tween(begin: 0, end: 1),
          builder: (_, value, child) => Opacity(opacity: value, child: child),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Garden withered',
                style: serif.copyWith(
                  color: const Color(0xffffab9e),
                  fontSize: 26,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                reason,
                textAlign: TextAlign.center,
                style: const TextStyle(color: cream, fontSize: 16, height: 1.3),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton.icon(
                  onPressed: () => start(index, reset: true),
                  style: FilledButton.styleFrom(
                    backgroundColor: gold,
                    foregroundColor: ink,
                  ),
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text(
                    'Try again',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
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
                textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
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
        start: begin,
        help: help,
        toggleSound: settings,
        update: update,
        intro: !opened,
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
                      if (!wide) grove(size),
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
                                grove(size),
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
