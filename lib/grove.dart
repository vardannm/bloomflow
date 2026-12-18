import 'dart:collection';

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
    this.par,
  );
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

  Position play(Position before, int action) {
    assert(action >= 0 && action < totalActions);
    var s = (
      bits: action == phase ? before.bits : before.bits ^ (1 << action),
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
];
