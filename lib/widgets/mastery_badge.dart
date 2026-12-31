import 'package:flutter/material.dart';
import '../models/question.dart';
import '../theme/app_theme.dart';

class MasteryBadge extends StatelessWidget {
  final MasteryLevel level;
  final bool compact;

  const MasteryBadge({
    super.key,
    required this.level,
    this.compact = false,
  });

  IconData get _icon {
    switch (level) {
      case MasteryLevel.mastered:
        return Icons.verified_rounded;
      case MasteryLevel.partial:
        return Icons.timelapse_rounded;
      case MasteryLevel.urgent:
        return Icons.priority_high_rounded;
      case MasteryLevel.unseen:
        return Icons.fiber_new_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fg = AppColors.forMastery(level);
    final bg = AppColors.bgForMastery(level, dark: isDark);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: fg.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_icon, size: compact ? 13 : 15, color: fg),
          const SizedBox(width: 4),
          Text(
            compact ? level.shortLabel : level.arabicLabel,
            style: TextStyle(
              fontSize: compact ? 11 : 12,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

class DifficultyBadge extends StatelessWidget {
  final Difficulty difficulty;

  const DifficultyBadge({super.key, required this.difficulty});

  @override
  Widget build(BuildContext context) {
    final color = AppColors.forDifficulty(difficulty);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        difficulty.arabicLabel,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}
