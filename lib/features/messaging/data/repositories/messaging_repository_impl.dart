import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../../profiles/data/datasources/profile_remote_data_source.dart';
import '../../domain/entities/conversation.dart';
import '../../domain/entities/message.dart';
import '../../domain/repositories/messaging_repository.dart';
import '../datasources/messaging_remote_data_source.dart';

class MessagingRepositoryImpl implements MessagingRepository {
  MessagingRepositoryImpl({
    required MessagingRemoteDataSource dataSource,
    required ProfileRemoteDataSource profiles,
  })  : _dataSource = dataSource,
        _profiles = profiles;

  final MessagingRemoteDataSource _dataSource;
  final ProfileRemoteDataSource _profiles;

  @override
  Future<Either<Failure, List<Conversation>>> conversations(
    String userId,
  ) async {
    try {
      final conversations = await _dataSource.listConversations(userId);
      if (conversations.isEmpty) return const Right([]);
      final otherIds = conversations
          .map((c) => c.counterpartId(userId))
          .toSet()
          .toList();
      final profiles = await _profiles.listProfilesByIds(otherIds);
      final names = {for (final p in profiles) p.userId: p};
      final enriched = <Conversation>[];
      for (final conversation in conversations) {
        final other = names[conversation.counterpartId(userId)];
        var preview = conversation.lastMessagePreview;
        if (preview == null && conversation.lastMessageId != null) {
          final message =
              await _dataSource.getMessageById(conversation.lastMessageId!);
          preview = message?.content;
        }
        enriched.add(conversation.copyWith(
          counterpartName: other?.fullName,
          counterpartAvatarFileId: other?.avatarFileId,
          lastMessagePreview: preview,
        ));
      }
      return Right(enriched);
    } catch (e) {
      return Left(mapAppwriteException(e));
    }
  }

  @override
  Future<Either<Failure, Conversation>> openForTask({
    required String taskId,
    required String businessUserId,
    required String talentUserId,
  }) async {
    try {
      final existing = await _dataSource.findConversationByTask(taskId);
      if (existing != null) return Right(existing);
      final conversation = await _dataSource.createConversation(
        taskId: taskId,
        businessUserId: businessUserId,
        talentUserId: talentUserId,
      );
      return Right(conversation);
    } catch (e) {
      return Left(mapAppwriteException(e));
    }
  }

  @override
  Future<Either<Failure, List<Message>>> messages(String conversationId) async {
    try {
      return Right(await _dataSource.listMessages(conversationId));
    } catch (e) {
      return Left(mapAppwriteException(e));
    }
  }

  @override
  Future<Either<Failure, Message>> send({
    required String conversationId,
    required String senderUserId,
    required String otherUserId,
    required String content,
    String? attachmentFileId,
  }) async {
    try {
      final message = await _dataSource.sendMessage(
        conversationId: conversationId,
        senderUserId: senderUserId,
        otherUserId: otherUserId,
        content: content,
        attachmentFileId: attachmentFileId,
      );
      return Right(message);
    } catch (e) {
      return Left(mapAppwriteException(e));
    }
  }

  @override
  Future<Either<Failure, Unit>> markRead({
    required String conversationId,
    required String userId,
  }) async {
    try {
      await _dataSource.markRead(
        conversationId: conversationId,
        userId: userId,
      );
      return const Right(unit);
    } catch (e) {
      return Left(mapAppwriteException(e));
    }
  }

  @override
  MessageStream watch(String conversationId) {
    final subscription = _dataSource.subscribeToMessages(conversationId);
    return MessageStream(
      stream: _dataSource.messageEvents(subscription, conversationId),
      close: () {
        try {
          subscription.close();
        } catch (_) {}
      },
    );
  }
}
