import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/config/app_categories.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/utils/app_utils.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../domain/entities/task_item.dart';

class TaskCard extends StatelessWidget {
  const TaskCard({
    super.key,
    required this.task,
    this.onTap,
    this.showStatus = false,
  });

  final TaskItem task;
  final VoidCallback? onTap;
  final bool showStatus;

  @override
  Widget build(BuildContext context) {
    final isArabic = context.isRtl;
    return Material(
      color: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: AppRadius.card,
        side: BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.card,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      task.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  if (showStatus)
                    StatusChip.forStatus(
                      task.status.value,
                      context.tr(
                        switch (task.status) {
                          TaskStatus.draft => 'draft',
                          TaskStatus.open => 'open',
                          TaskStatus.inProgress => 'inProgress',
                          TaskStatus.submitted => 'submitted',
                          TaskStatus.completed => 'completed',
                          TaskStatus.cancelled => 'cancelled',
                        },
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                task.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: AppColors.textSecondary, height: 1.4),
              ),
              const SizedBox(height: AppSpacing.ms),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                children: [
                  _Meta(
                    icon: Icons.category_outlined,
                    label: AppCategories.labelFor(task.category, isArabic),
                  ),
                  _Meta(
                    icon: Icons.payments_outlined,
                    label: task.budgetLabel,
                  ),
                  _Meta(
                    icon: Icons.place_outlined,
                    label: task.city,
                  ),
                  _Meta(
                    icon: Icons.schedule_outlined,
                    label: AppUtils.relativeTime(task.publishedAt ?? task.createdAt),
                  ),
                  if (task.proposalsCount > 0)
                    _Meta(
                      icon: Icons.description_outlined,
                      label: '${task.proposalsCount}',
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: AppColors.textSecondary),
        const SizedBox(width: 4),
        Text(
          label,
          style: Theme.of(context)
              .textTheme
              .labelSmall
              ?.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }
}
