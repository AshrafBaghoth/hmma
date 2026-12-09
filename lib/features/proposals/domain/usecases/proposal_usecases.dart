import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/proposal.dart';
import '../repositories/proposal_repository.dart';

class TaskIdParams {
  const TaskIdParams(this.taskId);
  final String taskId;
}

class FindProposalParams {
  const FindProposalParams({required this.taskId, required this.talentUserId});
  final String taskId;
  final String talentUserId;
}

class SubmitProposalParams {
  const SubmitProposalParams({
    required this.taskId,
    required this.talentUserId,
    required this.businessUserId,
    required this.proposedPrice,
    required this.estimatedDuration,
    required this.message,
    required this.currentProposalsCount,
  });
  final String taskId;
  final String talentUserId;
  final String businessUserId;
  final double proposedPrice;
  final String estimatedDuration;
  final String message;
  final int currentProposalsCount;
}

class GetTaskProposalsUseCase
    implements UseCase<List<Proposal>, TaskIdParams> {
  GetTaskProposalsUseCase(this._repository);
  final ProposalRepository _repository;

  @override
  Future<Either<Failure, List<Proposal>>> call(TaskIdParams params) =>
      _repository.forTask(params.taskId);
}

class GetMyProposalsUseCase
    implements UseCase<List<Proposal>, TaskIdParams> {
  GetMyProposalsUseCase(this._repository);
  final ProposalRepository _repository;

  @override
  Future<Either<Failure, List<Proposal>>> call(TaskIdParams params) =>
      _repository.forTalent(params.taskId);
}

class FindProposalUseCase
    implements UseCase<Proposal?, FindProposalParams> {
  FindProposalUseCase(this._repository);
  final ProposalRepository _repository;

  @override
  Future<Either<Failure, Proposal?>> call(FindProposalParams params) =>
      _repository.findForTaskAndTalent(
        taskId: params.taskId,
        talentUserId: params.talentUserId,
      );
}

class SubmitProposalUseCase
    implements UseCase<Proposal, SubmitProposalParams> {
  SubmitProposalUseCase(this._repository);
  final ProposalRepository _repository;

  @override
  Future<Either<Failure, Proposal>> call(SubmitProposalParams params) =>
      _repository.submit(
        taskId: params.taskId,
        talentUserId: params.talentUserId,
        businessUserId: params.businessUserId,
        proposedPrice: params.proposedPrice,
        estimatedDuration: params.estimatedDuration,
        message: params.message,
        currentProposalsCount: params.currentProposalsCount,
      );
}

class WithdrawProposalUseCase implements UseCase<Proposal, String> {
  WithdrawProposalUseCase(this._repository);
  final ProposalRepository _repository;

  @override
  Future<Either<Failure, Proposal>> call(String params) =>
      _repository.withdraw(params);
}

class AcceptProposalUseCase implements UseCase<Unit, Proposal> {
  AcceptProposalUseCase(this._repository);
  final ProposalRepository _repository;

  @override
  Future<Either<Failure, Unit>> call(Proposal params) =>
      _repository.accept(params);
}

class RejectProposalUseCase implements UseCase<Unit, Proposal> {
  RejectProposalUseCase(this._repository);
  final ProposalRepository _repository;

  @override
  Future<Either<Failure, Unit>> call(Proposal params) =>
      _repository.reject(params);
}
