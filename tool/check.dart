import '../lib/grove.dart';

void main() {
  for (final l in groves) {
    final sol = l.solve(l.start);
    print('${l.name}: ${sol?.length} moves');
    if (sol == null ||
        sol.length != l.par ||
        !l.won(sol.fold<Position>(l.start, l.play)))
      throw StateError('Check ${l.name}');
  }
}
