// Enumerate new starts for a grove without changing its permanent geometry.
// Usage: dart tool/variants.dart <grove 1..6> <target moves> [how many]
import 'dart:io';
import '../lib/grove.dart';

void main(List<String> args) {
  final index = args.isEmpty ? 0 : (int.tryParse(args[0]) ?? 0) - 1;
  if (index < 0 || index >= groves.length) {
    stderr.writeln('Choose a grove from 1 to ${groves.length}.');
    exitCode = 64;
    return;
  }
  final l = groves[index];
  final target = args.length > 1 ? int.parse(args[1]) : l.par - 1;
  final limit = args.length > 2 ? int.parse(args[2]) : 3;
  var count = 0;
  for (int bits = 0; bits < 1 << l.controls.length && count < limit; bits++) {
    if (bits == l.initial) continue;
    final s = (bits: bits, grown: 0, night: false);
    final water = l.trace(s, true).targets;
    final light = l.trace(s, false).targets;
    if (water.any((p) => light.contains(p) && !l.moonBud(l.flowers.indexOf(p))))
      continue;
    final path = l.solve(s);
    if (path == null || path.length != target) continue;
    if (!l.won(path.fold<Position>(s, l.play)))
      throw StateError('Replay failed');
    stdout.writeln('${l.name} • initial ${s.bits} • par ${path.length}');
    count++;
  }
  if (count == 0) stdout.writeln('No alternate starts at that distance.');
}
