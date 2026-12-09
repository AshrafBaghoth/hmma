import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../../profiles/data/datasources/profile_remote_data_source.dart';
import '../../../tasks/data/datasources/task_remote_data_source.dart';
import '../../domain/entities/proposal.dart';
import '../../domain/repositories/proposal_repository.dart';
import '../datasources/proposal_remote_data_source.dart';

class ProposalRepositoryImpl implements ProposalRepository {
  ProposalRepositoryImpl({
    required ProposalRemoteDataSource dataSource,
    required ProfileRemoteDataSource profiles,
    required TaskRemoteDataSource tasks,
  })  : _dataSource = dataSource,
        _profiles = profiles,
        _tasks = tasks;

  final ProposalRemoteDataSource _dataSource;
  final ProfileRemoteDataSource _profiles;
  final TaskRemoteDataSource _tasks;

  Future<List<Proposal>> _enrich(List<Proposal> proposals) async {
    if (proposals.isEmpty) return proposals;
    final talentIds = proposals.map((p) => p.talentUserId).toSet().toList();
    final taskIds = proposals.map((p) => p.taskId).toSet().toList();
    final talents = await _profiles.listProfilesByIds(talentIds);
    final names = {for (final t in talents) t.userId: t.fullName};
    final titles = <String, String>{};
    for (final id in taskIds) {
      try {
        titles[id] = (await _tasks.getTask(id)).title;
      } catch (_) {}
    }
    return proposals
        .map((p) => p.copyWith(
              talentName: names[p.talentUserId],
              taskTitle: titles[p.taskId],
            ))
        .toList();
  }

  @override
  Future<Either<Failure, List<Proposal>>> forTask(String taskId) async {
    try {
      final proposals = await _dataSource.listForTask(taskId);
      return Right(await _enrich(proposals));
    } catch (e) {
      return Left(mapAppwriteException(e));
    }
  }

  @override
  Future<Either<Failure, List<Proposal>>> forTalent(String talentUserId) async {
    try {
      final proposals = await _dataSource.listForTalent(talentUserId);
      return Right(await _enrich(proposals));
    } catch (e) {
      return Left(mapAppwriteException(e));
    }
  }

  @override
  Future<Either<Failure, Proposal?>> findForTaskAndTalent({
    required String taskId,
    required String talentUserId,
  }) async {
    try {
      return Right(await _dataSource.findForTaskAndTalent(
        taskId: taskId,
        talentUserId: talentUserId,
      ));
    } catch (e) {
      return Left(mapAppwriteException(e));
    }
  }

  @override
  Future<Either<Failure, Proposal>> submit({
    required String taskId,
    required String talentUserId,
    required String businessUserId,
    required double proposedPrice,
    required String estimatedDuration,
    required String message,
    required int currentProposalsCount,
  }) async {
    try {
      final existing = await _dataSource.findForTaskAndTalent(
        taskId: taskId,
        talentUserId: talentUserId,
      );
      if (existing != null && existing.status == ProposalStatus.pending) {
        return const Left(
          ValidationFailure('You already have a pending proposal.'),
        );
      }
      final proposal = await _dataSource.createProposal(
        taskId: taskId,
        talentUserId: talentUserId,
        businessUserId: businessUserId,
        proposedPrice: proposedPrice,
        estimatedDuration: estimatedDuration,
        message: message,
      );
      return Right(proposal);
    } catch (e) {
      return Left(mapAppwriteException(e));
    }
  }

  @override
  Future<Either<Failure, Proposal>> withdraw(String proposalId) async {
    try {
      final proposal = await _dataSource.withdrawProposal(proposalId);
      return Right(proposal);
    } catch (e) {
      return Left(mapAppwriteException(e));
    }
  }

  @override
  Future<Either<Failure, Unit>> accept(Proposal proposal) async {
    try {
      await _dataSource.acceptProposal(proposal.id);
      return const Right(unit);
    } catch (e) {
      return Left(mapAppwriteException(e));
    }
  }

  @override
  Future<Either<Failure, Unit>> reject(Proposal proposal) async {
    try {
      await _dataSource.rejectProposal(proposal.id);
      return const Right(unit);
    } catch (e) {
      return Left(mapAppwriteException(e));
    }
  }
}
