import 'package:equatable/equatable.dart';

enum ProposalStatus {
  pending('pending'),
  accepted('accepted'),
  rejected('rejected'),
  withdrawn('withdrawn');

  const ProposalStatus(this.value);
  final String value;

  static ProposalStatus fromValue(String? value) {
    return ProposalStatus.values.firstWhere(
      (s) => s.value == value,
      orElse: () => ProposalStatus.pending,
    );
  }
}

class Proposal extends Equatable {
  const Proposal({
    required this.id,
    required this.taskId,
    required this.talentUserId,
    required this.businessUserId,
    required this.proposedPrice,
    required this.estimatedDuration,
    required this.message,
    this.currency = 'YER',
    this.status = ProposalStatus.pending,
    this.createdAt,
    this.updatedAt,
    this.talentName,
    this.taskTitle,
  });

  final String id;
  final String taskId;
  final String talentUserId;
  final String businessUserId;
  final double proposedPrice;
  final String currency;
  final String estimatedDuration;
  final String message;
  final ProposalStatus status;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String? talentName;
  final String? taskTitle;

  Proposal copyWith({String? talentName, String? taskTitle}) => Proposal(
        id: id,
        taskId: taskId,
        talentUserId: talentUserId,
        businessUserId: businessUserId,
        proposedPrice: proposedPrice,
        estimatedDuration: estimatedDuration,
        message: message,
        currency: currency,
        status: status,
        createdAt: createdAt,
        updatedAt: updatedAt,
        talentName: talentName ?? this.talentName,
        taskTitle: taskTitle ?? this.taskTitle,
      );

  @override
  List<Object?> get props => [
        id,
        taskId,
        talentUserId,
        businessUserId,
        proposedPrice,
        currency,
        estimatedDuration,
        message,
        status,
        createdAt,
        updatedAt,
        talentName,
        taskTitle,
      ];
}
