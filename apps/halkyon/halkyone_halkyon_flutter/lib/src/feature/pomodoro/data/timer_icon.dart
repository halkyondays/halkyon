import 'dart:math' as math;
import 'dart:typed_data';

import 'package:halkyone_halkyon_flutter/src/core/desktop/status_notifier_item.dart';

/// The timer's icon at 24 and 48 pixels: Lucide's timer, white on nothing,
/// for the dark top bar; drawn here, since a snap's icons are out of the
/// shell's reach.
final List<IndicatorIcon> timerIcons = [
  for (final size in [24, 48]) (size: size, argb: timerIcon(size)),
];

/// Lucide's timer icon at [size] pixels square, as ARGB32 in network byte
/// order: a circle of radius 8 around (12, 14), a hand to (15, 11) and a
/// button from (10, 2) to (14, 2), all 2 wide with round ends, on a 24 grid.
Uint8List timerIcon(int size) {
  final scale = size / 24;
  const samples = 4;
  double segment(
    double x,
    double y,
    double ax,
    double ay,
    double bx,
    double by,
  ) {
    final dx = bx - ax;
    final dy = by - ay;
    final t = (((x - ax) * dx + (y - ay) * dy) / (dx * dx + dy * dy)).clamp(
      0.0,
      1.0,
    );
    return math.sqrt(
      math.pow(x - ax - t * dx, 2) + math.pow(y - ay - t * dy, 2),
    );
  }

  bool inked(double x, double y) =>
      (math.sqrt(math.pow(x - 12, 2) + math.pow(y - 14, 2)) - 8).abs() <= 1 ||
      segment(x, y, 12, 14, 15, 11) <= 1 ||
      segment(x, y, 10, 2, 14, 2) <= 1;

  final pixels = Uint8List(size * size * 4);
  for (var row = 0; row < size; row++) {
    for (var column = 0; column < size; column++) {
      var covered = 0;
      for (var sy = 0; sy < samples; sy++) {
        for (var sx = 0; sx < samples; sx++) {
          if (inked(
            (column + (sx + 0.5) / samples) / scale,
            (row + (sy + 0.5) / samples) / scale,
          )) {
            covered++;
          }
        }
      }
      final at = (row * size + column) * 4;
      pixels
        ..[at] = (255 * covered / (samples * samples)).round()
        ..[at + 1] = 255
        ..[at + 2] = 255
        ..[at + 3] = 255;
    }
  }
  return pixels;
}
