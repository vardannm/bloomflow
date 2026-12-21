import 'dart:math' as math;

import 'package:bloom_flow/grove.dart';
import 'package:bloom_flow/menus.dart' show chapters;
import 'package:flutter_test/flutter_test.dart';

void main() {
  const expansionStart = 54;

  // Changes to starting angles, flower colors and decorative rocks alone do
  // not make a new puzzle. Compare actual mirror/valve/bud locations and sources.
  Set<(int, int)> geometry(Grove grove) => {
    for (final (index, cell) in grove.controls.indexed)
      (cell, index < grove.mirrors ? 0 : 1),
    for (final cell in grove.flowers) (cell, 2),
  };

  test('The expansion fills chapters with distinct, valid layouts', () {
    expect(groves.length, greaterThanOrEqualTo(100));
    expect(groves.length, chapters.length * grovesPerChapter);
    expect(groves[expansionStart - 1].name, 'Starlit crown');
    expect(groves.map((grove) => grove.name).toSet(), hasLength(groves.length));

    final layouts = groves.map(geometry).toList();
    for (var i = expansionStart; i < groves.length; i++) {
      final grove = groves[i];
      final cells = [...grove.controls, ...grove.flowers, ...grove.rocks];
      expect(cells.toSet(), hasLength(cells.length), reason: grove.name);
      for (final cell in cells) {
        expect(cell ~/ 10, inInclusiveRange(1, grove.n), reason: grove.name);
        expect(cell % 10, inInclusiveRange(1, grove.n), reason: grove.name);
      }
      for (var j = 0; j < i; j++) {
        final earlier = groves[j];
        final moved =
            math.max(layouts[i].length, layouts[j].length) -
            layouts[i].intersection(layouts[j]).length;
        final sourcesMoved = [
          grove.sun != earlier.sun,
          grove.moon != earlier.moon,
          grove.water != earlier.water,
        ].where((isDifferent) => isDifferent).length;
        expect(
          moved + sourcesMoved,
          greaterThanOrEqualTo(4),
          reason: '${grove.name} and ${earlier.name}',
        );
      }
    }
  });

  test('Late groves use both skies, relevant dials and bloom sequences', () {
    final sizes = <int>{}, counts = <int>{}, vines = <int>{};
    var cascades = 0;
    for (final grove in groves.skip(expansionStart)) {
      sizes.add(grove.n);
      counts.add(grove.flowers.length);
      vines.add(grove.links.length);
      final path = grove.solve(grove.start)!;
      expect(path, hasLength(grove.par), reason: grove.name);
      expect(grove.par, greaterThanOrEqualTo(17), reason: grove.name);
      expect(
        path.where((move) => move == grove.phase).length,
        greaterThanOrEqualTo(2),
        reason: grove.name,
      );
      var state = grove.start, turned = 0, bloomMoves = 0;
      var cascade = false;
      for (final move in path) {
        final next = grove.play(state, move);
        final fresh = next.grown ^ state.grown;
        if (fresh != 0) {
          bloomMoves++;
          cascade |= fresh & (fresh - 1) != 0;
        }
        if (move != grove.phase) turned |= grove.turns(move);
        state = next;
      }
      final turnCount = turned.toRadixString(2).replaceAll('0', '').length;
      expect(
        turnCount,
        greaterThanOrEqualTo(grove.phase - 1),
        reason: grove.name,
      );
      expect(bloomMoves, greaterThanOrEqualTo(3), reason: grove.name);
      if (cascade) cascades++;
    }
    expect(sizes, {6, 7});
    expect(counts, {4, 5, 6});
    expect(vines, {0, 1, 2, 3});
    expect(cascades, greaterThanOrEqualTo(5));
    expect(groves.last.par, greaterThan(groves[expansionStart - 1].par));
  });
}
