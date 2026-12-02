import 'package:flutter/material.dart';
import 'package:pg_manager/core/theme/app_colors.dart';
import 'package:pg_manager/core/utils/formatters.dart';

class OccupancyRingBadge extends StatelessWidget {
  const OccupancyRingBadge({
    required this.ratio,
    super.key,
    this.size = 46,
    this.strokeWidth = 4.2,
  });

  final double ratio;
  final double size;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final clamped = ratio.clamp(0.0, 1.0);

    final ringColor = clamped >= 0.70
        ? colors.success
        : (clamped >= 0.35 ? colors.warning : colors.primary);

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: size,
            height: size,
            child: CircularProgressIndicator(
              value: clamped,
              strokeWidth: strokeWidth,
              strokeCap: StrokeCap.round,
              backgroundColor: ringColor.withValues(alpha: 0.16),
              valueColor: AlwaysStoppedAnimation<Color>(ringColor),
            ),
          ),
          Text(
            AppFormatters.percentage(clamped),
            style: textTheme.labelSmall?.copyWith(
              color: ringColor,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
