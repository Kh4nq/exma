import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../app/theme.dart';

/// Friendly waving ExMa ghost mascot matching Figma `UI-04` (`Chia cùng nhau`).
/// Renders purely via [CustomPainter] without continuous tickers so widget
/// tests using `pumpAndSettle()` complete deterministically.
class ExmaGhostMascot extends StatelessWidget {
  final double size;
  final bool showSparkle;

  const ExmaGhostMascot({
    super.key,
    this.size = 84,
    this.showSparkle = true,
  });

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _ExmaGhostMascotPainter(showSparkle: showSparkle),
        ),
      ),
    );
  }
}

class _ExmaGhostMascotPainter extends CustomPainter {
  final bool showSparkle;

  const _ExmaGhostMascotPainter({required this.showSparkle});

  static const _outlineColor = Color(0xFF2B2422);
  static const _cheekColor = Color(0xFFF5A8A4);
  static const _mouthBg = Color(0xFF3B2322);
  static const _tongueColor = Color(0xFFEE8582);
  static const _sparkleColor = Color(0xFFE5BE42);

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width, size.height);
    final strokeWidth = (s * 0.032).clamp(1.6, 3.2);

    final outlinePaint = Paint()
      ..color = _outlineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final bodyFill = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    // Soft cream shadow behind mascot
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(s * 0.48, s * 0.90),
        width: s * 0.56,
        height: s * 0.11,
      ),
      Paint()..color = ExmaColors.waveSage.withValues(alpha: 0.48),
    );

    // Left waving arm
    final leftArm = Path()
      ..moveTo(s * 0.25, s * 0.52)
      ..cubicTo(s * 0.13, s * 0.49, s * 0.10, s * 0.37, s * 0.17, s * 0.33)
      ..cubicTo(s * 0.22, s * 0.31, s * 0.26, s * 0.38, s * 0.27, s * 0.45);
    canvas.drawPath(leftArm, bodyFill);
    canvas.drawPath(leftArm, outlinePaint);

    // Right waving arm
    final rightArm = Path()
      ..moveTo(s * 0.69, s * 0.52)
      ..cubicTo(s * 0.81, s * 0.48, s * 0.85, s * 0.35, s * 0.77, s * 0.31)
      ..cubicTo(s * 0.72, s * 0.29, s * 0.68, s * 0.37, s * 0.67, s * 0.45);
    canvas.drawPath(rightArm, bodyFill);
    canvas.drawPath(rightArm, outlinePaint);

    // Main ghost silhouette with curved wispy tail toward the right
    final bodyPath = Path()
      ..moveTo(s * 0.24, s * 0.46)
      ..cubicTo(s * 0.24, s * 0.16, s * 0.70, s * 0.16, s * 0.70, s * 0.46)
      ..cubicTo(s * 0.71, s * 0.66, s * 0.74, s * 0.77, s * 0.84, s * 0.82)
      ..cubicTo(s * 0.75, s * 0.90, s * 0.58, s * 0.91, s * 0.44, s * 0.89)
      ..cubicTo(s * 0.28, s * 0.87, s * 0.21, s * 0.74, s * 0.24, s * 0.46)
      ..close();

    canvas.drawPath(bodyPath, bodyFill);

    // Subtle inner sage tint along bottom belly
    canvas.save();
    canvas.clipPath(bodyPath);
    canvas.drawOval(
      Rect.fromLTWH(s * 0.20, s * 0.75, s * 0.68, s * 0.22),
      Paint()..color = const Color(0xFFEEF2DC).withValues(alpha: 0.72),
    );
    canvas.restore();

    canvas.drawPath(bodyPath, outlinePaint);

    // Cheerful curved "^ ^" eyes
    final eyePaint = Paint()
      ..color = _outlineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = (s * 0.032).clamp(1.6, 3.0)
      ..strokeCap = StrokeCap.round;

    final leftEye = Path()
      ..moveTo(s * 0.34, s * 0.43)
      ..quadraticBezierTo(s * 0.385, s * 0.365, s * 0.43, s * 0.43);
    canvas.drawPath(leftEye, eyePaint);

    final rightEye = Path()
      ..moveTo(s * 0.51, s * 0.43)
      ..quadraticBezierTo(s * 0.555, s * 0.365, s * 0.60, s * 0.43);
    canvas.drawPath(rightEye, eyePaint);

    // Rosy cheeks
    final cheekPaint = Paint()..color = _cheekColor;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(s * 0.345, s * 0.495),
        width: s * 0.095,
        height: s * 0.055,
      ),
      cheekPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(s * 0.595, s * 0.495),
        width: s * 0.095,
        height: s * 0.055,
      ),
      cheekPaint,
    );

    // Open D-shaped happy smile + tongue
    final mouthPath = Path()
      ..moveTo(s * 0.415, s * 0.49)
      ..lineTo(s * 0.525, s * 0.49)
      ..cubicTo(s * 0.525, s * 0.59, s * 0.415, s * 0.59, s * 0.415, s * 0.49)
      ..close();
    canvas.drawPath(mouthPath, Paint()..color = _mouthBg);

    canvas.save();
    canvas.clipPath(mouthPath);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(s * 0.47, s * 0.555),
        width: s * 0.09,
        height: s * 0.06,
      ),
      Paint()..color = _tongueColor,
    );
    canvas.restore();

    canvas.drawPath(
      mouthPath,
      Paint()
        ..color = _outlineColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = (s * 0.022).clamp(1.2, 2.2)
        ..strokeJoin = StrokeJoin.round,
    );

    // Four-point golden sparkle star at top right
    if (showSparkle) {
      final cx = s * 0.84;
      final cy = s * 0.21;
      final rOuter = s * 0.085;
      final rInner = s * 0.024;
      final star = Path()
        ..moveTo(cx, cy - rOuter)
        ..quadraticBezierTo(cx + rInner, cy - rInner, cx + rOuter, cy)
        ..quadraticBezierTo(cx + rInner, cy + rInner, cx, cy + rOuter)
        ..quadraticBezierTo(cx - rInner, cy + rInner, cx - rOuter, cy)
        ..quadraticBezierTo(cx - rInner, cy - rInner, cx, cy - rOuter)
        ..close();
      canvas.drawPath(star, Paint()..color = _sparkleColor);
    }
  }

  @override
  bool shouldRepaint(covariant _ExmaGhostMascotPainter oldDelegate) =>
      oldDelegate.showSparkle != showSparkle;
}

/// Tilted receipt + checkmark illustration matching Figma `UI-01` login hero banner.
class ExmaReceiptHeroIllustration extends StatelessWidget {
  final double size;

  const ExmaReceiptHeroIllustration({super.key, this.size = 78});

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: const _ExmaReceiptHeroPainter(),
        ),
      ),
    );
  }
}

class _ExmaReceiptHeroPainter extends CustomPainter {
  const _ExmaReceiptHeroPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width, size.height);
    final center = Offset(s * 0.52, s * 0.50);

    // Concentric translucent sage circles
    canvas.drawCircle(
      center,
      s * 0.46,
      Paint()..color = Colors.white.withValues(alpha: 0.09),
    );
    canvas.drawCircle(
      center,
      s * 0.34,
      Paint()..color = Colors.white.withValues(alpha: 0.12),
    );

    // Small '+' sparkle on top left
    final plusPaint = Paint()
      ..color = ExmaColors.pastel
      ..strokeWidth = (s * 0.032).clamp(1.6, 2.8)
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(s * 0.15, s * 0.24),
      Offset(s * 0.15, s * 0.35),
      plusPaint,
    );
    canvas.drawLine(
      Offset(s * 0.095, s * 0.295),
      Offset(s * 0.205, s * 0.295),
      plusPaint,
    );

    // Tilted receipt card
    canvas.save();
    canvas.translate(s * 0.50, s * 0.50);
    canvas.rotate(0.20);
    final cardRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset.zero,
        width: s * 0.45,
        height: s * 0.54,
      ),
      Radius.circular(s * 0.11),
    );
    canvas.drawRRect(cardRect, Paint()..color = const Color(0xFFF3F6DF));

    final linePaint = Paint()
      ..color = ExmaColors.olive
      ..strokeWidth = (s * 0.036).clamp(1.8, 3.2)
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(-s * 0.12, -s * 0.11),
      Offset(s * 0.12, -s * 0.11),
      linePaint,
    );
    canvas.drawLine(
      Offset(-s * 0.12, -s * 0.01),
      Offset(s * 0.12, -s * 0.01),
      linePaint,
    );
    canvas.drawLine(
      Offset(-s * 0.12, s * 0.09),
      Offset(s * 0.05, s * 0.09),
      linePaint,
    );
    canvas.restore();

    // Pastel lime checkmark badge at bottom right
    final badgeCenter = Offset(s * 0.72, s * 0.73);
    canvas.drawCircle(
      badgeCenter,
      s * 0.155,
      Paint()..color = ExmaColors.pastel,
    );
    final checkPath = Path()
      ..moveTo(badgeCenter.dx - s * 0.068, badgeCenter.dy + s * 0.004)
      ..lineTo(badgeCenter.dx - s * 0.016, badgeCenter.dy + s * 0.058)
      ..lineTo(badgeCenter.dx + s * 0.075, badgeCenter.dy - s * 0.048);
    canvas.drawPath(
      checkPath,
      Paint()
        ..color = ExmaColors.olive
        ..style = PaintingStyle.stroke
        ..strokeWidth = (s * 0.036).clamp(1.8, 3.2)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _ExmaReceiptHeroPainter oldDelegate) => false;
}

/// Warm flat-vector illustrated character portrait matching Figma `UI-48` & `UI-64`.
class ExmaCharacterAvatarPainter extends CustomPainter {
  final String seedText;

  const ExmaCharacterAvatarPainter({required this.seedText});

  static const _bgColors = [
    Color(0xFFECF2BC), // Pastel lime (An / default)
    Color(0xFFDCEEEB), // Soft teal-mint (Bình)
    Color(0xFFF5E9D4), // Warm sand (Chi)
    Color(0xFFE5EFE0), // Fresh sage (Mai)
    Color(0xFFF8E5DD), // Soft apricot
  ];

  static const _shirtColors = [
    Color(0xFF6B8042),
    Color(0xFF426A6C),
    Color(0xFF8C6239),
    Color(0xFF4E6F4E),
    Color(0xFF9E5245),
  ];

  static const _hairColors = [
    Color(0xFF3A271E),
    Color(0xFF28201D),
    Color(0xFF523526),
    Color(0xFF322520),
    Color(0xFF452D22),
  ];

  static const _skinColors = [
    Color(0xFFE6B28B),
    Color(0xFFDDA278),
    Color(0xFFEBBE9B),
    Color(0xFFE2AB84),
    Color(0xFFD99E76),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width, size.height);
    final trimmed = seedText.trim();
    final hash = trimmed.isEmpty
        ? 0
        : trimmed.codeUnits.fold<int>(0, (acc, code) => acc * 31 + code).abs();

    final bg = _bgColors[hash % _bgColors.length];
    final shirt = _shirtColors[hash % _shirtColors.length];
    final hair = _hairColors[(hash ~/ 3) % _hairColors.length];
    final skin = _skinColors[(hash ~/ 5) % _skinColors.length];
    final hairStyle = (hash ~/ 7) % 3;

    final clipRect = Rect.fromLTWH(0, 0, s, s);
    canvas.save();
    canvas.clipPath(Path()..addOval(clipRect));

    // Pastel circle backdrop
    canvas.drawRect(clipRect, Paint()..color = bg);

    // Rounded shirt shoulders
    final shoulders = Path()
      ..moveTo(s * 0.16, s * 1.04)
      ..cubicTo(s * 0.16, s * 0.72, s * 0.84, s * 0.72, s * 0.84, s * 1.04)
      ..close();
    canvas.drawPath(shoulders, Paint()..color = shirt);

    // Subtle neckline collar
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(s * 0.50, s * 0.76),
        width: s * 0.22,
        height: s * 0.14,
      ),
      Paint()..color = skin,
    );

    // Side hair volume behind ears for feminine/wavy variant
    if (hairStyle == 2) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(s * 0.50, s * 0.50),
            width: s * 0.44,
            height: s * 0.46,
          ),
          Radius.circular(s * 0.18),
        ),
        Paint()..color = hair,
      );
    }

    // Ears
    final earPaint = Paint()..color = skin;
    canvas.drawCircle(Offset(s * 0.315, s * 0.49), s * 0.055, earPaint);
    canvas.drawCircle(Offset(s * 0.685, s * 0.49), s * 0.055, earPaint);

    // Head
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(s * 0.50, s * 0.48),
        width: s * 0.37,
        height: s * 0.41,
      ),
      Paint()..color = skin,
    );

    // Hair crown & bangs
    final hairCrown = Path()
      ..moveTo(s * 0.31, s * 0.46)
      ..cubicTo(s * 0.30, s * 0.22, s * 0.70, s * 0.22, s * 0.69, s * 0.46);
    if (hairStyle == 0) {
      hairCrown
        ..cubicTo(s * 0.65, s * 0.37, s * 0.55, s * 0.35, s * 0.47, s * 0.39)
        ..cubicTo(s * 0.40, s * 0.36, s * 0.34, s * 0.39, s * 0.31, s * 0.46);
    } else if (hairStyle == 1) {
      hairCrown.cubicTo(
        s * 0.62,
        s * 0.34,
        s * 0.38,
        s * 0.34,
        s * 0.31,
        s * 0.46,
      );
    } else {
      hairCrown
        ..cubicTo(s * 0.63, s * 0.35, s * 0.52, s * 0.34, s * 0.49, s * 0.39)
        ..cubicTo(s * 0.42, s * 0.35, s * 0.35, s * 0.38, s * 0.31, s * 0.46);
    }
    hairCrown.close();
    canvas.drawPath(hairCrown, Paint()..color = hair);

    // Warm dot eyes
    final eyePaint = Paint()..color = const Color(0xFF281F1C);
    canvas.drawCircle(Offset(s * 0.43, s * 0.49), s * 0.025, eyePaint);
    canvas.drawCircle(Offset(s * 0.57, s * 0.49), s * 0.025, eyePaint);

    // Subtle warm blush
    final cheekPaint = Paint()
      ..color = const Color(0xFFF19B95).withValues(alpha: 0.45);
    canvas.drawCircle(Offset(s * 0.39, s * 0.545), s * 0.032, cheekPaint);
    canvas.drawCircle(Offset(s * 0.61, s * 0.545), s * 0.032, cheekPaint);

    // Gentle smile
    final smile = Path()
      ..moveTo(s * 0.445, s * 0.575)
      ..quadraticBezierTo(s * 0.50, s * 0.62, s * 0.555, s * 0.575);
    canvas.drawPath(
      smile,
      Paint()
        ..color = const Color(0xFF5D3326)
        ..style = PaintingStyle.stroke
        ..strokeWidth = (s * 0.034).clamp(1.2, 2.2)
        ..strokeCap = StrokeCap.round,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant ExmaCharacterAvatarPainter oldDelegate) =>
      oldDelegate.seedText != seedText;
}

/// Friendly empty-state card featuring [ExmaGhostMascot].
class ExmaEmptyState extends StatelessWidget {
  final Key? cardKey;
  final String title;
  final String? message;
  final Widget? action;
  final double mascotSize;

  const ExmaEmptyState({
    super.key,
    this.cardKey,
    required this.title,
    this.message,
    this.action,
    this.mascotSize = 72,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      key: cardKey,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            ExmaGhostMascot(size: mascotSize),
            const SizedBox(height: 10),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
                color: ExmaColors.pastelInk,
              ),
            ),
            if (message != null && message!.trim().isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                message!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: ExmaColors.mutedInk,
                ),
              ),
            ],
            if (action != null) ...[
              const SizedBox(height: 14),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}
