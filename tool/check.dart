import 'dart:collection';
import '../lib/grove.dart';

// Every position reachable from the start, with the positions one move away.
// Its size is a rough measure of how much a player has to search, which par
// alone does not show.
Map<Position, List<Position>> reachable(Grove l) {
  final moves = <Position, List<Position>>{};
  final queue = Queue<Position>()..add(l.start);
  while (queue.isNotEmpty) {
    final s = queue.removeFirst();
    if (moves.containsKey(s)) continue;
    moves[s] = l.won(s)
        ? []
        : [for (var i = 0; i < l.totalActions; i++) l.play(s, i)];
    queue.addAll(
      moves[s]!.where((n) => n.failed == 0 && !moves.containsKey(n)),
    );
  }
  return moves;
}

// Positions from which no sequence of moves wins.
Iterable<Position> deadEnds(Grove l, Map<Position, List<Position>> moves) {
  final good = {
    for (final s in moves.keys)
      if (l.won(s)) s,
  };
  for (var grew = true; grew;) {
    grew = false;
    for (final s in moves.keys) {
      if (!good.contains(s) && moves[s]!.any(good.contains)) {
        grew = good.add(s);
      }
    }
  }
  return moves.keys.where((s) => !good.contains(s));
}

void main() {
  print('Level  Par  States  Vines  Grove');
  for (final (i, l) in groves.indexed) {
    if (l.resolve(l.start) != l.start)
      throw StateError('Unsafe start: ${l.name}');
    final sol = l.solve(l.start);
    if (sol == null ||
        sol.length != l.par ||
        !l.won(sol.fold<Position>(l.start, l.play)))
      throw StateError('Check ${l.name}');
    final states = reachable(l);
    final triggered = {
      for (final row in states.values)
        for (final s in row)
          if (s.failed != 0) s.failed,
    };
    for (final (p, _) in l.hazards) {
      if (!triggered.contains(p))
        throw StateError('Unreachable hazard at $p in ${l.name}');
    }
    // Blooms cannot be undone, so make sure no position is a dead end.
    if (deadEnds(l, states).isNotEmpty) {
      throw StateError('${l.name} can get stuck');
    }
    print(
      '${'${i + 1}'.padLeft(5)}  ${'${l.par}'.padLeft(3)}  '
      '${'${states.length}'.padLeft(6)}  ${'${l.links.length}'.padLeft(5)}  '
      '${l.name}',
    );
  }
}
