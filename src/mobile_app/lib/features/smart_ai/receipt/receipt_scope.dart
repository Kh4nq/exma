import 'dart:math' as math;
import 'ocr_geometry.dart';

/// Geometry-only safety signal, not a page detector or a target-sheet selector.
/// Same-direction, overlapping or geometry-poor sheets may remain undetected.
class ReceiptScopeAssessment {
  const ReceiptScopeAssessment(this.ambiguous, this.reason);
  final bool ambiguous;
  final String reason;
}

ReceiptScopeAssessment assessReceiptScope(OcrPageGeometry page) {
  final angles = <double>[];
  for (final block in page.blocks) {
    for (final line in block.children) {
      final points = line.corners;
      if (points.length != 4) continue;
      double length(int a, int b) =>
          math.sqrt(math.pow(points[b].x - points[a].x, 2) +
              math.pow(points[b].y - points[a].y, 2));
      if (length(1, 2) <= 0 || length(0, 1) <= 2.5 * length(1, 2)) continue;
      angles.add(
          math.atan2(points[1].y - points[0].y, points[1].x - points[0].x));
    }
  }
  if (angles.isEmpty)
    return const ReceiptScopeAssessment(
        false, 'Insufficient orientation evidence');
  // Unwrap modulo pi relative to an observed direction: a single near-vertical
  // receipt must not split at the -pi/2,+pi/2 representation boundary.
  final origin = angles.first;
  double relative(double angle) {
    var d = angle - origin;
    while (d > math.pi / 2) {
      d -= math.pi;
    }
    while (d < -math.pi / 2) {
      d += math.pi;
    }
    return d;
  }

  final sorted = angles.map(relative).toList()..sort();
  final groups = <List<double>>[];
  for (final a in sorted) {
    if (groups.isEmpty ||
        (a - groups.last[groups.last.length ~/ 2]).abs() > .40) {
      groups.add([a]);
    } else {
      groups.last.add(a);
    }
  }
  if (groups.where((g) => g.length >= 3).length > 1) {
    return const ReceiptScopeAssessment(true,
        'Document scope ambiguous: multiple supported text orientations; select or recapture one receipt');
  }
  return const ReceiptScopeAssessment(
      false, 'No conflicting supported orientations detected');
}
