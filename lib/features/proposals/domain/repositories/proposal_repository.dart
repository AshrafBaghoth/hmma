import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../entities/proposal.dart';

abstract class ProposalRepository {
  Future<Either<Failure, List<Proposal>>> forTask(String taskId);

  Future<Either<Failure, List<Proposal>>> forTalent(String talentUserId);

  Future<Either<Failure, Proposal?>> findForTaskAndTalent({
    required String taskId,
    required String talentUserId,
  });

  Future<Either<Failure, Proposal>> submit({
    required String taskId,
    required String talentUserId,
    required String businessUserId,
    required double proposedPrice,
    required String estimatedDuration,
    required String message,
    required int currentProposalsCount,
  });

  Future<Either<Failure, Proposal>> withdraw(String proposalId);

  Future<Either<Failure, Unit>> accept(Proposal proposal);

  Future<Either<Failure, Unit>> reject(Proposal proposal);
}
