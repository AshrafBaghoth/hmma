import 'dart:async';

import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../entities/conversation.dart';
import '../entities/message.dart';

class MessageStream {
  const MessageStream({required this.stream, required this.close});
  final Stream<Message> stream;
  final void Function() close;
}

abstract class MessagingRepository {
  Future<Either<Failure, List<Conversation>>> conversations(String userId);

  Future<Either<Failure, Conversation>> openForTask({
    required String taskId,
    required String businessUserId,
    required String talentUserId,
  });

  Future<Either<Failure, List<Message>>> messages(String conversationId);

  Future<Either<Failure, Message>> send({
    required String conversationId,
    required String senderUserId,
    required String otherUserId,
    required String content,
    String? attachmentFileId,
  });

  Future<Either<Failure, Unit>> markRead({
    required String conversationId,
    required String userId,
  });

  MessageStream watch(String conversationId);
}
