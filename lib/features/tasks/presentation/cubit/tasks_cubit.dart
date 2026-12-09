import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/task_item.dart';
import '../../domain/usecases/task_usecases.dart';

enum TasksScope { open, business }

class TasksState extends Equatable {
  const TasksState({
    this.loading = false,
    this.tasks = const [],
    this.error,
    this.scope = TasksScope.open,
    this.search = '',
    this.category,
    this.businessUserId,
  });

  final bool loading;
  final List<TaskItem> tasks;
  final String? error;
  final TasksScope scope;
  final String search;
  final String? category;
  final String? businessUserId;

  TasksState copyWith({
    bool? loading,
    List<TaskItem>? tasks,
    String? error,
    bool clearError = false,
    TasksScope? scope,
    String? search,
    String? category,
    bool clearCategory = false,
    String? businessUserId,
  }) {
    return TasksState(
      loading: loading ?? this.loading,
      tasks: tasks ?? this.tasks,
      error: clearError ? null : (error ?? this.error),
      scope: scope ?? this.scope,
      search: search ?? this.search,
      category: clearCategory ? null : (category ?? this.category),
      businessUserId: businessUserId ?? this.businessUserId,
    );
  }

  @override
  List<Object?> get props =>
      [loading, tasks, error, scope, search, category, businessUserId];
}

class TasksCubit extends Cubit<TasksState> {
  TasksCubit({required GetTasksUseCase getTasks})
      : _getTasks = getTasks,
        super(const TasksState());

  final GetTasksUseCase _getTasks;

  Future<void> loadOpen({String? category, String search = ''}) async {
    emit(state.copyWith(
      loading: true,
      scope: TasksScope.open,
      category: category,
      clearCategory: category == null,
      search: search,
      clearError: true,
    ));
    final result = await _getTasks(
      ListTasksParams(
        status: TaskStatus.open,
        category: category,
        search: search,
      ),
    );
    result.fold(
      (failure) => emit(state.copyWith(loading: false, error: failure.message)),
      (tasks) => emit(state.copyWith(loading: false, tasks: tasks)),
    );
  }

  Future<void> loadBusiness(String businessUserId, {String? category}) async {
    emit(state.copyWith(
      loading: true,
      scope: TasksScope.business,
      businessUserId: businessUserId,
      category: category,
      clearCategory: category == null,
      clearError: true,
    ));
    final result = await _getTasks(
      ListTasksParams(businessUserId: businessUserId, category: category),
    );
    result.fold(
      (failure) => emit(state.copyWith(loading: false, error: failure.message)),
      (tasks) => emit(state.copyWith(loading: false, tasks: tasks)),
    );
  }

  Future<void> refresh() async {
    if (state.scope == TasksScope.business) {
      final id = state.businessUserId;
      if (id == null) return;
      await loadBusiness(id, category: state.category);
    } else {
      await loadOpen(category: state.category, search: state.search);
    }
  }

  Future<void> search(String value) async {
    if (state.scope == TasksScope.open) {
      await loadOpen(category: state.category, search: value);
    }
  }

  Future<void> filterCategory(String? category) async {
    if (state.scope == TasksScope.business) {
      final id = state.businessUserId;
      if (id == null) return;
      await loadBusiness(id, category: category);
    } else {
      await loadOpen(category: category, search: state.search);
    }
  }
}
