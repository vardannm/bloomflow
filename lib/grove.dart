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
];
