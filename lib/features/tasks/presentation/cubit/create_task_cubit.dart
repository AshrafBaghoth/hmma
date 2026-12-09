import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/task_item.dart';
import '../../domain/usecases/task_usecases.dart';

class CreateTaskState extends Equatable {
  const CreateTaskState({
    this.submitting = false,
    this.created,
    this.error,
  });

  final bool submitting;
  final TaskItem? created;
  final String? error;

  CreateTaskState copyWith({
    bool? submitting,
    TaskItem? created,
    String? error,
    bool clearError = false,
  }) {
    return CreateTaskState(
      submitting: submitting ?? this.submitting,
      created: created ?? this.created,
      error: clearError ? null : (error ?? this.error),
    );
  }

  @override
  List<Object?> get props => [submitting, created, error];
}

class CreateTaskCubit extends Cubit<CreateTaskState> {
  CreateTaskCubit({required CreateTaskUseCase createTask})
      : _createTask = createTask,
        super(const CreateTaskState());

  final CreateTaskUseCase _createTask;

  Future<void> submit(CreateTaskParams params) async {
    if (state.submitting) return;
    emit(state.copyWith(submitting: true, clearError: true));
    final result = await _createTask(params);
    result.fold(
      (failure) => emit(state.copyWith(submitting: false, error: failure.message)),
      (task) => emit(state.copyWith(submitting: false, created: task)),
    );
  }

  void reset() => emit(const CreateTaskState());
}
