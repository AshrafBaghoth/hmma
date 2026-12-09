import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';

class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.label, required this.color});

  final String label;
  final Color color;

  factory StatusChip.forStatus(String status, String label) {
    final color = switch (status) {
      'open' || 'approved' || 'accepted' || 'completed' => AppColors.success,
      'in_progress' || 'pending' || 'pending_review' || 'submitted' =>
        AppColors.warning,
      'rejected' || 'cancelled' || 'revision_requested' => AppColors.error,
      'withdrawn' || 'draft' => AppColors.textSecondary,
      _ => AppColors.primary,
    };
    return StatusChip(label: label, color: color);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: AppRadius.pill,
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
