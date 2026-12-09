import 'package:equatable/equatable.dart';

class Review extends Equatable {
  const Review({
    required this.id,
    required this.taskId,
    required this.reviewerUserId,
    required this.revieweeUserId,
    required this.rating,
    this.comment,
    this.createdAt,
    this.reviewerName,
  });

  final String id;
  final String taskId;
  final String reviewerUserId;
  final String revieweeUserId;
  final int rating;
  final String? comment;
  final DateTime? createdAt;
  final String? reviewerName;

  Review copyWith({String? reviewerName}) => Review(
        id: id,
        taskId: taskId,
        reviewerUserId: reviewerUserId,
        revieweeUserId: revieweeUserId,
        rating: rating,
        comment: comment,
        createdAt: createdAt,
        reviewerName: reviewerName ?? this.reviewerName,
      );

  @override
  List<Object?> get props => [
        id,
        taskId,
        reviewerUserId,
        revieweeUserId,
        rating,
        comment,
        createdAt,
        reviewerName,
      ];
}
