import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../entities/review.dart';

abstract class ReviewRepository {
  Future<Either<Failure, List<Review>>> forUser(String revieweeUserId);

  Future<Either<Failure, List<Review>>> forTask(String taskId);

  Future<Either<Failure, Review>> submit({
    required String taskId,
    required String reviewerUserId,
    required String revieweeUserId,
    required int rating,
    String? comment,
  });
}
