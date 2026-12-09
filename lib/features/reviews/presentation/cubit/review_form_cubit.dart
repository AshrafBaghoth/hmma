import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/review.dart';
import '../../domain/usecases/review_usecases.dart';

class ReviewFormState extends Equatable {
  const ReviewFormState({
    this.submitting = false,
    this.rating = 5,
    this.submitted,
    this.error,
  });

  final bool submitting;
  final int rating;
  final Review? submitted;
  final String? error;

  ReviewFormState copyWith({
    bool? submitting,
    int? rating,
    Review? submitted,
    String? error,
    bool clearError = false,
  }) {
    return ReviewFormState(
      submitting: submitting ?? this.submitting,
      rating: rating ?? this.rating,
      submitted: submitted ?? this.submitted,
      error: clearError ? null : (error ?? this.error),
    );
  }

  @override
  List<Object?> get props => [submitting, rating, submitted, error];
}

class ReviewFormCubit extends Cubit<ReviewFormState> {
  ReviewFormCubit({required SubmitReviewUseCase submitReview})
      : _submitReview = submitReview,
        super(const ReviewFormState());

  final SubmitReviewUseCase _submitReview;

  void setRating(int rating) => emit(state.copyWith(rating: rating));

  Future<void> submit({
    required String taskId,
    required String reviewerUserId,
    required String revieweeUserId,
    String? comment,
  }) async {
    if (state.submitting) return;
    emit(state.copyWith(submitting: true, clearError: true));
    final result = await _submitReview(
      SubmitReviewParams(
        taskId: taskId,
        reviewerUserId: reviewerUserId,
        revieweeUserId: revieweeUserId,
        rating: state.rating,
        comment: comment,
      ),
    );
    result.fold(
      (failure) => emit(state.copyWith(submitting: false, error: failure.message)),
      (review) => emit(state.copyWith(submitting: false, submitted: review)),
    );
  }
}
