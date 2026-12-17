import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../utils/ribbon_utils.dart';

class RibbonBadge extends StatelessWidget {
  const RibbonBadge({
    super.key,
    required this.classification,
    this.compact = false,
  });

  final String? classification;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final visual = RibbonUtils.resolve(classification);
    final labelColor =
        p.isDark ? visual.secondaryColor : p.readableAccent(visual.color);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 12,
        vertical: compact ? 5 : 6,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: visual.color.withValues(alpha: p.isDark ? 0.16 : 0.14),
        border: Border.all(
          color: visual.color.withValues(alpha: p.isDark ? 0.55 : 0.48),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: compact ? 8 : 9,
            height: compact ? 8 : 9,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: visual.color,
              boxShadow: [
                BoxShadow(
                  color: visual.color.withValues(alpha: 0.65),
                  blurRadius: 7,
                ),
              ],
            ),
          ),
          const SizedBox(width: 7),
          Flexible(
            child: Text(
              visual.label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: labelColor,
                fontSize: compact ? 11.5 : 12.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
