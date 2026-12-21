import 'dart:collection';

part 'grove_expansion.dart';

// Cells are row * 10 + column. Border emitters occupy row/column 0 or n+1.
typedef Edge = (int, int);
typedef Position = ({int bits, int grown, bool night});

class FlowMap {
  final paths = <Edge>[];
  final targets = <int>{};
  final edges = <Edge>{};
  void add(int p, int q) {
    paths.add((p, q));
    edges.add(p < q ? (p, q) : (q, p));
  }
}

class Grove {
  final String name;
  final int n, sun, moon, water, mirrors, moonFlowers, initial, par;
  final List<int> controls, flowers, rocks;
  // Optional line shown under the board while the grove is unsolved.
  final String? tip;
  // Pairs of control indexes joined by a vine. Tapping either end turns
  // both. A control belongs to at most one vine.
  final List<(int, int)> links;
  const Grove(
    this.name,
    this.n,
    this.sun,
    this.moon,
    this.water,
    this.controls,
    this.mirrors,
    this.flowers,
    this.moonFlowers,
    this.rocks,
    this.initial,
    this.par, {
    this.tip,
    this.links = const [],
  });
  // The control joined to control i by a vine, if any.
  int? partner(int i) {
    for (final (a, b) in links) {
      if (a == i) return b;
      if (b == i) return a;
    }
    return null;
  }

  // Bits that change when control i is tapped.
  int turns(int i) {
    final other = partner(i);
    return (1 << i) | (other == null ? 0 : 1 << other);
  }

  Position get start => (bits: initial, grown: 0, night: false);
  int get phase => controls.length;
  int get totalActions => phase + (moon == 0 ? 0 : 1);
  bool won(Position s) => s.grown == (1 << flowers.length) - 1;
  bool moonBud(int i) => (moonFlowers & (1 << i)) != 0;
  int source(Position s, bool wet) => wet
      ? (n + 1) * 10 + water
      : s.night
      ? moon * 10 + n + 1
      : sun * 10;
  FlowMap trace(Position s, bool wet) {
    final result = FlowMap();
    final queue = [
      (
        source(s, wet),
        wet
            ? 3
            : s.night
            ? 2
            : 0,
      ),
    ];
    final seen = <int>{};
    while (queue.isNotEmpty) {
      final (p, d) = queue.removeLast();
      final q = p + const [1, 10, -1, -10][d];
      if (!seen.add(q * 4 + d)) continue;
      result.add(p, q);
      if (q % 10 < 1 ||
          q % 10 > n ||
          q < 10 ||
          q >= 10 * (n + 1) ||
          rocks.contains(q))
        continue;
      final k = flowers.indexOf(q);
      if (k >= 0) {
        if (s.grown & (1 << k) == 0) {
          result.targets.add(q);
          continue;
        }
        if (!wet) {
          queue.add((q, d ^ 1));
          queue.add((q, d ^ 3));
        }
      }
      final i = controls.indexOf(q);
      final reflected = i >= 0 && (i >= mirrors) == wet;
      queue.add((q, reflected ? d ^ ((s.bits >> i) & 1 == 1 ? 1 : 3) : d));
    }
    return result;
  }

  // Directions (indexes into steps) a stream leaves cell q in after entering
  // it heading d. Empty where it stops: off the board, at a rock or at a
  // closed bud. Follows the same rules as trace, which stays separate
  // because the solver calls it millions of times.
  static const steps = [1, 10, -1, -10];
  List<int> onward(Position s, bool wet, int q, int d) {
    if (q % 10 < 1 ||
        q % 10 > n ||
        q < 10 ||
        q >= 10 * (n + 1) ||
        rocks.contains(q))
      return const [];
    final k = flowers.indexOf(q);
    if (k >= 0 && s.grown & (1 << k) == 0) return const [];
    final i = controls.indexOf(q);
    final reflected = i >= 0 && (i >= mirrors) == wet;
    return [
      if (k >= 0 && !wet) ...[d ^ 1, d ^ 3],
      reflected ? d ^ ((s.bits >> i) & 1 == 1 ? 1 : 3) : d,
    ];
  }

  Position play(Position before, int action) {
    assert(action >= 0 && action < totalActions);
    var s = (
      bits: action == phase ? before.bits : before.bits ^ turns(action),
      grown: before.grown,
      night: action == phase ? !before.night : before.night,
    );
    while (true) {
      final light = trace(s, false).targets;
      final water = trace(s, true).targets;
      final bud = flowers.indexWhere(
        (p) =>
            light.contains(p) &&
            water.contains(p) &&
            moonBud(flowers.indexOf(p)) == s.night,
      );
      if (bud < 0) return s;
      s = (bits: s.bits, grown: s.grown | (1 << bud), night: s.night);
    }
  }

  // Breadth-first search includes irreversible blooms and day/night switches.
  List<int>? solve(Position start) {
    final q = Queue<Position>()..add(start);
    final prev = <Position, (Position, int)?>{start: null};
    while (q.isNotEmpty) {
      var s = q.removeFirst();
      if (won(s)) {
        final path = <int>[];
        while (prev[s] != null) {
          final (last, i) = prev[s]!;
          path.add(i);
          s = last;
        }
        return path.reversed.toList();
      }
      for (var i = 0; i < totalActions; i++) {
        final next = play(s, i);
        if (prev.containsKey(next)) continue;
        prev[next] = (s, i);
        q.add(next);
      }
    }
    return null;
  }
}

const grovesPerChapter = 6;

const groves = [
  Grove(
    'First light',
    6,
    2,
    0,
    5,
    [22, 45, 41, 61],
    1,
    [42, 62],
    0,
    [14, 26, 33, 54],
    4,
    4,
  ),
  Grove(
    'Moon lilies',
    6,
    5,
    1,
    5,
    [15, 55, 51, 31],
    1,
    [52, 32, 35],
    4,
    [13, 24, 43, 46, 64],
    9,
    5,
    tip: 'Pink needs sun. Lilac needs moonlight. Both need water to bloom.',
  ),
  Grove(
    'Rain garden',
    6,
    4,
    5,
    4,
    [42, 64, 63, 53, 66],
    1,
    [56, 26, 51, 52],
    2,
    [62, 15, 23, 43],
    18,
    6,
  ),
  Grove(
    'High meadow',
    7,
    1,
    1,
    7,
    [44, 37, 33, 53, 13],
    1,
    [55, 43, 17, 15, 14],
    7,
    [64, 65, 41, 62],
    21,
    6,
  ),
  Grove(
    'Parallel springs',
    6,
    3,
    5,
    2,
    [35, 32, 36, 56, 51, 21],
    1,
    [55, 53, 23],
    2,
    [12, 16, 44, 64],
    40,
    7,
    tip:
        'Follow the arrows. Light and water travel side by side on shared paths.',
  ),
  Grove(
    'Silver cascade',
    7,
    7,
    3,
    6,
    [74, 36, 24, 66, 61, 41, 47, 27],
    3,
    [62, 64, 42, 44, 46, 26],
    16,
    [15, 21, 23, 55, 57, 75],
    39,
    9,
    tip: 'Grow flowers to split light toward the other buds.',
  ),
  Grove(
    'Lilac bend',
    6,
    2,
    3,
    1,
    [22, 31, 41, 43, 13],
    2,
    [42, 11, 12, 51],
    8,
    [24, 64, 16, 56],
    15,
    7,
  ),
  Grove(
    'Dappled steps',
    6,
    4,
    6,
    6,
    [43, 66, 61, 51],
    1,
    [62, 63, 64, 54],
    5,
    [31, 15, 23, 13],
    8,
    8,
  ),
  Grove(
    'Honey brook',
    6,
    4,
    6,
    4,
    [46, 64, 65, 55, 53, 56],
    1,
    [36, 43, 63],
    5,
    [14, 33, 62, 16],
    47,
    8,
  ),
  Grove(
    'Pale iris',
    6,
    4,
    3,
    4,
    [33, 64, 62, 66, 42],
    1,
    [45, 46, 43, 16],
    14,
    [24, 51, 14, 25],
    27,
    8,
  ),
  Grove(
    'Orchid pool',
    7,
    7,
    5,
    2,
    [54, 72, 73, 63],
    1,
    [64, 61, 71, 66],
    7,
    [23, 33, 75, 45],
    5,
    8,
  ),
  Grove(
    'Low tide',
    7,
    6,
    7,
    5,
    [76, 75, 77, 67],
    1,
    [63, 71, 66, 61, 62],
    23,
    [45, 31, 46, 22],
    6,
    8,
  ),
  Grove(
    'Dragonfly reeds',
    6,
    6,
    5,
    3,
    [62, 53, 51, 55],
    1,
    [15, 61, 52, 31, 25, 35],
    53,
    [16, 44, 42, 24],
    15,
    8,
  ),
  Grove(
    'The lookout',
    7,
    1,
    5,
    2,
    [53, 76, 62, 61, 11, 63],
    2,
    [16, 73, 13],
    5,
    [65, 35, 52, 27],
    18,
    9,
  ),
  Grove(
    'Water stairs',
    7,
    3,
    7,
    6,
    [66, 63, 76, 77, 37],
    2,
    [33, 71, 73, 36],
    13,
    [55, 21, 26, 11],
    11,
    9,
  ),
  Grove(
    'Wild mint',
    6,
    3,
    3,
    5,
    [61, 45, 65, 64, 44, 35],
    1,
    [31, 66, 36],
    6,
    [55, 56, 12, 14],
    18,
    9,
  ),
  Grove(
    'Starfall',
    6,
    4,
    5,
    5,
    [55, 45, 65, 66, 63],
    2,
    [16, 56, 43],
    6,
    [32, 23, 35, 51],
    8,
    8,
  ),
  Grove(
    'Two lanterns',
    6,
    5,
    5,
    1,
    [31, 46, 21, 22, 61, 62],
    2,
    [32, 52, 41, 26],
    2,
    [33, 16, 65, 63],
    55,
    9,
  ),
  Grove(
    'Crescent path',
    6,
    6,
    4,
    5,
    [66, 45, 43, 23, 24],
    1,
    [44, 63, 54, 46],
    11,
    [16, 22, 13, 35],
    15,
    9,
  ),
  Grove(
    'Midnight rain',
    6,
    4,
    5,
    5,
    [33, 54, 45, 46, 41, 36],
    2,
    [44, 51, 43, 32, 21],
    1,
    [14, 66, 22, 23],
    12,
    9,
  ),
  Grove(
    'Firefly hollow',
    7,
    7,
    7,
    7,
    [63, 73, 77, 72, 62],
    2,
    [66, 74, 64, 61, 75],
    27,
    [25, 36, 24, 26],
    16,
    9,
  ),
  Grove(
    'Velvet sky',
    6,
    4,
    4,
    6,
    [44, 66, 65, 55, 53],
    1,
    [63, 43, 13, 56, 54],
    16,
    [12, 26, 36, 16],
    1,
    10,
  ),
  Grove(
    'Glass orchard',
    6,
    4,
    6,
    1,
    [12, 62, 61, 66, 46, 43, 13],
    2,
    [44, 11, 16, 63],
    14,
    [21, 51, 25, 35],
    12,
    10,
  ),
  Grove(
    'Rosy fingers',
    6,
    6,
    5,
    2,
    [53, 35, 55, 52, 54, 64],
    3,
    [24, 66, 63, 14, 34, 65],
    43,
    [41, 33, 42, 26],
    45,
    10,
  ),
  Grove(
    'Forked river',
    7,
    5,
    2,
    4,
    [53, 63, 24, 34, 64, 61, 31, 67, 37],
    4,
    [62, 32, 66, 36],
    10,
    [13, 17, 43, 45, 72, 76],
    334,
    7,
    tip: 'Use the bottom valve to feed both sides, one at a time.',
  ),
  Grove(
    'Light maze',
    6,
    5,
    5,
    5,
    [35, 65, 54, 66, 45, 44, 34],
    4,
    [31, 32, 36, 55, 46, 64],
    58,
    [24, 62, 11, 43],
    43,
    11,
  ),
  Grove(
    'Dawn chorus',
    6,
    3,
    3,
    4,
    [44, 65, 34, 35, 64, 63, 43, 41],
    4,
    [46, 21, 66, 31],
    13,
    [51, 12, 24, 14],
    72,
    11,
  ),
  Grove(
    'The four mirrors',
    6,
    1,
    1,
    5,
    [45, 15, 32, 12, 55, 56, 54],
    4,
    [34, 66, 44, 36, 64],
    6,
    [62, 21, 13, 41],
    99,
    12,
  ),
  Grove(
    'The twin canopies',
    7,
    3,
    7,
    4,
    [34, 44, 54, 64, 57, 77, 74, 72, 76],
    6,
    [62, 42, 22, 66, 46, 26],
    41,
    [13, 17, 21, 51, 37, 15],
    272,
    12,
    tip: 'Your flowers stay open when day turns to night.',
  ),
  Grove(
    'Eternal spring',
    7,
    3,
    7,
    3,
    [77, 37, 13, 73, 23, 25, 75],
    4,
    [15, 71, 76, 35, 74, 72],
    40,
    [16, 54, 62, 22],
    21,
    14,
  ),
  // Chapter 6, found with tool/generate.dart.
  Grove(
    'Willow hush',
    6,
    3,
    2,
    6,
    [22, 46, 42, 16, 43, 26, 23],
    4,
    [13, 45, 44, 41, 24, 33],
    31,
    [35, 34, 62, 63],
    71,
    12,
  ),
  Grove(
    'Lantern ferns',
    6,
    3,
    5,
    3,
    [31, 14, 12, 41, 63, 23, 24],
    5,
    [43, 33, 64, 22, 53],
    26,
    [15, 25, 21, 11],
    36,
    13,
  ),
  Grove(
    'Hidden spring',
    6,
    4,
    1,
    3,
    [15, 22, 45, 52, 23, 51, 55, 21],
    4,
    [26, 54, 65, 25, 41],
    10,
    [61, 66, 56, 36],
    131,
    14,
  ),
  Grove(
    'Quiet harbor',
    6,
    5,
    6,
    6,
    [66, 41, 21, 35, 33, 55, 53, 36],
    4,
    [23, 15, 56, 46, 25, 65],
    7,
    [11, 62, 16, 13],
    36,
    15,
  ),
  Grove(
    'Night orchard',
    6,
    5,
    4,
    2,
    [12, 13, 33, 45, 34, 44, 32],
    3,
    [65, 15, 42, 35, 31, 55],
    7,
    [56, 61, 36, 63],
    65,
    16,
  ),
  Grove(
    'Last bloom',
    7,
    4,
    3,
    4,
    [72, 32, 42, 25, 65, 64, 26],
    3,
    [36, 66, 75, 22, 16, 76],
    22,
    [53, 57, 51, 71],
    62,
    17,
  ),
  // Chapter 7 adds vines, found with tool/generate.dart.
  Grove(
    'Ivy steps',
    6,
    5,
    6,
    6,
    [25, 41, 66, 44, 16, 11],
    4,
    [15, 14, 26, 56, 36, 21],
    57,
    [61, 63, 62, 33],
    40,
    10,
    links: [(4, 5)],
    tip: 'Find the two valves marked 1. Turning either turns both.',
  ),
  Grove(
    'Twin tendrils',
    6,
    6,
    6,
    3,
    [62, 52, 63, 44, 54, 53, 46],
    3,
    [43, 66, 16, 51, 64],
    23,
    [31, 41, 12, 24],
    25,
    11,
    links: [(1, 2), (0, 3)],
    tip: 'Match the numbers: tap a 1 to turn both 1s, or a 2 to turn both 2s.',
  ),
  Grove(
    'Bramble gate',
    6,
    1,
    3,
    4,
    [34, 12, 41, 62, 13, 14, 63, 15],
    4,
    [25, 65, 61, 24, 64],
    9,
    [66, 26, 31, 55],
    53,
    13,
    links: [(0, 1), (2, 3)],
  ),
  Grove(
    'Woven arbor',
    6,
    2,
    6,
    6,
    [15, 16, 66, 36, 35, 26, 22, 61, 62],
    5,
    [41, 65, 42, 46, 25],
    25,
    [13, 33, 53, 31],
    449,
    14,
    links: [(2, 3), (1, 7)],
  ),
  Grove(
    'Knotted roots',
    6,
    3,
    1,
    1,
    [35, 31, 21, 32, 51, 55, 16, 15],
    4,
    [65, 11, 66, 26, 46, 36],
    27,
    [63, 43, 42, 62],
    48,
    16,
    links: [(0, 6), (1, 7), (3, 4)],
  ),
  Grove(
    'Evergreen',
    7,
    6,
    6,
    7,
    [34, 66, 26, 22, 24, 13, 43, 47],
    5,
    [44, 12, 23, 73, 33, 46],
    50,
    [74, 35, 16, 52],
    48,
    17,
    links: [(3, 4), (0, 6), (2, 5)],
  ),
  // Chapters 8 and 9, found with tool/generate.dart.
  Grove(
    'Mist pool',
    7,
    5,
    6,
    7,
    [47, 23, 56, 22, 67, 37, 32],
    5,
    [33, 62, 34, 57, 36],
    14,
    [17, 21, 63, 64],
    77,
    14,
  ),
  Grove(
    'Fern hollow',
    7,
    6,
    3,
    4,
    [44, 35, 76, 77, 64, 17, 67, 62],
    4,
    [14, 65, 32, 66, 47],
    18,
    [31, 56, 51, 73],
    218,
    14,
    links: [(2, 7)],
  ),
  Grove(
    'Owl branch',
    6,
    3,
    3,
    6,
    [51, 66, 65, 26, 31, 32, 36, 42],
    5,
    [33, 41, 45, 22, 44],
    25,
    [61, 21, 63, 16],
    131,
    15,
    links: [(3, 6)],
  ),
  Grove(
    'Hazel ring',
    7,
    1,
    5,
    5,
    [16, 55, 37, 14, 25, 24, 27],
    4,
    [35, 77, 65, 47, 26, 34],
    23,
    [33, 72, 62, 74],
    34,
    16,
  ),
  Grove(
    'Bellflower',
    6,
    3,
    6,
    5,
    [42, 14, 26, 24, 34, 11, 15],
    5,
    [21, 12, 25, 16, 65, 41],
    27,
    [52, 54, 61, 64],
    120,
    16,
    links: [(0, 5), (2, 4)],
  ),
  Grove(
    'Cedar shade',
    6,
    2,
    3,
    5,
    [53, 54, 24, 25, 35, 51, 45, 46, 41],
    5,
    [56, 65, 43, 52, 44],
    7,
    [64, 31, 15, 33],
    401,
    17,
  ),
  Grove(
    'Thorn arch',
    7,
    6,
    1,
    2,
    [75, 14, 54, 62, 25, 12, 77, 11, 71],
    5,
    [61, 13, 67, 52, 74, 22],
    45,
    [27, 43, 46, 37],
    159,
    16,
    links: [(4, 8), (0, 3)],
  ),
  Grove(
    'Sage terrace',
    6,
    3,
    6,
    3,
    [42, 32, 45, 62, 12, 35, 15, 13, 31],
    5,
    [14, 25, 11, 34, 33, 43],
    45,
    [16, 46, 56, 24],
    165,
    17,
    links: [(5, 8)],
  ),
  Grove(
    'Clover knot',
    7,
    3,
    7,
    6,
    [25, 26, 76, 33, 56, 52, 62, 32],
    4,
    [63, 61, 53, 57, 34, 66],
    57,
    [14, 24, 11, 47],
    170,
    17,
    links: [(0, 7), (2, 3), (1, 4)],
  ),
  Grove(
    'Star moss',
    6,
    2,
    2,
    2,
    [23, 55, 14, 35, 34, 12, 11],
    5,
    [31, 16, 51, 15, 13, 41],
    50,
    [66, 46, 63, 43],
    120,
    18,
  ),
  Grove(
    'Bramble crown',
    7,
    6,
    6,
    5,
    [15, 65, 27, 22, 16, 52, 32, 35],
    5,
    [42, 12, 37, 45, 33, 36],
    14,
    [43, 51, 46, 74],
    205,
    18,
    links: [(1, 2), (5, 7)],
  ),
  Grove(
    'Starlit crown',
    6,
    4,
    4,
    5,
    [41, 61, 11, 51, 13, 43, 46, 45, 33],
    5,
    [55, 63, 36, 56, 31, 32],
    42,
    [24, 26, 66, 25],
    388,
    19,
    links: [(4, 8), (2, 7), (3, 6)],
  ),
  ..._expansion,
];
