import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/delivery.dart';
import '../../domain/usecases/delivery_usecases.dart';

class DeliveryState extends Equatable {
  const DeliveryState({
    this.loading = false,
    this.submitting = false,
    this.deliveries = const [],
    this.error,
    this.success,
  });

  final bool loading;
  final bool submitting;
  final List<Delivery> deliveries;
  final String? error;
  final String? success;

  DeliveryState copyWith({
    bool? loading,
    bool? submitting,
    List<Delivery>? deliveries,
    String? error,
    String? success,
    bool clearMessages = false,
  }) {
    return DeliveryState(
      loading: loading ?? this.loading,
      submitting: submitting ?? this.submitting,
      deliveries: deliveries ?? this.deliveries,
      error: clearMessages ? null : (error ?? this.error),
      success: clearMessages ? null : (success ?? this.success),
    );
  }

  @override
  List<Object?> get props =>
      [loading, submitting, deliveries, error, success];
}

class DeliveryCubit extends Cubit<DeliveryState> {
  DeliveryCubit({
    required GetDeliveriesUseCase getDeliveries,
    required SubmitDeliveryUseCase submitDelivery,
    required ApproveDeliveryUseCase approveDelivery,
    required RequestRevisionUseCase requestRevision,
  })  : _getDeliveries = getDeliveries,
        _submitDelivery = submitDelivery,
        _approveDelivery = approveDelivery,
        _requestRevision = requestRevision,
        super(const DeliveryState());

  final GetDeliveriesUseCase _getDeliveries;
  final SubmitDeliveryUseCase _submitDelivery;
  final ApproveDeliveryUseCase _approveDelivery;
  final RequestRevisionUseCase _requestRevision;

  String? _taskId;

  Future<void> load(String taskId) async {
    _taskId = taskId;
    emit(state.copyWith(loading: true, clearMessages: true));
    final result = await _getDeliveries(taskId);
    result.fold(
      (failure) => emit(state.copyWith(loading: false, error: failure.message)),
      (deliveries) =>
          emit(state.copyWith(loading: false, deliveries: deliveries)),
    );
  }

  Future<void> submit(SubmitDeliveryParams params) async {
    emit(state.copyWith(submitting: true, clearMessages: true));
    final result = await _submitDelivery(params);
    result.fold(
      (failure) =>
          emit(state.copyWith(submitting: false, error: failure.message)),
      (delivery) async {
        emit(state.copyWith(
          submitting: false,
          success: 'deliverySubmitted',
          deliveries: [delivery, ...state.deliveries],
        ));
      },
    );
  }

  Future<void> approve(Delivery delivery) async {
    emit(state.copyWith(submitting: true, clearMessages: true));
    final result = await _approveDelivery(delivery);
    result.fold(
      (failure) =>
          emit(state.copyWith(submitting: false, error: failure.message)),
      (_) async {
        emit(state.copyWith(submitting: false, success: 'deliveryApproved'));
        final taskId = _taskId;
        if (taskId != null) await load(taskId);
      },
    );
  }

  Future<void> requestRevision(Delivery delivery, String note) async {
    emit(state.copyWith(submitting: true, clearMessages: true));
    final result = await _requestRevision(
      RequestRevisionParams(deliveryId: delivery.id, note: note),
    );
    result.fold(
      (failure) =>
          emit(state.copyWith(submitting: false, error: failure.message)),
      (updated) {
        emit(state.copyWith(
          submitting: false,
          success: 'revisionRequested',
          deliveries: state.deliveries
              .map((d) => d.id == updated.id ? updated : d)
              .toList(),
        ));
      },
    );
  }

  void clearMessages() => emit(state.copyWith(clearMessages: true));
}
