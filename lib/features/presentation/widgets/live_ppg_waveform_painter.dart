import 'package:flutter/material.dart';
import '../../domain/entities/iot_telemetry_entity.dart';

class LivePpgWaveformWidget extends StatelessWidget {
  final int bpm;
  final bool isFingerDetected;
  final bool isMeasuring;
  final List<IotTelemetryEntity> telemetryHistory;
  final Color primaryColor;
  final bool isDarkMode;

  const LivePpgWaveformWidget({
    super.key,
    required this.bpm,
    required this.isFingerDetected,
    this.isMeasuring = true,
    this.telemetryHistory = const [],
    this.primaryColor = const Color(0xFF00E5FF),
    this.isDarkMode = false,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(double.infinity, 140),
      painter: _PpgWaveformPainter(
        bpm: bpm,
        hasFinger: isFingerDetected,
        isMeasuring: isMeasuring,
        telemetryHistory: telemetryHistory,
        waveColor: primaryColor,
        isDarkMode: isDarkMode,
      ),
    );
  }
}

class _PpgWaveformPainter extends CustomPainter {
  final int bpm;
  final bool hasFinger;
  final bool isMeasuring;
  final List<IotTelemetryEntity> telemetryHistory;
  final Color waveColor;
  final bool isDarkMode;

  _PpgWaveformPainter({
    required this.bpm,
    required this.hasFinger,
    required this.isMeasuring,
    required this.telemetryHistory,
    required this.waveColor,
    this.isDarkMode = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(16));

    // Clip to rounded border
    canvas.clipRRect(rrect);

    // High-contrast clinical background (dark or crisp white)
    final bgPaint = Paint()..color = isDarkMode ? const Color(0xFF0A1917) : Colors.white;
    canvas.drawRect(rect, bgPaint);

    // Draw ECG/PPG Medical Grid
    _drawMedicalGrid(canvas, size);

    final midY = size.height * 0.62;
    final effectiveBpm = hasFinger ? bpm.clamp(40, 220) : 0;

    final path = Path();
    final width = size.width;

    final strokeColor = hasFinger
        ? (isDarkMode ? waveColor : const Color(0xFF00796B))
        : (isDarkMode ? Colors.amber.shade400 : const Color(0xFFE65100));

    final wavePaint = Paint()
      ..color = strokeColor
      ..strokeWidth = 2.4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final glowPaint = Paint()
      ..color = strokeColor.withValues(alpha: isDarkMode ? 0.35 : 0.15)
      ..strokeWidth = 6.0
      ..style = PaintingStyle.stroke
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.0);

    double? leadingHeadX;
    double? leadingHeadY;

    if (!hasFinger || effectiveBpm == 0 || telemetryHistory.isEmpty) {
      // Deterministic Flatline: Absolutely zero synthetic noise when finger is lifted
      path.moveTo(0, midY);
      path.lineTo(width, midY);
      leadingHeadX = width;
      leadingHeadY = midY;
    } else {
      // Strictly Data-Driven: Plot authentic historical telemetry readings from physical MCU packets
      final validPoints = telemetryHistory.where((t) => t.finger && t.bpm > 0).toList();
      if (validPoints.length < 2) {
        path.moveTo(0, midY);
        path.lineTo(width, midY);
        leadingHeadX = width;
        leadingHeadY = midY;
      } else {
        final stepX = width / (validPoints.length - 1);
        const minBpm = 45.0;
        const maxBpm = 180.0;
        final usableHeight = size.height * 0.65;
        final topPadding = size.height * 0.22;

        for (int i = 0; i < validPoints.length; i++) {
          final x = i * stepX;
          final normalized = ((validPoints[i].bpm - minBpm) / (maxBpm - minBpm)).clamp(0.0, 1.0);
          final y = topPadding + (usableHeight * (1.0 - normalized));

          if (i == 0) {
            path.moveTo(x, y);
          } else {
            path.lineTo(x, y);
          }
          leadingHeadX = x;
          leadingHeadY = y;
        }
      }
    }

    // Render path glow & crisp stroke
    canvas.drawPath(path, glowPaint);
    canvas.drawPath(path, wavePaint);

    // Glowing scan head dot at the leading edge
    if (leadingHeadX != null && leadingHeadY != null) {
      final dotGlow = Paint()
        ..color = (hasFinger ? (isDarkMode ? Colors.white : const Color(0xFF004D40)) : Colors.amber.shade400).withValues(alpha: 0.6)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
      final dotSolid = Paint()..color = hasFinger ? (isDarkMode ? Colors.white : const Color(0xFF004D40)) : Colors.amber.shade600;

      canvas.drawCircle(Offset(leadingHeadX, leadingHeadY), 5.0, dotGlow);
      canvas.drawCircle(Offset(leadingHeadX, leadingHeadY), 2.5, dotSolid);
    }

    // Outer border
    final borderPaint = Paint()
      ..color = isDarkMode ? const Color(0xFF00382E) : Colors.grey.shade300
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas.drawRRect(rrect, borderPaint);

    // Overlay Header & Real-time Metadata
    _drawOverlayHUD(canvas, size, effectiveBpm);
  }

  void _drawMedicalGrid(Canvas canvas, Size size) {
    // Subtle, low-noise clinical grid preventing visual clutter
    final minorPaint = Paint()
      ..color = isDarkMode
          ? const Color(0xFF004D40).withValues(alpha: 0.18)
          : const Color(0xFF004D40).withValues(alpha: 0.06)
      ..strokeWidth = 0.5;
    final majorPaint = Paint()
      ..color = isDarkMode
          ? const Color(0xFF00796B).withValues(alpha: 0.32)
          : const Color(0xFF004D40).withValues(alpha: 0.14)
      ..strokeWidth = 0.8;

    const double step = 26.0;

    for (double x = 0; x <= size.width; x += step) {
      final isMajor = (x / step).round() % 4 == 0;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), isMajor ? majorPaint : minorPaint);
    }

    for (double y = 0; y <= size.height; y += step) {
      final isMajor = (y / step).round() % 4 == 0;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), isMajor ? majorPaint : minorPaint);
    }
  }

  void _drawOverlayHUD(Canvas canvas, Size size, int effectiveBpm) {
    // 1. Live Status / Contact Indicator Badge (Right-aligned)
    final statusText = hasFinger && effectiveBpm > 0
        ? '$effectiveBpm BPM'
        : (hasFinger ? 'ACQUIRING' : 'NO SENSOR CONTACT');
    final statusColor = (hasFinger && effectiveBpm > 0)
        ? (isDarkMode ? const Color(0xFF69F0AE) : const Color(0xFF1B5E20))
        : (isDarkMode ? const Color(0xFFFFB74D) : const Color(0xFFE65100));
    final statusBgColor = (hasFinger && effectiveBpm > 0)
        ? (isDarkMode ? const Color(0xFF004D40).withValues(alpha: 0.85) : const Color(0xFFE8F5E9))
        : (isDarkMode ? const Color(0xFF3E2723).withValues(alpha: 0.7) : const Color(0xFFFFF3E0));

    final statusPainter = TextPainter(
      text: TextSpan(
        children: [
          TextSpan(
            text: hasFinger && effectiveBpm > 0 ? '● ' : '○ ',
            style: TextStyle(
              color: statusColor,
              fontSize: 8.5,
              fontWeight: FontWeight.bold,
            ),
          ),
          TextSpan(
            text: statusText,
            style: TextStyle(
              color: statusColor,
              fontSize: 9.5,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.4,
            ),
          ),
        ],
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final badgePaddingH = 7.0;
    final badgePaddingV = 3.0;
    final badgeWidth = statusPainter.width + (badgePaddingH * 2);
    final badgeHeight = statusPainter.height + (badgePaddingV * 2);
    final badgeOffset = Offset(size.width - badgeWidth - 10, 8);

    final badgeRRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(badgeOffset.dx, badgeOffset.dy, badgeWidth, badgeHeight),
      const Radius.circular(6),
    );

    final badgeBgPaint = Paint()..color = statusBgColor;
    final badgeBorderPaint = Paint()
      ..color = statusColor.withValues(alpha: 0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;

    canvas.drawRRect(badgeRRect, badgeBgPaint);
    canvas.drawRRect(badgeRRect, badgeBorderPaint);

    statusPainter.paint(
      canvas,
      Offset(badgeOffset.dx + badgePaddingH, badgeOffset.dy + badgePaddingV),
    );

    // 2. Lead / Channel Label (Left-aligned, constrained to prevent collision)
    final maxTitleWidth = (size.width - badgeWidth - 28).clamp(80.0, size.width);
    final titlePainter = TextPainter(
      text: TextSpan(
        text: 'PPG WAVEFORM • 25 mm/s',
        style: TextStyle(
          color: isDarkMode ? const Color(0xFF80CBC4) : const Color(0xFF004D40),
          fontSize: 9.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '...',
    )..layout(maxWidth: maxTitleWidth);

    titlePainter.paint(canvas, const Offset(12, 10));
  }

  @override
  bool shouldRepaint(covariant _PpgWaveformPainter oldDelegate) {
    return oldDelegate.bpm != bpm ||
        oldDelegate.hasFinger != hasFinger ||
        oldDelegate.isMeasuring != isMeasuring ||
        oldDelegate.telemetryHistory != telemetryHistory ||
        oldDelegate.isDarkMode != isDarkMode;
  }
}

