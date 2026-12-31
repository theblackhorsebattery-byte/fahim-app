import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class CategoryBreakdownBar extends StatelessWidget {
  final int mastered;
  final int partial;
  final int urgent;
  final int unseen;
  final bool showLegend;

  const CategoryBreakdownBar({
    super.key,
    required this.mastered,
    required this.partial,
    required this.urgent,
    this.unseen = 0,
    this.showLegend = true,
  });

  @override
  Widget build(BuildContext context) {
    final total = mastered + partial + urgent + unseen;
    if (total == 0) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: SizedBox(
            height: 14,
            child: Row(
              children: [
                if (mastered > 0)
                  Expanded(
                    flex: mastered,
                    child: Container(color: AppColors.mastered),
                  ),
                if (partial > 0)
                  Expanded(
                    flex: partial,
                    child: Container(color: AppColors.partial),
                  ),
                if (urgent > 0)
                  Expanded(
                    flex: urgent,
                    child: Container(color: AppColors.urgent),
                  ),
                if (unseen > 0)
                  Expanded(
                    flex: unseen,
                    child: Container(color: const Color(0xFFCBD5E1)),
                  ),
              ],
            ),
          ),
        ),
        if (showLegend) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 14,
            runSpacing: 6,
            children: [
              _LegendDot(
                color: AppColors.mastered,
                label: 'متقن ($mastered)',
              ),
              _LegendDot(
                color: AppColors.partial,
                label: 'فهم جزئي ($partial)',
              ),
              _LegendDot(
                color: AppColors.urgent,
                label: 'مراجعة عاجلة ($urgent)',
              ),
              if (unseen > 0)
                _LegendDot(
                  color: const Color(0xFF94A3B8),
                  label: 'جديد ($unseen)',
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
        ),
      ],
    );
  }
}
