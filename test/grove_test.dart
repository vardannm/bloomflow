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
  test('Separate lanes, independent of direction', () {
    final l = groves.last;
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
      for (final night in [false, true]) {
        final s = (bits: l.initial, grown: 0, night: night);
        final a = emitter(l, s, false), b = emitter(l, s, true);
        expect((night ? a.dx - l.n * 100 : -a.dx) - 32 - 9, greaterThan(30));
        expect(b.dy - l.n * 100 - 32 - 9, greaterThan(30));
      }
    }
  });
}
