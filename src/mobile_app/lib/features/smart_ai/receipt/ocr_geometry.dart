import '../domain/ocr.dart';

typedef OcrPoint = ({double x, double y});
typedef OcrBox = ({double left, double top, double right, double bottom});

/// Node in ML Kit's ordered block -> line -> element tree.
class OcrTextRegion {
  const OcrTextRegion({
    required this.text,
    this.box,
    this.corners = const [],
    this.confidence,
    this.children = const [],
  });

  final String text;
  final OcrBox? box;
  final List<OcrPoint> corners;
  final double? confidence;
  final List<OcrTextRegion> children;

  static OcrTextRegion? _read(Object? value, int level) {
    if (value is! Map || value['text'] is! String) return null;
    final bounds = value['box'];
    OcrBox? box;
    if (bounds is List && bounds.length == 4 && bounds.every(_finiteNumber)) {
      final [left, top, right, bottom] = bounds.cast<num>();
      if (right > left && bottom > top) {
        box = (
          left: left.toDouble(),
          top: top.toDouble(),
          right: right.toDouble(),
          bottom: bottom.toDouble()
        );
      }
    }
    final corners = <OcrPoint>[];
    final points = value['corners'];
    if (points is List &&
        points.length == 4 &&
        points.every(
            (p) => p is List && p.length == 2 && p.every(_finiteNumber))) {
      for (final p in points.cast<List>()) {
        corners.add((x: (p[0] as num).toDouble(), y: (p[1] as num).toDouble()));
      }
    }
    final confidence = value['confidence'];
    return OcrTextRegion(
      text: value['text'] as String,
      box: box,
      corners: List.unmodifiable(corners),
      confidence: confidence is num && confidence >= 0 && confidence <= 1
          ? confidence.toDouble()
          : null,
      children: level == 2
          ? const []
          : _children(value[level == 0 ? 'lines' : 'elements'], level + 1),
    );
  }

  Map<String, Object?> _toWire(int level) => {
        'text': text,
        if (box case final b?) 'box': [b.left, b.top, b.right, b.bottom],
        if (corners.isNotEmpty)
          'corners': corners.map((p) => [p.x, p.y]).toList(),
        if (confidence != null) 'confidence': confidence,
        if (level < 2)
          (level == 0 ? 'lines' : 'elements'):
              children.map((node) => node._toWire(level + 1)).toList(),
      };
}

bool _finiteNumber(Object? value) => value is num && value.isFinite;

List<OcrTextRegion> _children(Object? values, int level) => values is List
    ? List.unmodifiable(values
        .map((value) => OcrTextRegion._read(value, level))
        .whereType<OcrTextRegion>())
    : const [];

/// Pixel coordinates are relative to the actual bitmap passed to ML Kit, top-left origin.
class OcrPageGeometry {
  const OcrPageGeometry(
      {required this.width, required this.height, required this.blocks});

  final int width;
  final int height;
  final List<OcrTextRegion> blocks;

  static OcrPageGeometry? fromWire(Object? value) {
    if (value is! Map) return null;
    final width = value['width'], height = value['height'];
    if (width is! int || height is! int || width <= 0 || height <= 0)
      return null;
    final blocks = _children(value['blocks'], 0);
    return blocks.isEmpty
        ? null
        : OcrPageGeometry(width: width, height: height, blocks: blocks);
  }

  Map<String, Object?> toWire() => {
        'width': width,
        'height': height,
        'blocks': blocks.map((node) => node._toWire(0)).toList(),
      };
}

/// Extends the shared contract without changing FE callers, mocks or fixtures.
class PositionedOcrResult extends OcrRawResult {
  const PositionedOcrResult({
    required super.fullText,
    required super.lines,
    required super.elapsedMs,
    required this.geometry,
  }) : super(success: true);

  final OcrPageGeometry geometry;
}
