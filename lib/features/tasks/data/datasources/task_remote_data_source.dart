import 'package:appwrite/appwrite.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/services/appwrite/app_permissions.dart';
import '../../../../core/services/appwrite/appwrite_service.dart';
import '../../../../core/utils/app_utils.dart';
import '../models/task_mapper.dart';
import '../../domain/entities/task_item.dart';

class TaskRemoteDataSource {
  TaskRemoteDataSource(this._appwrite);

  final AppwriteService _appwrite;

  Future<List<TaskItem>> listTasks({
    TaskStatus? status,
    String? businessUserId,
    String? city,
    String? category,
    String? search,
    int limit = AppConfig.pageSize,
    int offset = 0,
  }) async {
    final queries = <String>[
      Query.orderDesc('\$createdAt'),
      Query.limit(limit),
      if (offset > 0) Query.offset(offset),
    ];
    if (status != null) queries.add(Query.equal('status', status.value));
    if (businessUserId != null) {
      queries.add(Query.equal('business_user_id', businessUserId));
    }
    if (city != null && city.isNotEmpty) queries.add(Query.equal('city', city));
    if (category != null && category.isNotEmpty) {
      queries.add(Query.equal('category', category));
    }
    if (search != null && search.trim().isNotEmpty) {
      queries.add(Query.search('title', search.trim()));
    }
    final list = await _appwrite.tables.listRows(
      databaseId: AppConfig.databaseId,
      tableId: 'tasks',
      queries: queries,
    );
    return list.rows.map(TaskMapper.fromRow).toList();
  }

  Future<TaskItem> getTask(String taskId) async {
    final row = await _appwrite.tables.getRow(
      databaseId: AppConfig.databaseId,
      tableId: 'tasks',
      rowId: taskId,
    );
    return TaskMapper.fromRow(row);
  }

  Future<TaskItem> createTask({
    required String businessUserId,
    required String title,
    required String description,
    required String category,
    required BudgetType budgetType,
    required String estimatedDuration,
    double? budgetMin,
    double? budgetMax,
    String currency = 'YER',
    String city = AppConfig.defaultCity,
    String? district,
    DateTime? deadline,
  }) async {
    final now = DateTime.now().toUtc().toIso8601String();
    final row = await _appwrite.tables.createRow(
      databaseId: AppConfig.databaseId,
      tableId: 'tasks',
      rowId: ID.unique(),
      data: {
        'business_user_id': businessUserId,
        'title': title.trim(),
        'description': description.trim(),
        'category': category,
        'budget_type': budgetType.value,
        'budget_min': budgetMin,
        'budget_max': budgetMax,
        'currency': currency,
        'estimated_duration': estimatedDuration,
        'city': city,
        'district': AppUtils.trimmedOrNull(district),
        'status': TaskStatus.open.value,
        'proposals_count': 0,
        'deadline': deadline?.toUtc().toIso8601String(),
        'published_at': now,
        'created_at': now,
        'updated_at': now,
      },
      permissions: [
        AppPermissions.readAny(),
        AppPermissions.updateUser(businessUserId),
        AppPermissions.deleteUser(businessUserId),
      ],
    );
    return TaskMapper.fromRow(row);
  }

  Future<TaskItem> updateTask(
    String taskId, {
    required Map<String, dynamic> changes,
  }) async {
    final row = await _appwrite.tables.updateRow(
      databaseId: AppConfig.databaseId,
      tableId: 'tasks',
      rowId: taskId,
      data: {
        ...changes,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
    );
    return TaskMapper.fromRow(row);
  }

  Future<void> incrementProposalsCount(String taskId, int current) async {
    await _appwrite.tables.updateRow(
      databaseId: AppConfig.databaseId,
      tableId: 'tasks',
      rowId: taskId,
      data: {
        'proposals_count': current + 1,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
    );
  }
}
