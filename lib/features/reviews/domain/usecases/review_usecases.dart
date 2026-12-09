import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/review.dart';
import '../repositories/review_repository.dart';

class SubmitReviewParams {
  const SubmitReviewParams({
    required this.taskId,
    required this.reviewerUserId,
    required this.revieweeUserId,
    required this.rating,
    this.comment,
  });
  final String taskId;
  final String reviewerUserId;
  final String revieweeUserId;
  final int rating;
  final String? comment;
}

class GetUserReviewsUseCase implements UseCase<List<Review>, String> {
  GetUserReviewsUseCase(this._repository);
  final ReviewRepository _repository;

  @override
  Future<Either<Failure, List<Review>>> call(String params) =>
      _repository.forUser(params);
}

class GetTaskReviewsUseCase implements UseCase<List<Review>, String> {
  GetTaskReviewsUseCase(this._repository);
  final ReviewRepository _repository;

  @override
  Future<Either<Failure, List<Review>>> call(String params) =>
      _repository.forTask(params);
}

class SubmitReviewUseCase implements UseCase<Review, SubmitReviewParams> {
  SubmitReviewUseCase(this._repository);
  final ReviewRepository _repository;

  @override
  Future<Either<Failure, Review>> call(SubmitReviewParams params) =>
      _repository.submit(
        taskId: params.taskId,
        reviewerUserId: params.reviewerUserId,
        revieweeUserId: params.revieweeUserId,
        rating: params.rating,
        comment: params.comment,
      );
}
