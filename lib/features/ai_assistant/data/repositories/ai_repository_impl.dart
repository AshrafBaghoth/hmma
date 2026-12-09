import 'dart:typed_data';

import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/ai_entities.dart';
import '../../domain/repositories/ai_repository.dart';
import '../datasources/ai_remote_data_source.dart';

class AiRepositoryImpl implements AiRepository {
  AiRepositoryImpl(this._dataSource);

  final AiRemoteDataSource _dataSource;

  @override
  Future<Either<Failure, List<AiConversation>>> conversations(
    String userId,
  ) async {
    try {
      return Right(await _dataSource.listConversations(userId));
    } catch (e) {
      return Left(mapAppwriteException(e));
    }
  }

  @override
  Future<Either<Failure, List<AiMessage>>> messages(
    String conversationId,
  ) async {
    try {
      return Right(await _dataSource.listMessages(conversationId));
    } catch (e) {
      return Left(mapAppwriteException(e));
    }
  }

  @override
  Future<Either<Failure, AiSendResult>> send(AiSendRequest request) async {
    try {
      final isNew = request.conversation == null;
      final conversation =
          request.conversation ??
          await _dataSource.createConversation(
            userId: request.userId,
            assistantType: request.assistantType,
            title: request.message,
            taskId: request.taskId,
          );
      final result = await _dataSource.invokeAssistant(
        conversationId: conversation.id,
        assistantType: request.assistantType,
        taskId: request.taskId,
        message: request.message,
        attachmentFileIds: request.attachmentFileIds,
      );
      final userMessage = await _dataSource.saveMessage(
        conversationId: conversation.id,
        userId: request.userId,
        role: AiRole.user,
        content: request.message,
        attachmentFileIds: request.attachmentFileIds,
      );
      final assistantMessage = await _dataSource.saveMessage(
        conversationId: conversation.id,
        userId: request.userId,
        role: AiRole.assistant,
        content: result.content,
      );
      if (isNew) {
        await _dataSource.updateConversationTitle(
          conversationId: conversation.id,
          title: request.message,
        );
      }
      return Right(
        AiSendResult(
          conversation: conversation,
          userMessage: userMessage,
          assistantMessage: assistantMessage,
        ),
      );
    } on AiException catch (e) {
      return Left(_mapAiException(e));
    } catch (e) {
      return Left(mapAppwriteException(e));
    }
  }

  @override
  Future<Either<Failure, Unit>> deleteConversation(
    String conversationId,
  ) async {
    try {
      await _dataSource.deleteConversation(conversationId);
      return const Right(unit);
    } catch (e) {
      return Left(_mapAiException(e));
    }
  }

  @override
  Future<Either<Failure, List<AiGeneratedFile>>> generatedFiles(
    String userId,
  ) async {
    try {
      return Right(await _dataSource.listGeneratedFiles(userId));
    } catch (e) {
      return Left(mapAppwriteException(e));
    }
  }

  @override
  Future<Either<Failure, AiAttachment>> uploadAttachment(
    AiUploadRequest request,
  ) async {
    try {
      return Right(await _dataSource.uploadAttachment(request));
    } catch (e) {
      return Left(_mapAiException(e));
    }
  }

  @override
  Future<Either<Failure, Unit>> deleteAttachment({
    required String userId,
    required String fileId,
  }) async {
    try {
      await _dataSource.deleteAttachment(userId: userId, fileId: fileId);
      return const Right(unit);
    } catch (e) {
      return Left(mapAppwriteException(e));
    }
  }

  @override
  Future<Either<Failure, AiGeneratedFile>> generateFile(
    AiGenerateFileRequest request,
  ) async {
    try {
      return Right(await _dataSource.generateFile(request));
    } catch (e) {
      return Left(_mapAiException(e));
    }
  }

  @override
  Future<Either<Failure, Uint8List>> downloadGeneratedFile(
    String fileId,
  ) async {
    try {
      return Right(await _dataSource.downloadGeneratedFile(fileId));
    } catch (e) {
      return Left(mapAppwriteException(e));
    }
  }

  @override
  Future<Either<Failure, Unit>> deleteGeneratedFile({
    required String userId,
    required String rowId,
    required String fileId,
  }) async {
    try {
      await _dataSource.deleteGeneratedFile(
        userId: userId,
        rowId: rowId,
        fileId: fileId,
      );
      return const Right(unit);
    } catch (e) {
      return Left(mapAppwriteException(e));
    }
  }

  Failure _mapAiException(Object error) {
    if (error is! AiException) return mapAppwriteException(error);
    return switch (error.code) {
      'quota_exceeded' => QuotaFailure(error.message),
      'file_too_large' => StorageFailure(error.message),
      'unsupported_file' => ValidationFailure(error.message),
      'too_many_attachments' => ValidationFailure(error.message),
      'task_not_authorized' => AuthorizationFailure(error.message),
      'conversation_not_found' => NotFoundFailure(error.message),
      'unauthorized' => AuthenticationFailure(error.message),
      'not_deployed' => ServerFailure(error.message),
      _ => ServerFailure(error.message),
    };
  }
}
