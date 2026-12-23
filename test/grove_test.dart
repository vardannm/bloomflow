import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'package:bloom_flow/grove.dart';
import 'package:bloom_flow/board.dart';

void main() {
  for (final l in groves) {
    test(l.name, () {
      final path = l.solve(l.start)!;
      expect(path.length, l.par);
      final s = path.fold<Position>(l.start, l.play);
      expect(l.won(s), isTrue);
      for (final wet in [true, false]) {
        for (final (a, b) in l.trace(s, wet).paths) {
          expect([1, 10], contains((a - b).abs()));
        }
      }
    });
  }
  test('Each move animates in order, ending at every bloom', () {
    var longest = 0.0;
    for (final l in groves) {
      var s = l.start;
      for (final i in l.solve(l.start)!) {
        final next = l.play(s, i);
        final lead = i == l.phase ? 1.5 : 3.0;
        final m = Motion(l, s, next, lead: lead);
        expect(m.end, allOf(greaterThanOrEqualTo(lead), lessThan(60)));
        longest = math.max(longest, m.end);
        for (final wet in [false, if (l.needsWater) true]) {
          for (final e in (wet ? m.water : m.light).paths) {
            final start = m.start(wet, e);
            expect(start == double.negativeInfinity || start >= lead, isTrue);
            expect(start.isInfinite && start > 0, isFalse, reason: l.name);
            final k = l.flowers.indexOf(e.$1);
            if (m.blooms.containsKey(k)) {
              expect(start, greaterThanOrEqualTo(m.blooms[k]!));
            }
            // A new segment continues a stream that has already got there.
            if (start.isFinite && e.$1 != l.source(next, wet)) {
              final paths = (wet ? m.water : m.light).paths;
              final out = Grove.steps.indexOf(e.$2 - e.$1);
              final fed = paths.where(
                (f) =>
                    f.$2 == e.$1 &&
                    l
                        .onward(
                          next,
                          wet,
                          e.$1,
                          Grove.steps.indexOf(e.$1 - f.$1),
                        )
                        .contains(out) &&
                    m.start(wet, f) + 1 <= start,
              );
              expect(fed, isNotEmpty, reason: '${l.name} $e');
            }
          }
        }
        for (final (k, p) in l.flowers.indexed) {
          final fresh = (next.grown & ~s.grown) >> k & 1 == 1;
          expect(m.blooms.containsKey(k), fresh);
          if (!fresh) continue;
          expect(m.blooms[k]!.isFinite, isTrue);
          for (final wet in [false, if (l.needsWater) true]) {
            expect(m.reach(wet, p), lessThanOrEqualTo(m.blooms[k]!));
          }
        }
        s = next;
      }
    }
    // Long moves speed up so none takes longer than the play screen allows.
    expect(longest, greaterThan(3));
  });
  test('Following onward from the source gives the traced streams', () {
    for (final l in groves) {
      for (final s in [
        l.start,
        for (final i in l.solve(l.start)!) l.play(l.start, i),
        l.solve(l.start)!.fold<Position>(l.start, l.play),
      ]) {
        for (final wet in [false, if (l.needsWater) true]) {
          final traced = l.trace(s, wet).paths.toSet();
          final source = l.source(s, wet);
          final first = (
            source,
            source +
                Grove.steps[wet
                    ? 3
                    : s.night
                    ? 2
                    : 0],
          );
          final found = {first};
          final queue = [first];
          while (queue.isNotEmpty) {
            final (p, q) = queue.removeLast();
            final d = Grove.steps.indexOf(q - p);
            for (final next in l.onward(s, wet, q, d)) {
              if (found.add((q, q + Grove.steps[next]))) {
                queue.add((q, q + Grove.steps[next]));
              }
            }
          }
          expect(found, traced, reason: l.name);
        }
      }
    }
  });
  test('Vines join two dials and turn both', () {
    for (final l in groves) {
      final ends = [
        for (final (a, b) in l.links) ...[a, b],
      ];
      expect(ends.toSet().length, ends.length, reason: l.name);
      for (final (a, b) in l.links) {
        expect(a, isNot(b));
        expect([a, b].every((i) => i >= 0 && i < l.phase), isTrue);
        for (final i in [a, b]) {
          final after = l.play(l.start, i);
          expect(after.bits ^ l.start.bits, (1 << a) | (1 << b));
        }
      }
    }
    expect(groves.where((g) => g.links.isNotEmpty), isNotEmpty);
  });
  test('A still board shows everything at once', () {
    final l = groves.first;
    final m = Motion.still(l, l.start);
    expect(m.end, 0);
    expect(m.removed(true), isEmpty);
    expect(m.removed(false), isEmpty);
    for (final e in m.light.paths) {
      expect(m.shown(false, e, 0), 1);
    }
  });
  test('Separate lanes, independent of direction', () {
    final l = groves.singleWhere((g) => g.name == 'Parallel springs');
    final wet = l.trace(l.start, true).edges;
    final dry = l.trace(l.start, false).edges;
    expect(wet.intersection(dry).length, greaterThanOrEqualTo(3));
    for (final d in [const Offset(1, 0), const Offset(0, 1)]) {
      expect((lane(d, true, true) - lane(-d, false, true)).distance, 24);
      expect(lane(d, true, false), Offset.zero);
    }
  });
  test('Source discs clear the frame', () {
    for (final l in groves) {
      for (final night in [false, if (l.moon != 0) true]) {
        final s = (
          bits: l.initial,
          grown: 0,
          night: night,
          awake: false,
          failed: 0,
        );
        final a = emitter(l, s, false), b = emitter(l, s, true);
        for (final distance in [
          night ? a.dx - l.n * 100 : -a.dx,
          if (l.needsWater) b.dy - l.n * 100,
        ]) {
          expect(distance - 32, greaterThan(10));
          expect(distance + 32, lessThan(pad));
        }
      }
    }
  });
}
