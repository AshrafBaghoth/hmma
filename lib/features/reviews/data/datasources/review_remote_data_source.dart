import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/services/appwrite/app_permissions.dart';
import '../../../../core/services/appwrite/appwrite_service.dart';
import '../../../../core/utils/app_utils.dart';
import '../../domain/entities/review.dart';

class ReviewRemoteDataSource {
  ReviewRemoteDataSource(this._appwrite);

  final AppwriteService _appwrite;

  Future<List<Review>> listForUser(String revieweeUserId) async {
    final list = await _appwrite.tables.listRows(
      databaseId: AppConfig.databaseId,
      tableId: 'reviews',
      queries: [
        Query.equal('reviewee_user_id', revieweeUserId),
        Query.orderDesc('\$createdAt'),
        Query.limit(50),
      ],
    );
    return list.rows.map(_map).toList();
  }

  Future<List<Review>> listForTask(String taskId) async {
    final list = await _appwrite.tables.listRows(
      databaseId: AppConfig.databaseId,
      tableId: 'reviews',
      queries: [
        Query.equal('task_id', taskId),
        Query.limit(10),
      ],
    );
    return list.rows.map(_map).toList();
  }

  Future<Review> createReview({
    required String taskId,
    required String reviewerUserId,
    required String revieweeUserId,
    required int rating,
    String? comment,
  }) async {
    final existing = await _appwrite.tables.listRows(
      databaseId: AppConfig.databaseId,
      tableId: 'reviews',
      queries: [
        Query.equal('task_id', taskId),
        Query.equal('reviewer_user_id', reviewerUserId),
        Query.limit(1),
      ],
    );
    if (existing.rows.isNotEmpty) {
      throw AppwriteException(
        'You have already reviewed this task.',
        409,
      );
    }
    final row = await _appwrite.tables.createRow(
      databaseId: AppConfig.databaseId,
      tableId: 'reviews',
      rowId: ID.unique(),
      data: {
        'task_id': taskId,
        'reviewer_user_id': reviewerUserId,
        'reviewee_user_id': revieweeUserId,
        'rating': rating,
        'comment': AppUtils.trimmedOrNull(comment),
        'created_at': DateTime.now().toUtc().toIso8601String(),
      },
      permissions: AppPermissions.publicReadOwnerWrite(reviewerUserId),
    );
    return _map(row);
  }

  Review _map(Row row) {
    final d = row.data;
    return Review(
      id: row.$id,
      taskId: (d['task_id'] ?? '').toString(),
      reviewerUserId: (d['reviewer_user_id'] ?? '').toString(),
      revieweeUserId: (d['reviewee_user_id'] ?? '').toString(),
      rating: (d['rating'] as num?)?.toInt() ?? 5,
      comment: d['comment']?.toString(),
      createdAt: AppUtils.parseDate(d['created_at']),
    );
  }
}
