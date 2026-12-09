import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../../profiles/data/datasources/profile_remote_data_source.dart';
import '../../domain/entities/task_item.dart';
import '../../domain/repositories/task_repository.dart';
import '../datasources/task_remote_data_source.dart';

class TaskRepositoryImpl implements TaskRepository {
  TaskRepositoryImpl({
    required TaskRemoteDataSource dataSource,
    required ProfileRemoteDataSource profiles,
  })  : _dataSource = dataSource,
        _profiles = profiles;

  final TaskRemoteDataSource _dataSource;
  final ProfileRemoteDataSource _profiles;

  Future<List<TaskItem>> _enrich(List<TaskItem> tasks) async {
    if (tasks.isEmpty) return tasks;
    final ids = tasks.map((t) => t.businessUserId).toSet().toList();
    final profiles = await _profiles.listProfilesByIds(ids);
    final names = {for (final p in profiles) p.userId: p.fullName};
    return tasks
        .map((t) => t.copyWith(businessName: names[t.businessUserId]))
        .toList();
  }

  @override
  Future<Either<Failure, List<TaskItem>>> list({
    TaskStatus? status,
    String? businessUserId,
    String? city,
    String? category,
    String? search,
    int offset = 0,
  }) async {
    try {
      final tasks = await _dataSource.listTasks(
        status: status,
        businessUserId: businessUserId,
        city: city,
        category: category,
        search: search,
        offset: offset,
      );
      return Right(await _enrich(tasks));
    } catch (e) {
      return Left(mapAppwriteException(e));
    }
  }

  @override
  Future<Either<Failure, TaskItem>> getById(String taskId) async {
    try {
      final task = await _dataSource.getTask(taskId);
      final profiles = await _profiles.listProfilesByIds([task.businessUserId]);
      return Right(
        task.copyWith(
          businessName: profiles.isEmpty ? null : profiles.first.fullName,
        ),
      );
    } catch (e) {
      return Left(mapAppwriteException(e));
    }
  }

  @override
  Future<Either<Failure, TaskItem>> create({
    required String businessUserId,
    required String title,
    required String description,
    required String category,
    required BudgetType budgetType,
    required String estimatedDuration,
    double? budgetMin,
    double? budgetMax,
    String city = 'Aden',
    String? district,
    DateTime? deadline,
  }) async {
    try {
      final task = await _dataSource.createTask(
        businessUserId: businessUserId,
        title: title,
        description: description,
        category: category,
        budgetType: budgetType,
        estimatedDuration: estimatedDuration,
        budgetMin: budgetMin,
        budgetMax: budgetMax,
        city: city,
        district: district,
        deadline: deadline,
      );
      return Right(task);
    } catch (e) {
      return Left(mapAppwriteException(e));
    }
  }

  @override
  Future<Either<Failure, TaskItem>> markCompleted(String taskId) async {
    try {
      final task = await _dataSource.updateTask(
        taskId,
        changes: {'status': TaskStatus.completed.value},
      );
      return Right(task);
    } catch (e) {
      return Left(mapAppwriteException(e));
    }
  }
}
