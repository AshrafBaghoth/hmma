import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/task_item.dart';
import '../../domain/usecases/task_usecases.dart';

class TaskDetailsState extends Equatable {
  const TaskDetailsState({
    this.loading = false,
    this.task,
    this.error,
    this.completing = false,
  });

  final bool loading;
  final TaskItem? task;
  final String? error;
  final bool completing;

  TaskDetailsState copyWith({
    bool? loading,
    TaskItem? task,
    String? error,
    bool clearError = false,
    bool? completing,
  }) {
    return TaskDetailsState(
      loading: loading ?? this.loading,
      task: task ?? this.task,
      error: clearError ? null : (error ?? this.error),
      completing: completing ?? this.completing,
    );
  }

  @override
  List<Object?> get props => [loading, task, error, completing];
}

class TaskDetailsCubit extends Cubit<TaskDetailsState> {
  TaskDetailsCubit({
    required GetTaskUseCase getTask,
    required CompleteTaskUseCase completeTask,
  })  : _getTask = getTask,
        _completeTask = completeTask,
        super(const TaskDetailsState());

  final GetTaskUseCase _getTask;
  final CompleteTaskUseCase _completeTask;

  Future<void> load(String taskId) async {
    emit(state.copyWith(loading: true, clearError: true));
    final result = await _getTask(taskId);
    result.fold(
      (failure) => emit(state.copyWith(loading: false, error: failure.message)),
      (task) => emit(state.copyWith(loading: false, task: task)),
    );
  }

  Future<void> markCompleted() async {
    final task = state.task;
    if (task == null) return;
    emit(state.copyWith(completing: true, clearError: true));
    final result = await _completeTask(task.id);
    result.fold(
      (failure) => emit(state.copyWith(completing: false, error: failure.message)),
      (updated) => emit(state.copyWith(completing: false, task: updated)),
    );
  }
}
