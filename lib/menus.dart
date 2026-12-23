import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'board.dart';
import 'grove.dart';
import 'progress.dart';
import 'pond.dart';

const mint = Color(0xffbee4d9);
const panel = Color(0xff133945);
const serif = TextStyle(
  fontFamily: 'Georgia',
  fontFamilyFallback: ['serif'],
  fontSize: 30,
  color: cream,
  letterSpacing: -.7,
);
const caption = TextStyle(
  fontSize: 12,
  letterSpacing: 2,
  color: mint,
  fontWeight: FontWeight.w600,
);
const chapters = [
  'First light',
  'Frost petals',
  'Alpine garden',
  'Tangled vines',
  'The glasshouse',
  'First spring',
  'Scarlet thorns',
  'Sleeping wings',
  'Briar crossings',
  'Moonrise',
  'Midnight garden',
  'Crown of stars',
  'Hidden waterways',
  'Twilight canopy',
  'Wisteria crossings',
  'Rainstone maze',
  'Orchard of echoes',
  'Lantern labyrinth',
  'Interwoven terraces',
  'Final conservatory',
];

class Coins extends StatelessWidget {
  final int value;
  final bool plus;
  const Coins(this.value, {super.key, this.plus = false});
  @override
  Widget build(BuildContext context) => Semantics(
    label: playtest && !plus ? 'Unlimited coins' : '$value coins',
    excludeSemantics: true,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(colors: [Color(0xffffe59d), gold]),
          ),
          child: Padding(
            padding: EdgeInsets.all(2),
            child: Icon(Icons.spa_rounded, color: Color(0xff96591b), size: 16),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          playtest && !plus ? '∞' : '${plus ? "+" : ""}$value',
          style: const TextStyle(
            color: cream,
            fontWeight: FontWeight.w700,
            fontSize: 16,
          ),
        ),
      ],
    ),
  );
}

class Stars extends StatelessWidget {
  final int count;
  final double size;
  const Stars(this.count, {this.size = 19, super.key});
  @override
  Widget build(BuildContext context) => Semantics(
    label: '$count of 3 stars',
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (int i = 0; i < 3; i++)
          Icon(
            i < count ? Icons.star_rounded : Icons.star_border_rounded,
            color: i < count ? gold : const Color(0xff60848a),
            size: size,
          ),
      ],
    ),
  );
}

class MainMenu extends StatefulWidget {
  final Progress p;
  final ValueChanged<int> start;
  final VoidCallback toggleSound, help;
  final ValueChanged<VoidCallback> update;
  // Play the opening: the pond wakes, the lotus blooms and the menu rises.
  final bool intro;
  const MainMenu({
    required this.p,
    required this.start,
    required this.toggleSound,
    required this.help,
    required this.update,
    this.intro = false,
    super.key,
  });
  @override
  State<MainMenu> createState() => _MainMenuState();
}

class _MainMenuState extends State<MainMenu> with TickerProviderStateMixin {
  late final motion = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 7),
  )..repeat();
  late final opening = AnimationController(
    vsync: this,
    duration: Opening.duration,
    value: widget.intro ? 0 : 1,
  );
  late final Timer clock;
  Progress get p => widget.p;
  int today = calendarDay(DateTime.now());
  @override
  void initState() {
    super.initState();
    if (widget.intro) opening.forward();
    clock = Timer.periodic(const Duration(seconds: 1), (_) {
      final date = calendarDay(DateTime.now());
      if (date != today) setState(() => today = date);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) opening.value = 1;
  }

  // A tap during the opening hurries it to the end.
  void hurry() {
    if (!opening.isAnimating || opening.value > .9) return;
    opening.animateTo(
      1,
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
    );
  }

  // Fades and lifts a part of the menu in between begin and end of the
  // opening. It ignores taps until it is mostly visible.
  Widget rise(double begin, double end, Widget child, {double lift = 22}) =>
      AnimatedBuilder(
        animation: opening,
        child: child,
        builder: (context, child) {
          final t = Opening.at(opening.value, begin, end);
          if (t >= 1) return child!;
          return IgnorePointer(
            ignoring: t < .6,
            child: Opacity(
              opacity: t,
              child: Transform.translate(
                offset: Offset(0, lift * (1 - t)),
                child: child,
              ),
            ),
          );
        },
      );

  // The title catches a band of light as the opening ends.
  Widget shimmer(Widget child) => AnimatedBuilder(
    animation: opening,
    child: child,
    builder: (context, child) {
      final t = Opening.at(opening.value, .8, 1, Curves.easeInOut);
      if (t <= 0 || t >= 1) return child!;
      return ShaderMask(
        blendMode: BlendMode.srcATop,
        shaderCallback: (bounds) => LinearGradient(
          colors: const [cream, cream, Color(0xffffe3a0), cream, cream],
          stops: [
            0.0,
            t - .2,
            t,
            t + .2,
            1.0,
          ].map((s) => s.clamp(0.0, 1.0).toDouble()).toList(),
        ).createShader(bounds),
        child: child,
      );
    },
  );

  @override
  void dispose() {
    clock.cancel();
    motion.dispose();
    opening.dispose();
    super.dispose();
  }

  void page(
    String title,
    Widget Function(Progress, ValueChanged<VoidCallback>) content,
  ) {
    sheet(
      context,
      title,
      p,
      (ctx, refresh) => content(p, (action) {
        widget.update(action);
        HapticFeedback.selectionClick();
        refresh(() {});
      }),
    );
  }

  Widget destination(
    IconData icon,
    Color color,
    String label,
    VoidCallback tap, {
    bool alert = false,
  }) => Expanded(
    child: TextButton(
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 1),
        foregroundColor: cream,
      ),
      onPressed: tap,
      child: Column(
        children: [
          Badge(
            isLabelVisible: alert,
            backgroundColor: const Color(0xffff826a),
            child: Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color.withAlpha(23),
                border: Border.all(color: color.withAlpha(110)),
              ),
              child: Icon(icon, size: 27, color: color),
            ),
          ),
          const SizedBox(height: 9),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    ),
  );
  @override
  Widget build(BuildContext context) {
    final theme = palettes[p.theme];
    final next = p.next;
    void levels() => openLevels(
      context,
      p,
      widget.start,
      next < 0 ? 0 : next ~/ grovesPerChapter,
    );
    BoxDecoration sky(Color top) => BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [top, top, ink, ink],
        stops: const [0, .45, .64, 1],
      ),
    );
    return Scaffold(
      body: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (_) => hurry(),
        child: DecoratedBoxTransition(
          decoration: opening.drive(
            DecorationTween(begin: sky(ink), end: sky(theme.sky)).chain(
              CurveTween(curve: const Interval(0, .4, curve: Curves.easeOut)),
            ),
          ),
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, b) {
                final width = math.min(b.maxWidth, 480.0);
                return SingleChildScrollView(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints.tightFor(
                        width: width,
                      ).copyWith(minHeight: b.maxHeight),
                      child: IntrinsicHeight(
                        child: Column(
                          children: [
                            rise(
                              .84,
                              1,
                              lift: -12,
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  6,
                                  10,
                                  0,
                                ),
                                child: Row(
                                  children: [
                                    Coins(p.coins),
                                    const SizedBox(width: 18),
                                    const Icon(Icons.star_rounded, color: gold),
                                    Text(
                                      ' ${p.totalStars}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: cream,
                                        fontSize: 16,
                                      ),
                                    ),
                                    const Spacer(),
                                    IconButton(
                                      tooltip: 'Audio settings',
                                      onPressed: widget.toggleSound,
                                      icon: Icon(
                                        p.sound || p.music
                                            ? Icons.volume_up_outlined
                                            : Icons.volume_off_outlined,
                                        color: mint,
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'How to play',
                                      onPressed: widget.help,
                                      icon: const Icon(
                                        Icons.help_outline_rounded,
                                        color: mint,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const Spacer(flex: 2),
                            rise(
                              .5,
                              .74,
                              lift: 10,
                              const Text(
                                'G A R D E N   P U Z Z L E',
                                style: caption,
                              ),
                            ),
                            rise(
                              .56,
                              .84,
                              lift: 26,
                              shimmer(
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    16,
                                    4,
                                    16,
                                    0,
                                  ),
                                  child: FittedBox(
                                    child: Text(
                                      'Bloom Flow',
                                      style: serif.copyWith(
                                        fontSize: 66,
                                        letterSpacing: -3,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(
                              width: width,
                              height: width * .68,
                              child: RepaintBoundary(
                                child: CustomPaint(
                                  painter: Pond(
                                    theme,
                                    MediaQuery.disableAnimationsOf(context)
                                        ? const AlwaysStoppedAnimation(0.0)
                                        : motion,
                                    opening,
                                  ),
                                ),
                              ),
                            ),
                            Expanded(flex: 1, child: Container(color: ink)),
                            ColoredBox(
                              color: ink,
                              child: Column(
                                children: [
                                  rise(
                                    .72,
                                    .9,
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 38,
                                      ),
                                      child: SizedBox(
                                        width: double.infinity,
                                        height: 60,
                                        child: FilledButton.icon(
                                          key: const ValueKey('play'),
                                          style: FilledButton.styleFrom(
                                            backgroundColor: gold,
                                            foregroundColor: ink,
                                            textStyle: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 19,
                                            ),
                                          ),
                                          onPressed: next < 0
                                              ? levels
                                              : () => widget.start(next),
                                          icon: const Icon(
                                            Icons.play_arrow_rounded,
                                            size: 28,
                                          ),
                                          label: Text(
                                            next < 0
                                                ? 'Replay a grove'
                                                : p.active != null
                                                ? 'Continue'
                                                : 'Play level ${next + 1}',
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  rise(
                                    .76,
                                    .93,
                                    Text(
                                      next < 0
                                          ? 'All groves restored'
                                          : p.active != null
                                          ? 'Level ${next + 1}'
                                          : chapters[next ~/ grovesPerChapter],
                                      style: serif.copyWith(fontSize: 21),
                                    ),
                                  ),
                                  const SizedBox(height: 22),
                                  rise(
                                    .8,
                                    .97,
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 9,
                                      ),
                                      child: Row(
                                        children: [
                                          destination(
                                            Icons.grid_view_rounded,
                                            mint,
                                            'Levels',
                                            levels,
                                          ),
                                          destination(
                                            Icons.card_giftcard_rounded,
                                            const Color(0xffff9a94),
                                            'Daily prizes',
                                            () => page('Daily prizes', daily),
                                            alert: p.available(today),
                                          ),
                                          destination(
                                            Icons.emoji_events_outlined,
                                            gold,
                                            'Achievements',
                                            () => page(
                                              'Achievements',
                                              achievements,
                                            ),
                                            alert: List.generate(
                                              p.badges.length,
                                              p.ready,
                                            ).contains(true),
                                          ),
                                          destination(
                                            Icons.storefront_outlined,
                                            violet,
                                            'Shop',
                                            () => page('Garden shop', shop),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 18),
                                  rise(
                                    .84,
                                    1,
                                    Column(
                                      children: [
                                        Text(
                                          '${p.best.length} / ${groves.length} groves restored',
                                          style: const TextStyle(
                                            color: mint,
                                            fontSize: 13,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        SizedBox(
                                          width: 152,
                                          child: LinearProgressIndicator(
                                            value:
                                                p.best.length / groves.length,
                                            color: theme.horizon,
                                            backgroundColor: panel,
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                ],
                              ),
                            ),
                            const Spacer(),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> sheet(
  BuildContext context,
  String title,
  Progress p,
  StatefulWidgetBuilder body,
) => showModalBottomSheet<void>(
  context: context,
  useSafeArea: true,
  isScrollControlled: true,
  backgroundColor: ink,
  showDragHandle: true,
  builder: (ctx) => SafeArea(
    child: StatefulBuilder(
      builder: (ctx, refresh) => Padding(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(title, style: serif),
                  ),
                ),
                Coins(p.coins),
                CloseButton(onPressed: () => Navigator.pop(ctx)),
              ],
            ),
            const SizedBox(height: 10),
            Flexible(child: SingleChildScrollView(child: body(ctx, refresh))),
          ],
        ),
      ),
    ),
  ),
);

Widget rowTile(
  Widget leading,
  String name,
  String detail,
  Widget trailing, {
  VoidCallback? tap,
}) => Padding(
  padding: const EdgeInsets.only(bottom: 9),
  child: Material(
    color: panel,
    borderRadius: BorderRadius.circular(18),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: tap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
        child: Row(
          children: [
            leading,
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: cream,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    detail,
                    style: const TextStyle(fontSize: 13, color: mint),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            trailing,
          ],
        ),
      ),
    ),
  ),
);
void openLevels(
  BuildContext context,
  Progress p,
  ValueChanged<int> start,
  int initialChapter,
) {
  var chapter = initialChapter.clamp(0, chapters.length - 1);
  sheet(context, 'Levels', p, (ctx, refresh) {
    void go(int c) {
      if (c == chapter || c < 0 || c >= chapters.length) return;
      HapticFeedback.selectionClick();
      refresh(() => chapter = c);
    }

    final first = chapter * grovesPerChapter;
    final last = math.min(first + grovesPerChapter, groves.length);
    final levels = [for (var i = first; i < last; i++) i];
    final earned = levels.fold(0, (n, i) => n + p.stars(i));
    final locked = levels.where((i) => !p.unlocked(i)).firstOrNull;
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragEnd: (d) {
        final v = d.primaryVelocity ?? 0;
        if (v.abs() > 250) go(chapter + (v < 0 ? 1 : -1));
      },
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: 'Previous chapter',
                    onPressed: chapter > 0 ? () => go(chapter - 1) : null,
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          'CHAPTER ${chapter + 1} / ${chapters.length}',
                          style: caption,
                        ),
                        PopupMenuButton<int>(
                          tooltip: 'Jump to chapter',
                          initialValue: chapter,
                          onSelected: go,
                          itemBuilder: (_) => [
                            for (final (i, name) in chapters.indexed)
                              PopupMenuItem(
                                value: i,
                                child: Text('Chapter ${i + 1} · $name'),
                              ),
                          ],
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: Text(
                                  chapters[chapter],
                                  style: serif.copyWith(fontSize: 23),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                              const Icon(
                                Icons.expand_more,
                                color: mint,
                                size: 17,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.star_rounded,
                              color: gold,
                              size: 16,
                            ),
                            Text(
                              ' $earned / ${levels.length * 3}',
                              style: const TextStyle(color: mint, fontSize: 13),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Next chapter',
                    onPressed: chapter < chapters.length - 1
                        ? () => go(chapter + 1)
                        : null,
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.05,
                children: [
                  for (final i in levels)
                    levelTile(p, i, () {
                      Navigator.pop(ctx);
                      start(i);
                    }),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var c = 0; c < chapters.length; c++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: c == chapter ? 18 : 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: c == chapter ? gold : panel,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                ],
              ),
              if (locked != null) ...[
                const SizedBox(height: 12),
                Text(
                  'Finish level $locked to unlock level ${locked + 1}',
                  style: const TextStyle(color: mint),
                ),
              ],
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  });
}

// One level in the grid: its number, then stars, a lock, or Play/Resume
// for the level the player is on.
Widget levelTile(Progress p, int i, VoidCallback start) {
  final open = p.unlocked(i), current = i == p.next;
  final resume = p.active == i;
  return Semantics(
    button: open,
    label:
        'Level ${i + 1}, '
        '${!open
            ? "locked"
            : current
            ? (resume ? "in progress" : "next to play")
            : "${p.stars(i)} of 3 stars"}',
    excludeSemantics: true,
    child: Material(
      color: current ? gold : panel,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey('level$i'),
        onTap: open ? start : null,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: current
                  ? const Color(0xffffe59d)
                  : open
                  ? mint.withAlpha(50)
                  : Colors.transparent,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '${i + 1}',
                    maxLines: 1,
                    style: serif.copyWith(
                      fontSize: 34,
                      height: 1.1,
                      color: current
                          ? ink
                          : open
                          ? cream
                          : mint.withAlpha(90),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              if (current)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.play_arrow_rounded, color: ink, size: 17),
                    Text(
                      resume ? ' Resume' : ' Play',
                      style: const TextStyle(
                        color: ink,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ],
                )
              else if (open)
                Stars(p.stars(i), size: 17)
              else
                Icon(Icons.lock_outline, color: mint.withAlpha(120), size: 18),
            ],
          ),
        ),
      ),
    ),
  );
}

typedef Change = ValueChanged<VoidCallback>;

Widget daily(Progress p, Change change) => StreamBuilder(
  stream: Stream.periodic(const Duration(seconds: 15), (i) => i),
  builder: (context, _) {
    final now = calendarDay(DateTime.now()),
        index = p.dailyIndex(now),
        available = p.available(now);
    return Column(
      children: [
        const Icon(Icons.card_giftcard_rounded, size: 54, color: gold),
        const SizedBox(height: 12),
        Text(
          available
              ? 'Day ${index + 1} is ready'
              : 'You collected ${dailyPrizes[index]} coins',
          style: serif.copyWith(fontSize: 25),
        ),
        const SizedBox(height: 8),
        const Text(
          'Come back each day for a bigger prize. Miss a day and the cycle starts over.',
          style: TextStyle(color: mint),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 22),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 10,
          children: [
            for (final (i, value) in dailyPrizes.indexed)
              Container(
                width: 76,
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  color: panel,
                  border: Border.all(color: index == i ? gold : panel),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  children: [
                    Text('Day ${i + 1}', style: const TextStyle(color: mint)),
                    const SizedBox(height: 8),
                    if (i < index || (i == index && !available))
                      const Icon(Icons.check_circle_rounded, color: mint)
                    else
                      Coins(value),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 22),
        FilledButton(
          onPressed: available
              ? () => change(() => p.claimDaily(calendarDay(DateTime.now())))
              : null,
          child: Text(
            available
                ? 'Claim ${dailyPrizes[index]} coins'
                : 'Come back tomorrow',
          ),
        ),
        const SizedBox(height: 12),
      ],
    );
  },
);

Widget achievements(Progress p, Change change) => Column(
  children: [
    for (final (i, b) in p.badges.indexed)
      rowTile(
        Icon(
          Icons.emoji_events_rounded,
          color: b.count >= b.goal ? gold : mint,
        ),
        b.title,
        '${b.detail} · ${math.min(b.count, b.goal)}/${b.goal}',
        p.collected.contains(i)
            ? const Icon(Icons.check_circle, color: mint)
            : p.ready(i)
            ? FilledButton(
                onPressed: () => change(() => p.collect(i)),
                child: Text('Claim ${b.prize}'),
              )
            : Coins(b.prize, plus: true),
      ),
  ],
);

Widget shop(Progress p, Change change) => Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    const Text(
      playtest
          ? 'Playtest mode. Themes and guides are free.'
          : 'Earn coins from stars, daily prizes and achievements. Buying a theme equips it immediately.',
      style: TextStyle(color: mint),
    ),
    const SizedBox(height: 16),
    const Text('GARDEN THEMES', style: caption),
    const SizedBox(height: 10),
    for (final (i, t) in palettes.indexed)
      rowTile(
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: ColoredBox(
            color: t.sky,
            child: CustomPaint(
              size: const Size(66, 53),
              painter: Pond(t, const AlwaysStoppedAnimation(0.0)),
            ),
          ),
        ),
        t.name,
        p.owned.contains(i)
            ? 'Owned'
            : playtest
            ? 'Free'
            : '${themePrices[i]} coins',
        p.theme == i
            ? const Icon(
                Icons.check_circle,
                color: mint,
                semanticLabel: 'Equipped',
              )
            : FilledButton(
                onPressed: p.owned.contains(i) || p.canAfford(themePrices[i])
                    ? () => change(() => p.useTheme(i))
                    : null,
                child: Text(p.owned.contains(i) ? 'Equip' : 'Buy'),
              ),
      ),
    const SizedBox(height: 12),
    const Text('HELPERS', style: caption),
    const SizedBox(height: 10),
    rowTile(
      const Icon(Icons.route_rounded, color: gold),
      'Grove guide',
      '${p.guides} available · ${playtest ? 'Free' : '$guidePrice coins'}',
      FilledButton(
        onPressed: p.canAfford(guidePrice) ? () => change(p.buyGuide) : null,
        child: const Text('Buy'),
      ),
    ),
    const Text(
      'Tap Guide during play to highlight each move until you finish or switch groves. Single hints are always free.',
      style: TextStyle(color: mint),
    ),
    const SizedBox(height: 16),
  ],
);
