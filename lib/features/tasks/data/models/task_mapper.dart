import 'package:appwrite/models.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/utils/app_utils.dart';
import '../../domain/entities/task_item.dart';

class TaskMapper {
  TaskMapper._();

  static TaskItem fromRow(Row row) {
    final d = row.data;
    return TaskItem(
      id: row.$id,
      businessUserId: (d['business_user_id'] ?? '').toString(),
      title: (d['title'] ?? '').toString(),
      description: (d['description'] ?? '').toString(),
      category: (d['category'] ?? '').toString(),
      budgetType: BudgetType.fromValue(d['budget_type']?.toString()),
      budgetMin: (d['budget_min'] as num?)?.toDouble(),
      budgetMax: (d['budget_max'] as num?)?.toDouble(),
      currency: (d['currency'] ?? AppConfig.defaultCurrency).toString(),
      estimatedDuration: (d['estimated_duration'] ?? '').toString(),
      city: (d['city'] ?? AppConfig.defaultCity).toString(),
      district: d['district']?.toString(),
      status: TaskStatus.fromValue(d['status']?.toString()),
      assignedTalentId: d['assigned_talent_id']?.toString(),
      proposalsCount: (d['proposals_count'] as num?)?.toInt() ?? 0,
      deadline: AppUtils.parseDate(d['deadline']),
      publishedAt: AppUtils.parseDate(d['published_at']),
      createdAt: AppUtils.parseDate(d['created_at']),
      updatedAt: AppUtils.parseDate(d['updated_at']),
    );
  }
}
