import 'package:equatable/equatable.dart';

enum DeliveryStatus {
  pendingReview('pending_review'),
  approved('approved'),
  revisionRequested('revision_requested');

  const DeliveryStatus(this.value);
  final String value;

  static DeliveryStatus fromValue(String? value) {
    return DeliveryStatus.values.firstWhere(
      (s) => s.value == value,
      orElse: () => DeliveryStatus.pendingReview,
    );
  }
}

class Delivery extends Equatable {
  const Delivery({
    required this.id,
    required this.taskId,
    required this.proposalId,
    required this.talentUserId,
    required this.businessUserId,
    required this.description,
    this.externalUrl,
    this.status = DeliveryStatus.pendingReview,
    this.revisionNote,
    this.reviewedAt,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String taskId;
  final String proposalId;
  final String talentUserId;
  final String businessUserId;
  final String description;
  final String? externalUrl;
  final DeliveryStatus status;
  final String? revisionNote;
  final DateTime? reviewedAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isApproved => status == DeliveryStatus.approved;
  bool get needsRevision => status == DeliveryStatus.revisionRequested;

  @override
  List<Object?> get props => [
        id,
        taskId,
        proposalId,
        talentUserId,
        businessUserId,
        description,
        externalUrl,
        status,
        revisionNote,
        reviewedAt,
        createdAt,
        updatedAt,
      ];
}
