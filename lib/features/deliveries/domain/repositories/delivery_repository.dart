import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../entities/delivery.dart';

abstract class DeliveryRepository {
  Future<Either<Failure, List<Delivery>>> forTask(String taskId);

  Future<Either<Failure, Delivery>> submit({
    required String taskId,
    required String proposalId,
    required String talentUserId,
    required String businessUserId,
    required String description,
    String? externalUrl,
  });

  Future<Either<Failure, Unit>> approve(Delivery delivery);

  Future<Either<Failure, Delivery>> requestRevision({
    required String deliveryId,
    required String note,
  });
}
