import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/proposal.dart';
import '../../domain/usecases/proposal_usecases.dart';

class TaskProposalsState extends Equatable {
  const TaskProposalsState({
    this.loading = false,
    this.submitting = false,
    this.proposals = const [],
    this.myProposal,
    this.error,
    this.success,
  });

  final bool loading;
  final bool submitting;
  final List<Proposal> proposals;
  final Proposal? myProposal;
  final String? error;
  final String? success;

  TaskProposalsState copyWith({
    bool? loading,
    bool? submitting,
    List<Proposal>? proposals,
    Proposal? myProposal,
    bool clearMyProposal = false,
    String? error,
    String? success,
    bool clearMessages = false,
  }) {
    return TaskProposalsState(
      loading: loading ?? this.loading,
      submitting: submitting ?? this.submitting,
      proposals: proposals ?? this.proposals,
      myProposal: clearMyProposal ? null : (myProposal ?? this.myProposal),
      error: clearMessages ? null : (error ?? this.error),
      success: clearMessages ? null : (success ?? this.success),
    );
  }

  @override
  List<Object?> get props =>
      [loading, submitting, proposals, myProposal, error, success];
}

class TaskProposalsCubit extends Cubit<TaskProposalsState> {
  TaskProposalsCubit({
    required GetTaskProposalsUseCase getTaskProposals,
    required FindProposalUseCase findProposal,
    required SubmitProposalUseCase submitProposal,
    required AcceptProposalUseCase acceptProposal,
    required RejectProposalUseCase rejectProposal,
    required WithdrawProposalUseCase withdrawProposal,
  })  : _getTaskProposals = getTaskProposals,
        _findProposal = findProposal,
        _submitProposal = submitProposal,
        _acceptProposal = acceptProposal,
        _rejectProposal = rejectProposal,
        _withdrawProposal = withdrawProposal,
        super(const TaskProposalsState());

  final GetTaskProposalsUseCase _getTaskProposals;
  final FindProposalUseCase _findProposal;
  final SubmitProposalUseCase _submitProposal;
  final AcceptProposalUseCase _acceptProposal;
  final RejectProposalUseCase _rejectProposal;
  final WithdrawProposalUseCase _withdrawProposal;

  String? _taskId;
  String? _userId;
  bool _isBusiness = false;

  Future<void> load({
    required String taskId,
    required String userId,
    required bool isBusiness,
  }) async {
    _taskId = taskId;
    _userId = userId;
    _isBusiness = isBusiness;
    emit(state.copyWith(loading: true, clearMessages: true));
    if (isBusiness) {
      final result = await _getTaskProposals(TaskIdParams(taskId));
      result.fold(
        (failure) => emit(state.copyWith(loading: false, error: failure.message)),
        (proposals) =>
            emit(state.copyWith(loading: false, proposals: proposals)),
      );
    } else {
      final result = await _findProposal(
        FindProposalParams(taskId: taskId, talentUserId: userId),
      );
      result.fold(
        (failure) => emit(state.copyWith(loading: false, error: failure.message)),
        (proposal) => emit(
          state.copyWith(
            loading: false,
            myProposal: proposal,
            clearMyProposal: proposal == null,
          ),
        ),
      );
    }
  }

  Future<void> submit({
    required String businessUserId,
    required double proposedPrice,
    required String estimatedDuration,
    required String message,
    required int currentProposalsCount,
  }) async {
    final taskId = _taskId;
    final userId = _userId;
    if (taskId == null || userId == null) return;
    emit(state.copyWith(submitting: true, clearMessages: true));
    final result = await _submitProposal(
      SubmitProposalParams(
        taskId: taskId,
        talentUserId: userId,
        businessUserId: businessUserId,
        proposedPrice: proposedPrice,
        estimatedDuration: estimatedDuration,
        message: message,
        currentProposalsCount: currentProposalsCount,
      ),
    );
    result.fold(
      (failure) =>
          emit(state.copyWith(submitting: false, error: failure.message)),
      (proposal) => emit(
        state.copyWith(
          submitting: false,
          myProposal: proposal,
          success: 'proposalSent',
        ),
      ),
    );
  }

  Future<void> refresh() async {
    final taskId = _taskId;
    final userId = _userId;
    if (taskId == null || userId == null) return;
    await load(taskId: taskId, userId: userId, isBusiness: _isBusiness);
  }

  Future<void> accept(Proposal proposal) async {
    emit(state.copyWith(submitting: true, clearMessages: true));
    final result = await _acceptProposal(proposal);
    result.fold(
      (failure) =>
          emit(state.copyWith(submitting: false, error: failure.message)),
      (_) async {
        emit(state.copyWith(
          submitting: false,
          success: 'proposalAccepted',
        ));
        await refresh();
      },
    );
  }

  Future<void> reject(Proposal proposal) async {
    emit(state.copyWith(submitting: true, clearMessages: true));
    final result = await _rejectProposal(proposal);
    result.fold(
      (failure) =>
          emit(state.copyWith(submitting: false, error: failure.message)),
      (_) async {
        emit(state.copyWith(submitting: false));
        await refresh();
      },
    );
  }

  Future<void> withdraw() async {
    final proposal = state.myProposal;
    if (proposal == null) return;
    emit(state.copyWith(submitting: true, clearMessages: true));
    final result = await _withdrawProposal(proposal.id);
    result.fold(
      (failure) =>
          emit(state.copyWith(submitting: false, error: failure.message)),
      (updated) => emit(state.copyWith(submitting: false, myProposal: updated)),
    );
  }

  void clearMessages() => emit(state.copyWith(clearMessages: true));
}
