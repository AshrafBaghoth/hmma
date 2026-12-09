import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/review.dart';
import '../../domain/usecases/review_usecases.dart';

class ReviewsState extends Equatable {
  const ReviewsState({
    this.loading = false,
    this.reviews = const [],
    this.error,
  });

  final bool loading;
  final List<Review> reviews;
  final String? error;

  ReviewsState copyWith({
    bool? loading,
    List<Review>? reviews,
    String? error,
    bool clearError = false,
  }) {
    return ReviewsState(
      loading: loading ?? this.loading,
      reviews: reviews ?? this.reviews,
      error: clearError ? null : (error ?? this.error),
    );
  }

  @override
  List<Object?> get props => [loading, reviews, error];
}

class ReviewsCubit extends Cubit<ReviewsState> {
  ReviewsCubit({
    required GetUserReviewsUseCase getUserReviews,
    required GetTaskReviewsUseCase getTaskReviews,
  })  : _getUserReviews = getUserReviews,
        _getTaskReviews = getTaskReviews,
        super(const ReviewsState());

  final GetUserReviewsUseCase _getUserReviews;
  final GetTaskReviewsUseCase _getTaskReviews;

  Future<void> loadForUser(String userId) async {
    emit(state.copyWith(loading: true, clearError: true));
    final result = await _getUserReviews(userId);
    result.fold(
      (failure) => emit(state.copyWith(loading: false, error: failure.message)),
      (reviews) => emit(state.copyWith(loading: false, reviews: reviews)),
    );
  }

  Future<void> loadForTask(String taskId) async {
    emit(state.copyWith(loading: true, clearError: true));
    final result = await _getTaskReviews(taskId);
    result.fold(
      (failure) => emit(state.copyWith(loading: false, error: failure.message)),
      (reviews) => emit(state.copyWith(loading: false, reviews: reviews)),
    );
  }
}
