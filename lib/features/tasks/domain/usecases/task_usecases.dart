import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/task_item.dart';
import '../repositories/task_repository.dart';

class ListTasksParams {
  const ListTasksParams({
    this.status,
    this.businessUserId,
    this.city,
    this.category,
    this.search,
    this.offset = 0,
  });
  final TaskStatus? status;
  final String? businessUserId;
  final String? city;
  final String? category;
  final String? search;
  final int offset;
}

class CreateTaskParams {
  const CreateTaskParams({
    required this.businessUserId,
    required this.title,
    required this.description,
    required this.category,
    required this.budgetType,
    required this.estimatedDuration,
    this.budgetMin,
    this.budgetMax,
    this.city = 'Aden',
    this.district,
    this.deadline,
  });
  final String businessUserId;
  final String title;
  final String description;
  final String category;
  final BudgetType budgetType;
  final String estimatedDuration;
  final double? budgetMin;
  final double? budgetMax;
  final String city;
  final String? district;
  final DateTime? deadline;
}

class GetTasksUseCase implements UseCase<List<TaskItem>, ListTasksParams> {
  GetTasksUseCase(this._repository);
  final TaskRepository _repository;

  @override
  Future<Either<Failure, List<TaskItem>>> call(ListTasksParams params) =>
      _repository.list(
        status: params.status,
        businessUserId: params.businessUserId,
        city: params.city,
        category: params.category,
        search: params.search,
        offset: params.offset,
      );
}

class GetTaskUseCase implements UseCase<TaskItem, String> {
  GetTaskUseCase(this._repository);
  final TaskRepository _repository;

  @override
  Future<Either<Failure, TaskItem>> call(String params) =>
      _repository.getById(params);
}

class CreateTaskUseCase implements UseCase<TaskItem, CreateTaskParams> {
  CreateTaskUseCase(this._repository);
  final TaskRepository _repository;

  @override
  Future<Either<Failure, TaskItem>> call(CreateTaskParams params) =>
      _repository.create(
        businessUserId: params.businessUserId,
        title: params.title,
        description: params.description,
        category: params.category,
        budgetType: params.budgetType,
        estimatedDuration: params.estimatedDuration,
        budgetMin: params.budgetMin,
        budgetMax: params.budgetMax,
        city: params.city,
        district: params.district,
        deadline: params.deadline,
      );
}

class CompleteTaskUseCase implements UseCase<TaskItem, String> {
  CompleteTaskUseCase(this._repository);
  final TaskRepository _repository;

  @override
  Future<Either<Failure, TaskItem>> call(String params) =>
      _repository.markCompleted(params);
}
