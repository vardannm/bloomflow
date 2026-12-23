import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'audio.dart';
import 'board.dart';
import 'grove.dart';
import 'menus.dart';
import 'pond.dart';

// One rule per page, each with a tiny board the player solves. The last
// page has no board and explains stars and help.
typedef Lesson = ({int from, String title, String text, Grove? grove});

final lessons = <Lesson>[
  (
    from: 1,
    title: 'Bend the light',
    text:
        'Tap the gold mirror to send sunlight toward the pink bud. Take as many moves as you need.',
    grove: const Grove('Lesson mirror', 3, 2, 0, 0, [22], 1, [12], 0, [], 1, 1),
  ),
  (
    from: 1,
    title: 'Open flowers',
    text:
        'An open flower splits sunlight three ways. Light the first bud and watch the others open.',
    grove: const Grove(
      'Lesson flowers',
      3,
      2,
      0,
      0,
      [21],
      1,
      [11, 13, 33],
      0,
      [],
      1,
      1,
    ),
  ),
  (
    from: 7,
    title: 'Frost flowers',
    text:
        'White petals wilt in sunlight. Turn the center mirror toward the pink bud and keep the frost flower in shade.',
    grove: const Grove(
      'Lesson frost',
      3,
      2,
      0,
      0,
      [22, 32],
      2,
      [12],
      0,
      [],
      3,
      1,
      frost: [31],
    ),
  ),
  (
    from: 19,
    title: 'Vines',
    text:
        'Find the two dials with the same color and number. Tap either one to turn both.',
    grove: const Grove(
      'Lesson vine',
      3,
      2,
      0,
      0,
      [21, 11],
      2,
      [13],
      0,
      [],
      3,
      1,
      links: [(0, 1)],
    ),
  ),
  (
    from: 31,
    title: 'Steer the water',
    text:
        'From level 31, buds need light and water together. Turn the blue valve. Water passes through open flowers.',
    grove: const Grove('Lesson valve', 3, 2, 0, 2, [22], 0, [23], 0, [], 1, 1),
  ),
  (
    from: 37,
    title: 'Poison flowers',
    text:
        'Red poison flowers can take light or water alone. If both meet there, the garden withers.',
    grove: groves[36],
  ),
  (
    from: 43,
    title: 'Sleeping butterflies',
    text:
        'Send sunlight first. When the wings turn gold, water can pass. The butterfly stays awake when you turn the light away.',
    grove: groves[42],
  ),
  (
    from: 56,
    title: 'Day and night',
    text:
        'Lilac buds need moonlight. Pink buds need sun. Switch to night, then back to day. Moonlight also puts butterflies to sleep.',
    grove: const Grove('Lesson sky', 3, 1, 3, 2, [], 0, [32, 12], 1, [], 0, 2),
  ),
  (
    from: 1,
    title: 'Stars and help',
    text:
        'Moves are unlimited. Par is the fewest safe moves that open every bud. Better results earn more coins.',
    grove: null,
  ),
];

List<Lesson> lessonsFor(int level) =>
    lessons.where((lesson) => lesson.from <= level).toList();

// Shows the tutorial. Completes when the player closes it or finishes.
Future<void> openTutorial(
  BuildContext context, {
  required Palette palette,
  required int level,
  GardenAudio? audio,
  String finish = 'Got it',
}) => Navigator.of(context).push(
  MaterialPageRoute<void>(
    fullscreenDialog: true,
    builder: (_) =>
        Tutorial(level: level, palette: palette, audio: audio, finish: finish),
  ),
);

class Tutorial extends StatefulWidget {
  final Palette palette;
  final GardenAudio? audio;
  // Label of the button on the last page.
  final String finish;
  final int level;
  const Tutorial({
    this.level = 1,
    super.key,
    required this.palette,
    this.audio,
    this.finish = 'Got it',
  });
  @override
  State<Tutorial> createState() => _TutorialState();
}

class _TutorialState extends State<Tutorial> {
  late final lessons = lessonsFor(widget.level);
  int page = 0;
  bool solved = false, night = false;
  Lesson get lesson => lessons[page];
  bool get last => page == lessons.length - 1;

  void go(int to) => setState(() {
    page = to;
    solved = false;
    night = false;
  });

  Widget starRow(int count, String title, String detail) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(
      children: [
        SizedBox(
          width: 76,
          child: Row(
            children: [
              for (var i = 0; i < 3; i++)
                Icon(
                  Icons.star_rounded,
                  size: 24,
                  color: i < count ? gold : const Color(0x40fff5db),
                ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Expanded(child: explained(title, detail)),
      ],
    ),
  );

  Widget iconRow(IconData icon, String title, String detail) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(
      children: [
        SizedBox(width: 76, child: Icon(icon, size: 28, color: mint)),
        const SizedBox(width: 12),
        Expanded(child: explained(title, detail)),
      ],
    ),
  );

  Widget explained(String title, String detail) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: const TextStyle(
          color: cream,
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
      ),
      if (detail.isNotEmpty)
        Text(
          detail,
          style: const TextStyle(color: mint, fontSize: 14, height: 1.3),
        ),
    ],
  );

  Widget scoring() => Center(
    child: SingleChildScrollView(
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        decoration: BoxDecoration(
          color: const Color(0xd9133945),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0x606dc3b4)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            starRow(3, 'Finish at par', ''),
            starRow(2, 'Up to two extra moves', ''),
            starRow(1, 'Any finish', ''),
            const Divider(color: Color(0x406dc3b4), height: 20),
            iconRow(
              Icons.lightbulb_outline,
              'Stuck? Ask for a hint',
              'A hint shows the next move. A guide from the shop shows '
                  'every move of one grove. Either limits it to two stars.',
            ),
            iconRow(
              Icons.refresh_rounded,
              'Reset',
              'Start the grove again without help for three stars.',
            ),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final grove = lesson.grove;
    final ready = solved || grove == null;
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: RepaintBoundary(
              child: CustomPaint(painter: Sky(night, widget.palette)),
            ),
          ),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          IconButton(
                            tooltip: 'Close tutorial',
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(Icons.close_rounded, color: cream),
                          ),
                          Expanded(
                            child: Text(
                              'HOW TO PLAY',
                              textAlign: TextAlign.center,
                              style: caption.copyWith(color: gold),
                            ),
                          ),
                          SizedBox(
                            width: 48,
                            child: Text(
                              '${page + 1} / ${lessons.length}',
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: mint),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        lesson.title,
                        textAlign: TextAlign.center,
                        style: serif.copyWith(fontSize: 28),
                      ),
                      const SizedBox(height: 8),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Text(
                          lesson.text,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: cream,
                            fontSize: 16,
                            height: 1.35,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Expanded(
                        child: grove == null
                            ? scoring()
                            : Practice(
                                key: ValueKey(page),
                                grove: grove,
                                palette: widget.palette,
                                audio: widget.audio,
                                eager: page == 0,
                                onChange: (s, done) => setState(() {
                                  night = s.night;
                                  solved = done;
                                }),
                              ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          if (page > 0) ...[
                            Expanded(
                              child: OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 52),
                                  foregroundColor: cream,
                                  backgroundColor: const Color(0xcc123a43),
                                  side: const BorderSide(
                                    color: Color(0x606dc3b4),
                                  ),
                                ),
                                onPressed: () => go(page - 1),
                                child: const Text('Back'),
                              ),
                            ),
                            const SizedBox(width: 10),
                          ],
                          Expanded(
                            flex: 2,
                            child: FilledButton(
                              key: const ValueKey('tutorialNext'),
                              style: FilledButton.styleFrom(
                                minimumSize: const Size(0, 52),
                                backgroundColor: ready ? gold : panel,
                                foregroundColor: ready ? ink : cream,
                                textStyle: Theme.of(context)
                                    .textTheme
                                    .labelLarge
                                    ?.copyWith(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                              onPressed: last
                                  ? () => Navigator.pop(context)
                                  : () => go(page + 1),
                              child: Text(last ? widget.finish : 'Next'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (var i = 0; i < lessons.length; i++)
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              width: i == page ? 18 : 7,
                              height: 7,
                              decoration: BoxDecoration(
                                color: i == page ? gold : panel,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// A practice board. The next useful move glows after a short pause, or
// straight away when eager.
class Practice extends StatefulWidget {
  final Grove grove;
  final Palette palette;
  final GardenAudio? audio;
  final bool eager;
  // Called after every move with the new position and whether the grove is
  // finished and done flowing.
  final void Function(Position s, bool done) onChange;
  const Practice({
    super.key,
    required this.grove,
    required this.palette,
    required this.onChange,
    this.audio,
    this.eager = false,
  });
  @override
  State<Practice> createState() => _PracticeState();
}

class _PracticeState extends State<Practice>
    with TickerProviderStateMixin, Playback<Practice> {
  @override
  Grove get l => widget.grove;
  @override
  late Position state = l.start;
  @override
  GardenAudio? get audio => widget.audio;
  int? hint;
  int moves = 0;
  bool done = false;
  Timer? nudge;

  @override
  void initState() {
    super.initState();
    wait();
  }

  // Shows the next move after a pause, unless the board is finished.
  void wait() {
    nudge?.cancel();
    hint = null;
    if (state.failed != 0 || l.won(state)) return;
    void reveal() => hint = l.solve(state)?.firstOrNull;
    if (widget.eager) {
      reveal();
    } else {
      nudge = Timer(const Duration(seconds: 3), () => setState(reveal));
    }
  }

  @override
  void finished({required bool instant}) {
    done = true;
    if (instant) return;
    setState(() {});
    widget.onChange(state, true);
  }

  void turn(int i) {
    if (state.failed != 0 || l.won(state)) return;
    setState(() {
      final previous = state;
      flush();
      state = l.play(state, i);
      moves++;
      show(previous, i);
      wait();
    });
    widget.onChange(state, done);
  }

  void restart() {
    setState(() {
      state = l.start;
      moves = 0;
      done = false;
      settle();
      wait();
    });
    audio?.play(Cue.reset);
    widget.onChange(state, false);
  }

  @override
  void dispose() {
    nudge?.cancel();
    super.dispose();
  }

  String get status {
    if (state.failed != 0) return 'Garden withered. Try again.';
    if (done) return 'Lovely! Tap Next.';
    if (hint == null) return '';
    if (hint == l.phase) return 'Tap the glowing sky button.';
    return 'Tap the glowing ${hint! < l.mirrors ? "mirror" : "valve"}.';
  }

  @override
  Widget build(BuildContext context) {
    final sky = l.moon != 0;
    return LayoutBuilder(
      builder: (context, b) {
        final unit = 1 / (l.n * 100 + pad * 2);
        final room = b.maxHeight - (sky ? 120 : 56);
        final size = [
          b.maxWidth,
          room / (1 - (pad - topPad) * unit),
          380.0,
        ].reduce(math.min);
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            board(
              size,
              leaf: widget.palette.leaf,
              hint: hint,
              onTap: turn,
              key: 'practice',
            ),
            if (sky) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: size * .8,
                height: 52,
                child: FilledButton.icon(
                  key: const ValueKey('practiceSky'),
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
                    state.night
                        ? Icons.wb_sunny_rounded
                        : Icons.nightlight_round,
                  ),
                  label: Text(
                    state.night ? 'Switch to day' : 'Switch to night',
                  ),
                ),
              ),
            ],
            SizedBox(
              height: 44,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      status,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: done ? gold : mint,
                        fontSize: 15,
                        fontWeight: done ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                  ),
                  if (moves > 0 && !done)
                    IconButton(
                      tooltip: 'Try again',
                      onPressed: restart,
                      icon: const Icon(Icons.refresh_rounded, color: mint),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
