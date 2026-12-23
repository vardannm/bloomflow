import 'dart:collection';

part 'levels.dart';
part 'grove_expansion.dart';

const grovesPerChapter = 6;

// Cells are row * 10 + column. Border emitters occupy row/column 0 or n+1.

typedef Edge = (int, int);
// failed is the offending cell, or zero while the grove is safe.
typedef Position = ({int bits, int grown, bool night, bool awake, int failed});

// Hazards occupy pass-through cells. Only unopened buds and rocks stop flow.
enum Hazard {
  frost('Frost flower', 'Sunlight wilted the frost flower. Keep it in shade.'),
  poison(
    'Poison flower',
    'Light and water met at the poison flower. Separate the streams.',
  ),
  butterfly(
    'Butterfly',
    'Water reached a sleeping butterfly. Wake it with sunlight first.',
  );

  const Hazard(this.label, this.reason);
  final String label, reason;
}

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
  final List<int> controls, flowers, rocks, frost;
  // Zero means absent. Each grove has at most one of each of these.
  final int poison, butterfly;
  bool get needsWater => water != 0;
  Iterable<(int, Hazard)> get hazards sync* {
    for (final p in frost) {
      yield (p, Hazard.frost);
    }
    if (poison != 0) yield (poison, Hazard.poison);
    if (butterfly != 0) yield (butterfly, Hazard.butterfly);
  }

  Hazard? failure(Position s) {
    if (s.failed == 0) return null;
    if (s.failed == poison) return Hazard.poison;
    if (s.failed == butterfly) return Hazard.butterfly;
    return Hazard.frost;
  }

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
    this.frost = const [],
    this.poison = 0,
    this.butterfly = 0,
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

  Position get start =>
      (bits: initial, grown: 0, night: false, awake: false, failed: 0);
  int get phase => controls.length;
  int get totalActions => phase + (moon == 0 ? 0 : 1);
  bool won(Position s) => s.failed == 0 && s.grown == (1 << flowers.length) - 1;
  bool moonBud(int i) => (moonFlowers & (1 << i)) != 0;
  int source(Position s, bool wet) => wet
      ? (n + 1) * 10 + water
      : s.night
      ? moon * 10 + n + 1
      : sun * 10;
  FlowMap trace(Position s, bool wet) {
    final result = FlowMap();
    if (wet && !needsWater) return result;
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
      if (q == poison || q == butterfly || frost.contains(q))
        result.targets.add(q);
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
    if (before.failed != 0 || won(before)) return before;
    return resolve((
      bits: action == phase ? before.bits : before.bits ^ turns(action),
      night: action == phase ? !before.night : before.night,
      grown: before.grown,
      awake: before.awake,
      failed: 0,
    ));
  }

  // A bloom only extends the streams, so their final paths include every
  // contact in a cascade. Resolve hazards before awarding the last flower.
  Position resolve(Position s) {
    while (true) {
      final light = trace(s, false).targets;
      final wet = trace(s, true).targets;
      var grown = s.grown;
      for (final (k, p) in flowers.indexed) {
        if (light.contains(p) &&
            (!needsWater || wet.contains(p)) &&
            moonBud(k) == s.night) {
          grown |= 1 << k;
        }
      }
      if (grown != s.grown) {
        s = (
          bits: s.bits,
          grown: grown,
          night: s.night,
          awake: s.awake,
          failed: 0,
        );
        continue;
      }
      var failed = 0;
      if (!s.night) {
        for (final p in frost) {
          if (light.contains(p)) {
            failed = p;
            break;
          }
        }
      }
      if (failed == 0 &&
          poison != 0 &&
          light.contains(poison) &&
          wet.contains(poison)) {
        failed = poison;
      }
      final awake = butterfly != 0 && light.contains(butterfly)
          ? !s.night
          : s.awake;
      // The butterfly must already be awake before water arrives. Moonlight
      // puts it back to sleep even if the water is already there.
      if (failed == 0 &&
          butterfly != 0 &&
          wet.contains(butterfly) &&
          (!s.awake || !awake)) {
        failed = butterfly;
      }
      return (
        bits: s.bits,
        grown: grown,
        night: s.night,
        awake: awake,
        failed: failed,
      );
    }
  }

  // Breadth-first search includes irreversible blooms and day/night switches.
  List<int>? solve(Position start) {
    if (start.failed != 0) return null;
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
        if (next.failed != 0 || prev.containsKey(next)) continue;
        prev[next] = (s, i);
        q.add(next);
      }
    }
    return null;
  }
}
