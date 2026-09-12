import 'package:flutter/material.dart';

import '../constants/app_colors.dart';

class MetricCard extends StatelessWidget {
  const MetricCard({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.unit,
    this.highlight = false,
    this.compact = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final String? unit;
  final bool highlight;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final foreground = highlight ? AppColors.white : AppColors.darkText;
    final muted = highlight
        ? AppColors.white.withValues(alpha: .72)
        : AppColors.greyText;
    return Container(
      padding: EdgeInsets.all(compact ? 12 : 16),
      decoration: BoxDecoration(
        color: highlight ? AppColors.primaryGreen : AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: highlight ? AppColors.primaryGreen : AppColors.lightBorder,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A101828),
            blurRadius: 12,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: compact ? 36 : 42,
            height: compact ? 36 : 42,
            decoration: BoxDecoration(
              color: highlight ? const Color(0xFF005724) : AppColors.lightGreen,
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: highlight ? AppColors.white : AppColors.primaryGreen,
              size: compact ? 20 : 23,
            ),
          ),
          SizedBox(height: compact ? 8 : 12),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: muted,
              fontSize: compact ? 11 : 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: value,
                    style: TextStyle(
                      color: foreground,
                      fontSize: compact ? 20 : 27,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (unit != null)
                    TextSpan(
                      text: ' $unit',
                      style: TextStyle(
                        color: muted,
                        fontSize: compact ? 11 : 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
