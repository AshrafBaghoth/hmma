import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../../profiles/data/datasources/profile_remote_data_source.dart';
import '../../domain/entities/review.dart';
import '../../domain/repositories/review_repository.dart';
import '../datasources/review_remote_data_source.dart';

class ReviewRepositoryImpl implements ReviewRepository {
  ReviewRepositoryImpl({
    required ReviewRemoteDataSource dataSource,
    required ProfileRemoteDataSource profiles,
  })  : _dataSource = dataSource,
        _profiles = profiles;

  final ReviewRemoteDataSource _dataSource;
  final ProfileRemoteDataSource _profiles;

  Future<List<Review>> _enrich(List<Review> reviews) async {
    if (reviews.isEmpty) return reviews;
    final ids = reviews.map((r) => r.reviewerUserId).toSet().toList();
    final profiles = await _profiles.listProfilesByIds(ids);
    final names = {for (final p in profiles) p.userId: p.fullName};
    return reviews
        .map((r) => r.copyWith(reviewerName: names[r.reviewerUserId]))
        .toList();
  }

  @override
  Future<Either<Failure, List<Review>>> forUser(String revieweeUserId) async {
    try {
      final reviews = await _dataSource.listForUser(revieweeUserId);
      return Right(await _enrich(reviews));
    } catch (e) {
      return Left(mapAppwriteException(e));
    }
  }

  @override
  Future<Either<Failure, List<Review>>> forTask(String taskId) async {
    try {
      final reviews = await _dataSource.listForTask(taskId);
      return Right(await _enrich(reviews));
    } catch (e) {
      return Left(mapAppwriteException(e));
    }
  }

  @override
  Future<Either<Failure, Review>> submit({
    required String taskId,
    required String reviewerUserId,
    required String revieweeUserId,
    required int rating,
    String? comment,
  }) async {
    try {
      final review = await _dataSource.createReview(
        taskId: taskId,
        reviewerUserId: reviewerUserId,
        revieweeUserId: revieweeUserId,
        rating: rating,
        comment: comment,
      );
      return Right(review);
    } catch (e) {
      return Left(mapAppwriteException(e));
    }
  }
}
