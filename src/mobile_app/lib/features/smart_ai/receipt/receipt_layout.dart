import 'dart:math' as math;

import 'ocr_geometry.dart';

typedef OcrRegionId = ({int block, int line, int element});

class ReceiptToken {
  const ReceiptToken(this.text, this.box, this.source, this.y);

  final String text;
  final OcrBox box;
  final OcrRegionId source;
  final double y;

  double get x => (box.left + box.right) / 2;
  double get height => box.bottom - box.top;
}

class ReceiptBand {
  const ReceiptBand(this.tokens, this.y, this.height, this.ambiguous);

  final List<ReceiptToken> tokens;
  final double y;
  final double height;
  final bool ambiguous;

  String get text => tokens.map((token) => token.text).join(' ');
}

class ReceiptLayout {
  const ReceiptLayout(this.bands, this.glyphHeight, this.width);

  final List<ReceiptBand> bands;
  final double glyphHeight;
  final double width;
}

/// Geometric reconstruction only. The parser interprets cells and business fields.
class ReceiptLayoutReconstructor {
  const ReceiptLayoutReconstructor();

  ReceiptLayout? reconstruct(OcrPageGeometry page) {
    final nodes = <(OcrTextRegion, OcrRegionId)>[];
    final slopes = <double>[];
    for (final (b, block) in page.blocks.indexed) {
      for (final (l, line) in block.children.indexed) {
        final corners = line.corners;
        if (corners.length == 4) {
          final dx = corners[1].x - corners[0].x;
          final dy = corners[1].y - corners[0].y;
          if (dx > 0 && (dy / dx).abs() <= .55) slopes.add(dy / dx);
        }
        final elements = line.children;
        // Falling back to the whole line preserves tokens whose element geometry is incomplete.
        if (elements.isNotEmpty &&
            elements.every((node) => _bounds(node) != null)) {
          for (final (e, element) in elements.indexed) {
            nodes.add((element, (block: b, line: l, element: e)));
          }
        } else {
          nodes.add((line, (block: b, line: l, element: -1)));
        }
      }
      if (block.children.isEmpty)
        nodes.add((block, (block: b, line: -1, element: -1)));
    }
    final slope = slopes.isEmpty ? 0.0 : medianLayoutValue(slopes);
    final positioned = <ReceiptToken>[];
    for (final (node, source) in nodes) {
      final bounds = _bounds(node);
      final text = node.text.trim();
      if (bounds == null ||
          text.isEmpty ||
          bounds.right <= 0 ||
          bounds.bottom <= 0 ||
          bounds.left >= page.width ||
          bounds.top >= page.height) continue;
      final x = (bounds.left + bounds.right) / 2;
      final center = (bounds.top + bounds.bottom) / 2;
      positioned.add(ReceiptToken(
          text, bounds, source, center - slope * (x - page.width / 2)));
    }
    if (positioned.isEmpty) return null;
    final glyphHeight =
        medianLayoutValue(positioned.map((token) => token.height).toList());
    positioned.sort((a, b) => a.y.compareTo(b.y));

    final bands = <_BandBuilder>[];
    for (final token in positioned) {
      final nearby = <(_BandBuilder, double)>[];
      for (var i = bands.length - 1; i >= 0; i--) {
        final band = bands[i];
        final distance = (band.y - token.y).abs();
        if (token.y - band.y > glyphHeight * 2) break;
        final tolerance = .55 *
            math.min(glyphHeight * 1.30, math.max(band.height, token.height));
        if (distance <= tolerance && !band.overlaps(token))
          nearby.add((band, distance));
      }
      nearby.sort((a, b) => a.$2.compareTo(b.$2));
      if (nearby.isEmpty) {
        bands.add(_BandBuilder(token));
      } else {
        final selected = nearby.first.$1;
        if (nearby.length > 1 &&
            nearby[1].$2 - nearby.first.$2 < glyphHeight * .22) {
          selected.ambiguous = true;
          nearby[1].$1.ambiguous = true;
        }
        selected.add(token);
      }
    }
    // A middle fragment may have been placed between two plausible rows before
    // the second row existed. Retain that uncertainty as evidence.
    for (var i = 0; i < bands.length - 1; i++) {
      final first = bands[i], second = bands[i + 1];
      for (final (a, b) in [(first, second), (second, first)]) {
        if (a.tokens.length > 1 &&
            a.tokens.any((t) {
              final otherGap = (t.y - b.y).abs();
              if (otherGap >= glyphHeight * .66 || b.overlaps(t)) return false;
              final ownBaseline = medianLayoutValue(
                a.tokens
                    .where((token) => token != t)
                    .map((token) => token.y)
                    .toList(),
              );
              return (otherGap - (t.y - ownBaseline).abs()).abs() <
                  glyphHeight * .24;
            })) {
          a.ambiguous = b.ambiguous = true;
        }
      }
    }
    return ReceiptLayout(List.unmodifiable(bands.map((band) => band.finish())),
        glyphHeight, page.width.toDouble());
  }
}

class _BandBuilder {
  _BandBuilder(ReceiptToken first)
      : tokens = [first],
        y = first.y,
        height = first.height;

  final List<ReceiptToken> tokens;
  double y;
  double height;
  bool ambiguous = false;

  bool overlaps(ReceiptToken token) => tokens.any((other) {
        final overlap = math.min(other.box.right, token.box.right) -
            math.max(other.box.left, token.box.left);
        final smaller = math.min(
            other.box.right - other.box.left, token.box.right - token.box.left);
        return overlap > .38 * smaller;
      });

  void add(ReceiptToken token) {
    tokens.add(token);
    y = medianLayoutValue(tokens.map((t) => t.y).toList());
    height = medianLayoutValue(tokens.map((t) => t.height).toList());
  }

  ReceiptBand finish() {
    tokens.sort((a, b) => a.box.left.compareTo(b.box.left));
    return ReceiptBand(List.unmodifiable(tokens), y, height, ambiguous);
  }
}

double medianLayoutValue(List<double> values) {
  values.sort();
  final middle = values.length ~/ 2;
  return values.length.isOdd
      ? values[middle]
      : (values[middle - 1] + values[middle]) / 2;
}

OcrBox? _bounds(OcrTextRegion node) {
  if (node.box != null) return node.box;
  if (node.corners.length != 4) return null;
  final xs = node.corners.map((p) => p.x), ys = node.corners.map((p) => p.y);
  final result = (
    left: xs.reduce(math.min),
    right: xs.reduce(math.max),
    top: ys.reduce(math.min),
    bottom: ys.reduce(math.max)
  );
  return result.left < result.right && result.top < result.bottom
      ? result
      : null;
}
