import 'package:flutter/material.dart';
import 'package:pg_manager/core/theme/app_colors.dart';
import 'package:pg_manager/core/theme/app_spacing.dart';

class PgBrandLogoMark extends StatelessWidget {
  const PgBrandLogoMark({
    super.key,
    this.size = 64,
    this.iconSize = 34,
  });

  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: colors.primary,
        borderRadius: BorderRadius.circular(size * 0.26),
        boxShadow: [
          BoxShadow(
            color: colors.primary.withValues(alpha: 0.24),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Icon(
        Icons.home_work_rounded,
        color: Colors.white,
        size: iconSize,
      ),
    );
  }
}

class PgBuildingIllustration extends StatelessWidget {
  const PgBuildingIllustration({
    super.key,
    this.variant = 0,
    this.height = 210,
  });

  final int variant;
  final double height;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      width: double.infinity,
      height: height,
      decoration: BoxDecoration(
        color: colors.softPurple.withValues(alpha: 0.65),
        borderRadius: AppRadius.xlAll,
        border: Border.all(color: colors.border),
      ),
      child: CustomPaint(
        painter: _PgBuildingPainter(
          primary: colors.primary,
          secondary: colors.secondary,
          softPurple: colors.softPurple,
          surface: colors.surface,
          border: colors.border,
          success: colors.success,
          variant: variant,
        ),
      ),
    );
  }
}

class _PgBuildingPainter extends CustomPainter {
  const _PgBuildingPainter({
    required this.primary,
    required this.secondary,
    required this.softPurple,
    required this.surface,
    required this.border,
    required this.success,
    required this.variant,
  });

  final Color primary;
  final Color secondary;
  final Color softPurple;
  final Color surface;
  final Color border;
  final Color success;
  final int variant;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final groundY = size.height - (size.height * 0.13);
    final scale = (size.height / 210.0).clamp(0.45, 1.2);

    canvas.save();
    canvas.translate(cx, groundY);
    canvas.scale(scale);

    // Ground line
    final groundPaint = Paint()
      ..color = primary.withValues(alpha: 0.2)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      const Offset(-115, 0),
      const Offset(115, 0),
      groundPaint,
    );

    // Side wing
    final sideRect = RRect.fromRectAndCorners(
      const Rect.fromLTWH(28, -96, 62, 96),
      topLeft: const Radius.circular(10),
      topRight: const Radius.circular(10),
    );
    canvas.drawRRect(
      sideRect,
      Paint()..color = secondary.withValues(alpha: 0.25),
    );

    // Main PG tower
    final mainRect = RRect.fromRectAndCorners(
      const Rect.fromLTWH(-72, -138, 106, 138),
      topLeft: const Radius.circular(14),
      topRight: const Radius.circular(14),
    );
    canvas.drawRRect(mainRect, Paint()..color = surface);
    canvas.drawRRect(
      mainRect,
      Paint()
        ..color = primary.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    // Roof accent bar
    final roofRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-78, -144, 118, 10),
      const Radius.circular(6),
    );
    canvas.drawRRect(roofRect, Paint()..color = primary);

    // Windows grid (3 floors x 3 rooms)
    final windowActivePaint = Paint()..color = primary.withValues(alpha: 0.85);
    final windowSoftPaint = Paint()..color = softPurple;

    for (var row = 0; row < 3; row++) {
      for (var col = 0; col < 3; col++) {
        final wx = -56.0 + (col * 28);
        final wy = -122.0 + (row * 28);
        final isOccupied = (row + col + variant) % 2 == 0;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(wx, wy, 18, 18),
            const Radius.circular(4),
          ),
          isOccupied ? windowActivePaint : windowSoftPaint,
        );
      }
    }

    // Entrance door
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        const Rect.fromLTWH(-31, -30, 24, 30),
        topLeft: const Radius.circular(6),
        topRight: const Radius.circular(6),
      ),
      Paint()..color = primary,
    );

    // Side wing windows
    for (var row = 0; row < 2; row++) {
      final wy = -80.0 + (row * 28);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(42, wy, 16, 16),
          const Radius.circular(4),
        ),
        Paint()..color = surface,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(64, wy, 16, 16),
          const Radius.circular(4),
        ),
        Paint()..color = primary.withValues(alpha: 0.55),
      );
    }

    // Floating status badge pill
    final badgeRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(42, -134, 52, 24),
      const Radius.circular(12),
    );
    canvas.drawRRect(badgeRect, Paint()..color = success);
    final checkPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 2.2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final path = Path()
      ..moveTo(61, -122)
      ..lineTo(66, -117)
      ..lineTo(76, -127);
    canvas.drawPath(path, checkPaint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _PgBuildingPainter oldDelegate) {
    return oldDelegate.variant != variant || oldDelegate.primary != primary;
  }
}
