import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/delivery.dart';
import '../repositories/delivery_repository.dart';

class SubmitDeliveryParams {
  const SubmitDeliveryParams({
    required this.taskId,
    required this.proposalId,
    required this.talentUserId,
    required this.businessUserId,
    required this.description,
    this.externalUrl,
  });
  final String taskId;
  final String proposalId;
  final String talentUserId;
  final String businessUserId;
  final String description;
  final String? externalUrl;
}

class RequestRevisionParams {
  const RequestRevisionParams({
    required this.deliveryId,
    required this.note,
  });
  final String deliveryId;
  final String note;
}

class GetDeliveriesUseCase
    implements UseCase<List<Delivery>, String> {
  GetDeliveriesUseCase(this._repository);
  final DeliveryRepository _repository;

  @override
  Future<Either<Failure, List<Delivery>>> call(String params) =>
      _repository.forTask(params);
}

class SubmitDeliveryUseCase
    implements UseCase<Delivery, SubmitDeliveryParams> {
  SubmitDeliveryUseCase(this._repository);
  final DeliveryRepository _repository;

  @override
  Future<Either<Failure, Delivery>> call(SubmitDeliveryParams params) =>
      _repository.submit(
        taskId: params.taskId,
        proposalId: params.proposalId,
        talentUserId: params.talentUserId,
        businessUserId: params.businessUserId,
        description: params.description,
        externalUrl: params.externalUrl,
      );
}

class ApproveDeliveryUseCase implements UseCase<Unit, Delivery> {
  ApproveDeliveryUseCase(this._repository);
  final DeliveryRepository _repository;

  @override
  Future<Either<Failure, Unit>> call(Delivery params) =>
      _repository.approve(params);
}

class RequestRevisionUseCase
    implements UseCase<Delivery, RequestRevisionParams> {
  RequestRevisionUseCase(this._repository);
  final DeliveryRepository _repository;

  @override
  Future<Either<Failure, Delivery>> call(RequestRevisionParams params) =>
      _repository.requestRevision(
        deliveryId: params.deliveryId,
        note: params.note,
      );
}
