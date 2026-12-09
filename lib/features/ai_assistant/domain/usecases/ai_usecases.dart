import 'dart:typed_data';

import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/ai_entities.dart';
import '../repositories/ai_repository.dart';

class GetAiConversationsUseCase
    implements UseCase<List<AiConversation>, String> {
  GetAiConversationsUseCase(this._repository);
  final AiRepository _repository;

  @override
  Future<Either<Failure, List<AiConversation>>> call(String params) =>
      _repository.conversations(params);
}

class GetAiMessagesUseCase implements UseCase<List<AiMessage>, String> {
  GetAiMessagesUseCase(this._repository);
  final AiRepository _repository;

  @override
  Future<Either<Failure, List<AiMessage>>> call(String params) =>
      _repository.messages(params);
}

class SendAiMessageUseCase implements UseCase<AiSendResult, AiSendRequest> {
  SendAiMessageUseCase(this._repository);
  final AiRepository _repository;

  @override
  Future<Either<Failure, AiSendResult>> call(AiSendRequest params) =>
      _repository.send(params);
}

class DeleteAiConversationUseCase implements UseCase<Unit, String> {
  DeleteAiConversationUseCase(this._repository);
  final AiRepository _repository;

  @override
  Future<Either<Failure, Unit>> call(String params) =>
      _repository.deleteConversation(params);
}

class GetAiFilesUseCase implements UseCase<List<AiGeneratedFile>, String> {
  GetAiFilesUseCase(this._repository);
  final AiRepository _repository;

  @override
  Future<Either<Failure, List<AiGeneratedFile>>> call(String params) =>
      _repository.generatedFiles(params);
}

class UploadAiAttachmentUseCase
    implements UseCase<AiAttachment, AiUploadRequest> {
  UploadAiAttachmentUseCase(this._repository);
  final AiRepository _repository;

  @override
  Future<Either<Failure, AiAttachment>> call(AiUploadRequest params) =>
      _repository.uploadAttachment(params);
}

class DeleteAiAttachmentUseCase
    implements UseCase<Unit, ({String userId, String fileId})> {
  DeleteAiAttachmentUseCase(this._repository);
  final AiRepository _repository;

  @override
  Future<Either<Failure, Unit>> call(({String userId, String fileId}) params) =>
      _repository.deleteAttachment(
        userId: params.userId,
        fileId: params.fileId,
      );
}

class GenerateAiFileUseCase
    implements UseCase<AiGeneratedFile, AiGenerateFileRequest> {
  GenerateAiFileUseCase(this._repository);
  final AiRepository _repository;

  @override
  Future<Either<Failure, AiGeneratedFile>> call(AiGenerateFileRequest params) =>
      _repository.generateFile(params);
}

class DownloadAiFileUseCase implements UseCase<Uint8List, String> {
  DownloadAiFileUseCase(this._repository);
  final AiRepository _repository;

  @override
  Future<Either<Failure, Uint8List>> call(String params) =>
      _repository.downloadGeneratedFile(params);
}

class DeleteAiGeneratedFileUseCase
    implements UseCase<Unit, ({String userId, String rowId, String fileId})> {
  DeleteAiGeneratedFileUseCase(this._repository);
  final AiRepository _repository;

  @override
  Future<Either<Failure, Unit>> call(
    ({String userId, String rowId, String fileId}) params,
  ) => _repository.deleteGeneratedFile(
    userId: params.userId,
    rowId: params.rowId,
    fileId: params.fileId,
  );
}
