import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/delivery.dart';
import '../../domain/repositories/delivery_repository.dart';
import '../datasources/delivery_remote_data_source.dart';

class DeliveryRepositoryImpl implements DeliveryRepository {
  DeliveryRepositoryImpl({required DeliveryRemoteDataSource dataSource})
      : _dataSource = dataSource;

  final DeliveryRemoteDataSource _dataSource;

  @override
  Future<Either<Failure, List<Delivery>>> forTask(String taskId) async {
    try {
      return Right(await _dataSource.listForTask(taskId));
    } catch (e) {
      return Left(mapAppwriteException(e));
    }
  }

  @override
  Future<Either<Failure, Delivery>> submit({
    required String taskId,
    required String proposalId,
    required String talentUserId,
    required String businessUserId,
    required String description,
    String? externalUrl,
  }) async {
    try {
      final delivery = await _dataSource.createDelivery(
        taskId: taskId,
        proposalId: proposalId,
        talentUserId: talentUserId,
        businessUserId: businessUserId,
        description: description,
        externalUrl: externalUrl,
      );
      return Right(delivery);
    } catch (e) {
      return Left(mapAppwriteException(e));
    }
  }

  @override
  Future<Either<Failure, Unit>> approve(Delivery delivery) async {
    try {
      await _dataSource.review(
        deliveryId: delivery.id,
        status: DeliveryStatus.approved,
      );
      return const Right(unit);
    } catch (e) {
      return Left(mapAppwriteException(e));
    }
  }

  @override
  Future<Either<Failure, Delivery>> requestRevision({
    required String deliveryId,
    required String note,
  }) async {
    try {
      final updated = await _dataSource.review(
        deliveryId: deliveryId,
        status: DeliveryStatus.revisionRequested,
        revisionNote: note,
      );
      return Right(updated);
    } catch (e) {
      return Left(mapAppwriteException(e));
    }
  }
}
