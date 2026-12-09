import 'package:equatable/equatable.dart';

enum MessageType {
  text('text'),
  file('file');

  const MessageType(this.value);
  final String value;

  static MessageType fromValue(String? value) =>
      value == 'file' ? MessageType.file : MessageType.text;
}

class Message extends Equatable {
  const Message({
    required this.id,
    required this.conversationId,
    required this.senderUserId,
    required this.content,
    this.messageType = MessageType.text,
    this.attachmentFileId,
    this.isDeleted = false,
    this.createdAt,
  });

  final String id;
  final String conversationId;
  final String senderUserId;
  final String content;
  final MessageType messageType;
  final String? attachmentFileId;
  final bool isDeleted;
  final DateTime? createdAt;

  @override
  List<Object?> get props => [
        id,
        conversationId,
        senderUserId,
        content,
        messageType,
        attachmentFileId,
        isDeleted,
        createdAt,
      ];
}
