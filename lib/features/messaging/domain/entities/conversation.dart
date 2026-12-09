import 'package:equatable/equatable.dart';

class Conversation extends Equatable {
  const Conversation({
    required this.id,
    required this.taskId,
    required this.businessUserId,
    required this.talentUserId,
    this.lastMessageId,
    this.lastMessageAt,
    this.lastMessagePreview,
    this.createdAt,
    this.updatedAt,
    this.counterpartName,
    this.counterpartAvatarFileId,
    this.taskTitle,
  });

  final String id;
  final String taskId;
  final String businessUserId;
  final String talentUserId;
  final String? lastMessageId;
  final DateTime? lastMessageAt;
  final String? lastMessagePreview;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String? counterpartName;
  final String? counterpartAvatarFileId;
  final String? taskTitle;

  String counterpartId(String currentUserId) =>
      currentUserId == businessUserId ? talentUserId : businessUserId;

  Conversation copyWith({
    String? lastMessageId,
    DateTime? lastMessageAt,
    String? lastMessagePreview,
    String? counterpartName,
    String? counterpartAvatarFileId,
    String? taskTitle,
  }) {
    return Conversation(
      id: id,
      taskId: taskId,
      businessUserId: businessUserId,
      talentUserId: talentUserId,
      lastMessageId: lastMessageId ?? this.lastMessageId,
      lastMessageAt: lastMessageAt ?? this.lastMessageAt,
      lastMessagePreview: lastMessagePreview ?? this.lastMessagePreview,
      createdAt: createdAt,
      updatedAt: updatedAt,
      counterpartName: counterpartName ?? this.counterpartName,
      counterpartAvatarFileId:
          counterpartAvatarFileId ?? this.counterpartAvatarFileId,
      taskTitle: taskTitle ?? this.taskTitle,
    );
  }

  @override
  List<Object?> get props => [
        id,
        taskId,
        businessUserId,
        talentUserId,
        lastMessageId,
        lastMessageAt,
        lastMessagePreview,
        createdAt,
        updatedAt,
        counterpartName,
        counterpartAvatarFileId,
        taskTitle,
      ];
}
