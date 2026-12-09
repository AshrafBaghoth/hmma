import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/conversation.dart';
import '../entities/message.dart';
import '../repositories/messaging_repository.dart';

class OpenConversationParams {
  const OpenConversationParams({
    required this.taskId,
    required this.businessUserId,
    required this.talentUserId,
  });
  final String taskId;
  final String businessUserId;
  final String talentUserId;
}

class SendMessageParams {
  const SendMessageParams({
    required this.conversationId,
    required this.senderUserId,
    required this.otherUserId,
    required this.content,
    this.attachmentFileId,
  });
  final String conversationId;
  final String senderUserId;
  final String otherUserId;
  final String content;
  final String? attachmentFileId;
}

class MarkReadParams {
  const MarkReadParams({required this.conversationId, required this.userId});
  final String conversationId;
  final String userId;
}

class GetConversationsUseCase
    implements UseCase<List<Conversation>, String> {
  GetConversationsUseCase(this._repository);
  final MessagingRepository _repository;

  @override
  Future<Either<Failure, List<Conversation>>> call(String params) =>
      _repository.conversations(params);
}

class OpenConversationUseCase
    implements UseCase<Conversation, OpenConversationParams> {
  OpenConversationUseCase(this._repository);
  final MessagingRepository _repository;

  @override
  Future<Either<Failure, Conversation>> call(OpenConversationParams params) =>
      _repository.openForTask(
        taskId: params.taskId,
        businessUserId: params.businessUserId,
        talentUserId: params.talentUserId,
      );
}

class GetMessagesUseCase implements UseCase<List<Message>, String> {
  GetMessagesUseCase(this._repository);
  final MessagingRepository _repository;

  @override
  Future<Either<Failure, List<Message>>> call(String params) =>
      _repository.messages(params);
}

class SendMessageUseCase implements UseCase<Message, SendMessageParams> {
  SendMessageUseCase(this._repository);
  final MessagingRepository _repository;

  @override
  Future<Either<Failure, Message>> call(SendMessageParams params) =>
      _repository.send(
        conversationId: params.conversationId,
        senderUserId: params.senderUserId,
        otherUserId: params.otherUserId,
        content: params.content,
        attachmentFileId: params.attachmentFileId,
      );
}

class MarkReadUseCase implements UseCase<Unit, MarkReadParams> {
  MarkReadUseCase(this._repository);
  final MessagingRepository _repository;

  @override
  Future<Either<Failure, Unit>> call(MarkReadParams params) =>
      _repository.markRead(
        conversationId: params.conversationId,
        userId: params.userId,
      );
}

class WatchMessagesUseCase {
  WatchMessagesUseCase(this._repository);
  final MessagingRepository _repository;

  MessageStream call(String conversationId) => _repository.watch(conversationId);
}
