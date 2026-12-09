import 'dart:typed_data';

import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../entities/ai_entities.dart';

class AiSendRequest {
  const AiSendRequest({
    required this.userId,
    required this.assistantType,
    required this.message,
    this.conversation,
    this.taskId,
    this.attachmentFileIds = const [],
  });

  final String userId;
  final AssistantType assistantType;
  final String message;
  final AiConversation? conversation;
  final String? taskId;
  final List<String> attachmentFileIds;
}

class AiUploadRequest {
  const AiUploadRequest({
    required this.userId,
    required this.bytes,
    required this.fileName,
    this.mimeType,
  });

  final String userId;
  final Uint8List bytes;
  final String fileName;
  final String? mimeType;
}

class AiGenerateFileRequest {
  const AiGenerateFileRequest({
    required this.userId,
    required this.conversationId,
    required this.fileName,
    required this.format,
    required this.content,
  });

  final String userId;
  final String conversationId;
  final String fileName;
  final AiFileFormat format;
  final String content;
}

class AiSendResult {
  const AiSendResult({
    required this.conversation,
    required this.userMessage,
    required this.assistantMessage,
  });

  final AiConversation conversation;
  final AiMessage userMessage;
  final AiMessage assistantMessage;
}

abstract class AiRepository {
  Future<Either<Failure, List<AiConversation>>> conversations(String userId);

  Future<Either<Failure, List<AiMessage>>> messages(String conversationId);

  Future<Either<Failure, AiSendResult>> send(AiSendRequest request);

  Future<Either<Failure, Unit>> deleteConversation(String conversationId);

  Future<Either<Failure, List<AiGeneratedFile>>> generatedFiles(String userId);

  Future<Either<Failure, AiAttachment>> uploadAttachment(
    AiUploadRequest request,
  );

  Future<Either<Failure, Unit>> deleteAttachment({
    required String userId,
    required String fileId,
  });

  Future<Either<Failure, AiGeneratedFile>> generateFile(
    AiGenerateFileRequest request,
  );

  Future<Either<Failure, Uint8List>> downloadGeneratedFile(String fileId);

  Future<Either<Failure, Unit>> deleteGeneratedFile({
    required String userId,
    required String rowId,
    required String fileId,
  });
}
