// Search for new groves and print the good ones as Dart code for
// lib/grove.dart. Random boards are almost never solvable, so each search
// starts from one and improves it a piece at a time: first toward more buds
// that can open, then toward a win with no dead ends, then toward a higher par.
// Usage: dart tool/generate.dart [seed] [seconds] [min par] [max par] [vines]
import 'dart:math';
import '../lib/grove.dart';

typedef Stats = ({
  int bloomed,
  bool won,
  bool dead,
  int par,
  int states,
  // Dials the shortest solution turns, counting both ends of a vine.
  int used,
  // Every dial is reached by its own stream somewhere along that solution.
  bool relevant,
});

// Explores every position. Returns null when the start already gives a pink
// bud light and water, or when there are too many positions to check.
Stats? explore(Grove l, {int limit = 70000}) {
  final start = l.start;
  final light = l.trace(start, false).targets;
  final water = l.trace(start, true).targets;
  for (final (k, p) in l.flowers.indexed) {
    if (!l.moonBud(k) && light.contains(p) && water.contains(p)) return null;
  }
  // Breadth-first, so list order is distance order.
  final index = <Position, int>{start: 0};
  final list = [start];
  final parent = <int>[-1], via = <int>[-1];
  final moves = <List<int>>[];
  var bloomed = 0;
  for (var at = 0; at < list.length; at++) {
    if (list.length > limit) return null;
    final grown = list[at].grown;
    bloomed = max(bloomed, grown.toRadixString(2).replaceAll('0', '').length);
    final row = <int>[];
    for (var i = 0; i < l.totalActions; i++) {
      final next = l.play(list[at], i);
      row.add(
        index.putIfAbsent(next, () {
          list.add(next);
          parent.add(at);
          via.add(i);
          return list.length - 1;
        }),
      );
    }
    moves.add(row);
  }
  final goal = list.indexWhere(l.won);
  if (goal < 0) {
    return (
      bloomed: bloomed,
      won: false,
      dead: true,
      par: 0,
      states: list.length,
      used: 0,
      relevant: false,
    );
  }

  // Every position must still be able to reach a win.
  final back = List.generate(list.length, (_) => <int>[]);
  for (final (from, row) in moves.indexed) {
    for (final to in row) {
      back[to].add(from);
    }
  }
  final good = List.filled(list.length, false);
  final queue = [
    for (final (i, s) in list.indexed)
      if (l.won(s)) i,
  ];
  for (final i in queue) {
    good[i] = true;
  }
  for (var at = 0; at < queue.length; at++) {
    for (final from in back[queue[at]]) {
      if (!good[from]) {
        good[from] = true;
        queue.add(from);
      }
    }
  }

  final path = <int>[], visited = <Position>[list[goal]];
  for (var i = goal; parent[i] >= 0; i = parent[i]) {
    path.add(via[i]);
    visited.add(list[parent[i]]);
  }
  var turned = 0;
  for (final a in path) {
    if (a < l.phase) turned |= l.turns(a);
  }
  final reached = <int>{};
  for (final s in visited) {
    for (final wet in [false, true]) {
      for (final (_, q) in l.trace(s, wet).paths) {
        final i = l.controls.indexOf(q);
        if (i >= 0 && (i >= l.mirrors) == wet) reached.add(i);
      }
    }
  }
  return (
    bloomed: bloomed,
    won: true,
    dead: good.contains(false),
    par: path.length,
    states: list.length,
    used: turned.toRadixString(2).replaceAll('0', '').length,
    relevant: reached.length == l.phase,
  );
}

Grove make(
  Grove l, {
  int? n,
  int? sun,
  int? moon,
  int? water,
  List<int>? controls,
  List<int>? flowers,
  int? moonFlowers,
  List<int>? rocks,
  int? initial,
  List<(int, int)>? links,
}) => Grove(
  l.name,
  n ?? l.n,
  sun ?? l.sun,
  moon ?? l.moon,
  water ?? l.water,
  controls ?? l.controls,
  l.mirrors,
  flowers ?? l.flowers,
  moonFlowers ?? l.moonFlowers,
  rocks ?? l.rocks,
  initial ?? l.initial,
  0,
  links: links ?? l.links,
);

List<int> cells(int n) => [
  for (var y = 1; y <= n; y++)
    for (var x = 1; x <= n; x++) y * 10 + x,
];

Grove random(Random r, int vines) {
  final n = r.nextBool() ? 6 : 7;
  final all = cells(n)..shuffle(r);
  final mirrors = 3 + r.nextInt(3), valves = 2 + r.nextInt(3);
  final flowers = 4 + r.nextInt(3);
  var take = 0;
  List<int> pick(int count) => all.sublist(take, take += count);
  final ends = [for (var i = 0; i < mirrors + valves; i++) i]..shuffle(r);
  return Grove(
    'Candidate',
    n,
    1 + r.nextInt(n),
    1 + r.nextInt(n),
    1 + r.nextInt(n),
    pick(mirrors + valves),
    mirrors,
    pick(flowers),
    // At least one bud of each colour.
    1 + r.nextInt((1 << flowers) - 2),
    pick(4),
    r.nextInt(1 << (mirrors + valves)),
    0,
    links: [
      for (var v = 0; v < min(vines, ends.length ~/ 2); v++)
        (min(ends[2 * v], ends[2 * v + 1]), max(ends[2 * v], ends[2 * v + 1])),
    ],
  );
}

// One small change: move a piece, flip a start setting, move a source or
// move one end of a vine to another dial.
Grove mutate(Grove l, Random r) {
  final used = {...l.controls, ...l.flowers, ...l.rocks};
  final free = cells(l.n).where((c) => !used.contains(c)).toList();
  List<int> moved(List<int> list) {
    final copy = [...list];
    copy[r.nextInt(copy.length)] = free[r.nextInt(free.length)];
    return copy;
  }

  switch (r.nextInt(10)) {
    case 0 || 1 || 2:
      return make(l, controls: moved(l.controls));
    case 3 || 4:
      return make(l, flowers: moved(l.flowers));
    case 5:
      return make(l, rocks: moved(l.rocks));
    case 6:
      return make(l, initial: l.initial ^ (1 << r.nextInt(l.phase)));
    case 7:
      final mask = l.moonFlowers ^ (1 << r.nextInt(l.flowers.length));
      final all = (1 << l.flowers.length) - 1;
      return mask == 0 || mask == all ? l : make(l, moonFlowers: mask);
    case 8 when l.links.isNotEmpty:
      final links = [...l.links];
      final v = r.nextInt(links.length);
      final loose = [
        for (var i = 0; i < l.phase; i++)
          if (l.partner(i) == null) i,
      ];
      if (loose.isEmpty) return l;
      final keep = r.nextBool() ? links[v].$1 : links[v].$2;
      final other = loose[r.nextInt(loose.length)];
      links[v] = (min(keep, other), max(keep, other));
      return make(l, links: links);
    default:
      final side = r.nextInt(3), at = 1 + r.nextInt(l.n);
      return side == 0
          ? make(l, sun: at)
          : side == 1
          ? make(l, moon: at)
          : make(l, water: at);
  }
}

bool fits(Grove l, Stats s, int low, int high) =>
    s.won &&
    !s.dead &&
    s.relevant &&
    s.par >= low &&
    s.par <= high &&
    s.used >= l.phase - 1;

// Vines matter when the same board without them plays differently.
bool vinesMatter(Grove l, Stats s) {
  if (l.links.isEmpty) return true;
  final plain = explore(make(l, links: const []));
  return plain == null || !plain.won || plain.dead || plain.par != s.par;
}

int score(Grove l, Stats? s, int high) {
  if (s == null) return -1;
  var total = s.bloomed * 1000;
  if (s.won) total += 200;
  if (s.won && !s.dead) {
    total +=
        300 +
        (s.relevant ? 100 : 0) +
        min(s.par, high) * 40 +
        s.used * 15 +
        min(s.states, 20000) ~/ 1000;
  }
  return total;
}

String code(Grove l, int par) =>
    '''  Grove(
    '${l.name}',
    ${l.n},
    ${l.sun},
    ${l.moon},
    ${l.water},
    ${l.controls},
    ${l.mirrors},
    ${l.flowers},
    ${l.moonFlowers},
    ${l.rocks},
    ${l.initial},
    $par,${l.links.isEmpty ? '' : '\n    links: ${l.links},'}
  ),''';

void main(List<String> args) {
  int arg(int i, int fallback) =>
      args.length > i ? int.parse(args[i]) : fallback;
  final r = Random(arg(0, 1));
  final seconds = arg(1, 60), low = arg(2, 11), high = arg(3, 16);
  final vines = arg(4, 0);
  final clock = Stopwatch()..start();
  var climbs = 0;
  while (clock.elapsed.inSeconds < seconds) {
    climbs++;
    var current = random(r, vines);
    var stats = explore(current);
    var points = score(current, stats, high);
    (Grove, Stats)? best;
    for (var step = 0; step < 1500; step++) {
      final next = mutate(current, r);
      final s = explore(next);
      final p = score(next, s, high);
      if (p < points) continue;
      (current, stats, points) = (next, s, p);
      if (s != null &&
          fits(next, s, low, high) &&
          (best == null ||
              s.par > best.$2.par ||
              (s.par == best.$2.par && s.states > best.$2.states)) &&
          vinesMatter(next, s)) {
        best = (next, s);
      }
    }
    if (best == null) continue;
    final (l, s) = best;
    print(
      '// par ${s.par}, states ${s.states}, '
      'controls ${s.used}/${l.phase}, flowers ${l.flowers.length}, '
      'vines ${l.links.length}',
    );
    print(code(l, s.par));
  }
  print('// $climbs searches in ${clock.elapsed.inSeconds} s.');
}
