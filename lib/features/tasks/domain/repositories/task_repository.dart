import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../entities/task_item.dart';

abstract class TaskRepository {
  Future<Either<Failure, List<TaskItem>>> list({
    TaskStatus? status,
    String? businessUserId,
    String? city,
    String? category,
    String? search,
    int offset = 0,
  });

  Future<Either<Failure, TaskItem>> getById(String taskId);

  Future<Either<Failure, TaskItem>> create({
    required String businessUserId,
    required String title,
    required String description,
    required String category,
    required BudgetType budgetType,
    required String estimatedDuration,
    double? budgetMin,
    double? budgetMax,
    String city,
    String? district,
    DateTime? deadline,
  });

  Future<Either<Failure, TaskItem>> markCompleted(String taskId);
}
