import 'dart:convert';
import 'dart:typed_data';

import 'package:appwrite/appwrite.dart';
import 'package:appwrite/enums.dart';
import 'package:appwrite/models.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/services/appwrite/app_permissions.dart';
import '../../../../core/services/appwrite/appwrite_service.dart';
import '../../../../core/services/appwrite/storage_service.dart';
import '../../../../core/utils/app_utils.dart';
import '../../domain/entities/ai_entities.dart';
import '../../domain/repositories/ai_repository.dart';

class AiException implements Exception {
  AiException(this.message, {this.code});
  final String message;
  final String? code;

  @override
  String toString() => message;
}

class AiRemoteDataSource {
  AiRemoteDataSource(this._appwrite, this._storage);

  final AppwriteService _appwrite;
  final StorageService _storage;

  static const int maxAttachments = 4;
  static const Set<String> _allowedExtensions = {
    'txt',
    'csv',
    'json',
    'md',
    'pdf',
    'png',
    'jpg',
    'jpeg',
    'webp',
  };

  Future<List<AiConversation>> listConversations(String userId) async {
    final list = await _appwrite.tables.listRows(
      databaseId: AppConfig.databaseId,
      tableId: 'ai_conversations',
      queries: [
        Query.equal('user_id', userId),
        Query.orderDesc('updated_at'),
        Query.limit(50),
      ],
    );
    return list.rows.map(_mapConversation).toList();
  }

  Future<AiConversation> createConversation({
    required String userId,
    required AssistantType assistantType,
    required String title,
    String? taskId,
  }) async {
    final now = DateTime.now().toUtc().toIso8601String();
    final row = await _appwrite.tables.createRow(
      databaseId: AppConfig.databaseId,
      tableId: 'ai_conversations',
      rowId: ID.unique(),
      data: {
        'user_id': userId,
        'task_id': taskId,
        'assistant_type': assistantType.value,
        'title': _truncate(title, 120),
        'created_at': now,
        'updated_at': now,
      },
      permissions: AppPermissions.ownerOnly(userId),
    );
    return _mapConversation(row);
  }

  Future<void> updateConversationTitle({
    required String conversationId,
    required String title,
  }) async {
    await _appwrite.tables.updateRow(
      databaseId: AppConfig.databaseId,
      tableId: 'ai_conversations',
      rowId: conversationId,
      data: {
        'title': _truncate(title, 120),
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
    );
  }

  Future<void> deleteConversation(String conversationId) async {
    try {
      final execution = await _appwrite.functions.createExecution(
        functionId: 'ai-tools',
        body: jsonEncode({
          'action': 'deleteConversation',
          'conversationId': conversationId,
        }),
        method: ExecutionMethod.pOST,
        headers: const {'content-type': 'application/json'},
      );
      final payload = _decodeExecution(execution);
      if (payload['error'] != null) {
        throw AiException(
          payload['error'].toString(),
          code: payload['code']?.toString(),
        );
      }
    } on AppwriteException catch (e) {
      if (e.code == 404) {
        // Transitional fallback for deployments that predate the trusted
        // cascade function. Rows and files are owner-scoped by Appwrite.
        await _deleteConversationFallback(conversationId);
        return;
      }
      rethrow;
    }
  }

  Future<List<AiMessage>> listMessages(String conversationId) async {
    final list = await _appwrite.tables.listRows(
      databaseId: AppConfig.databaseId,
      tableId: 'ai_messages',
      queries: [
        Query.equal('conversation_id', conversationId),
        Query.orderAsc('created_at'),
        Query.limit(200),
      ],
    );
    return list.rows.map(_mapMessage).toList();
  }

  Future<AiMessage> saveMessage({
    required String conversationId,
    required String userId,
    required AiRole role,
    required String content,
    List<String> attachmentFileIds = const [],
  }) async {
    final now = DateTime.now().toUtc().toIso8601String();
    final row = await _appwrite.tables.createRow(
      databaseId: AppConfig.databaseId,
      tableId: 'ai_messages',
      rowId: ID.unique(),
      data: {
        'conversation_id': conversationId,
        'user_id': userId,
        'role': role.value,
        'content': content,
        'attachment_file_ids': attachmentFileIds,
        'created_at': now,
      },
      permissions: AppPermissions.ownerOnly(userId),
    );
    return _mapMessage(row);
  }

  Future<List<AiGeneratedFile>> listGeneratedFiles(String userId) async {
    final list = await _appwrite.tables.listRows(
      databaseId: AppConfig.databaseId,
      tableId: 'ai_generated_files',
      queries: [
        Query.equal('user_id', userId),
        Query.orderDesc('created_at'),
        Query.limit(50),
      ],
    );
    return list.rows.map(_mapFile).toList();
  }

  Future<AiAttachment> uploadAttachment(AiUploadRequest request) async {
    final fileName = _safeFileName(request.fileName);
    final extension = _extensionOf(fileName);
    if (!_allowedExtensions.contains(extension)) {
      throw AiException('unsupportedFile', code: 'unsupported_file');
    }
    if (request.bytes.length > AppConfig.maxUploadBytes) {
      throw AiException('fileTooLarge', code: 'file_too_large');
    }
    final fileId = await _storage.upload(
      userId: request.userId,
      bytes: request.bytes,
      fileName: fileName,
      mimeType: request.mimeType ?? _mimeTypeFor(extension),
      publicRead: false,
    );
    return AiAttachment(fileId: fileId, name: fileName);
  }

  Future<void> deleteAttachment({
    required String userId,
    required String fileId,
  }) async {
    await _storage.delete(fileId);
  }

  Future<AiGeneratedFile> generateFile(AiGenerateFileRequest request) async {
    try {
      final execution = await _appwrite.functions.createExecution(
        functionId: 'ai-tools',
        body: jsonEncode({
          'action': 'generateFile',
          'conversationId': request.conversationId,
          'fileName': request.fileName,
          'format': request.format.extension,
          'content': request.content,
        }),
        method: ExecutionMethod.pOST,
        headers: const {'content-type': 'application/json'},
      );
      final payload = _decodeExecution(execution);
      if (payload['error'] != null) {
        throw AiException(
          payload['error'].toString(),
          code: payload['code']?.toString(),
        );
      }
      final file = payload['file'];
      if (file is! Map) {
        throw AiException('invalidResponse', code: 'invalid_response');
      }
      return _mapGeneratedFileMap(Map<String, dynamic>.from(file));
    } on AppwriteException catch (e) {
      if (e.code == 404) {
        throw AiException('aiNotDeployed', code: 'not_deployed');
      }
      rethrow;
    }
  }

  Future<Uint8List> downloadGeneratedFile(String fileId) =>
      _storage.download(fileId);

  Future<void> deleteGeneratedFile({
    required String userId,
    required String rowId,
    required String fileId,
  }) async {
    try {
      await _storage.delete(fileId);
    } catch (_) {
      // The row still must be removed if the file was already deleted.
    }
    await _appwrite.tables.deleteRow(
      databaseId: AppConfig.databaseId,
      tableId: 'ai_generated_files',
      rowId: rowId,
    );
  }

  /// Invokes the trusted Appwrite Function that talks to Gemini. The Gemini
  /// API key never reaches the client.
  Future<AiFunctionResult> invokeAssistant({
    required String conversationId,
    required AssistantType assistantType,
    String? taskId,
    required String message,
    List<String> attachmentFileIds = const [],
  }) async {
    if (attachmentFileIds.length > maxAttachments) {
      throw AiException('tooManyAttachments', code: 'too_many_attachments');
    }
    try {
      final execution = await _appwrite.functions.createExecution(
        functionId: 'ai-chat',
        body: jsonEncode({
          'conversationId': conversationId,
          'assistantType': assistantType.value,
          'taskId': taskId,
          'message': message,
          'attachmentFileIds': attachmentFileIds,
        }),
        method: ExecutionMethod.pOST,
        headers: const {'content-type': 'application/json'},
      );
      final decoded = _decodeExecution(execution);
      final error = decoded['error'];
      if (error != null) {
        throw AiException(error.toString(), code: decoded['code']?.toString());
      }
      final content = (decoded['content'] ?? '').toString();
      if (content.trim().isEmpty) {
        throw AiException('emptyResponse', code: 'empty_response');
      }
      return AiFunctionResult(
        content: content,
        model: decoded['model']?.toString(),
      );
    } on AppwriteException catch (e) {
      if (e.code == 404) {
        throw AiException('aiNotDeployed', code: 'not_deployed');
      }
      if (e.code == 429) {
        throw AiException('quotaExceeded', code: 'quota_exceeded');
      }
      if (e.code == 401) {
        throw AiException('sessionExpired', code: 'unauthorized');
      }
      throw AiException(e.message ?? 'aiUnavailable', code: 'ai_unavailable');
    }
  }

  Map<String, dynamic> _decodeExecution(Execution execution) {
    final body = execution.responseBody;
    if (body.isNotEmpty) {
      try {
        final decoded = jsonDecode(body);
        if (decoded is Map<String, dynamic>) return decoded;
      } catch (_) {
        // Fall through to a safe generic error below.
      }
    }
    if (execution.status == ExecutionStatus.failed) {
      throw AiException('aiUnavailable', code: 'ai_unavailable');
    }
    return const {};
  }

  Future<void> _deleteConversationFallback(String conversationId) async {
    final messages = await listMessages(conversationId);
    for (final message in messages) {
      for (final fileId in message.attachmentFileIds) {
        try {
          await _storage.delete(fileId);
        } catch (_) {
          // Best effort; the message row is removed below regardless.
        }
      }
      await _appwrite.tables.deleteRow(
        databaseId: AppConfig.databaseId,
        tableId: 'ai_messages',
        rowId: message.id,
      );
    }
    final files = await _appwrite.tables.listRows(
      databaseId: AppConfig.databaseId,
      tableId: 'ai_generated_files',
      queries: [
        Query.equal('conversation_id', conversationId),
        Query.limit(100),
      ],
    );
    for (final row in files.rows) {
      try {
        await _storage.delete((row.data['file_id'] ?? '').toString());
      } catch (_) {
        // Best effort.
      }
      await _appwrite.tables.deleteRow(
        databaseId: AppConfig.databaseId,
        tableId: 'ai_generated_files',
        rowId: row.$id,
      );
    }
    await _appwrite.tables.deleteRow(
      databaseId: AppConfig.databaseId,
      tableId: 'ai_conversations',
      rowId: conversationId,
    );
  }

  String _safeFileName(String value) {
    final base = value.split(RegExp(r'[/\\]')).last.trim();
    final cleaned = base.replaceAll(RegExp(r'[^\w.\- ]'), '_');
    return _truncate(cleaned.isEmpty ? 'attachment' : cleaned, 120);
  }

  String _extensionOf(String fileName) {
    final index = fileName.lastIndexOf('.');
    if (index < 0 || index == fileName.length - 1) return '';
    return fileName.substring(index + 1).toLowerCase();
  }

  String _mimeTypeFor(String extension) => switch (extension) {
    'txt' => 'text/plain',
    'csv' => 'text/csv',
    'json' => 'application/json',
    'md' => 'text/markdown',
    'pdf' => 'application/pdf',
    'png' => 'image/png',
    'jpg' || 'jpeg' => 'image/jpeg',
    'webp' => 'image/webp',
    _ => 'application/octet-stream',
  };

  String _truncate(String value, int max) =>
      value.length <= max ? value : value.substring(0, max);

  AiConversation _mapConversation(Row row) {
    final d = row.data;
    return AiConversation(
      id: row.$id,
      userId: (d['user_id'] ?? '').toString(),
      assistantType: AssistantType.fromValue(d['assistant_type']?.toString()),
      title: (d['title'] ?? '').toString(),
      taskId: d['task_id']?.toString(),
      createdAt: AppUtils.parseDate(d['created_at']),
      updatedAt: AppUtils.parseDate(d['updated_at']),
    );
  }

  AiMessage _mapMessage(Row row) {
    final d = row.data;
    final attachments = d['attachment_file_ids'];
    return AiMessage(
      id: row.$id,
      conversationId: (d['conversation_id'] ?? '').toString(),
      userId: (d['user_id'] ?? '').toString(),
      role: AiRole.fromValue(d['role']?.toString()),
      content: (d['content'] ?? '').toString(),
      attachmentFileIds: attachments is List
          ? attachments.map((e) => e.toString()).toList()
          : const [],
      createdAt: AppUtils.parseDate(d['created_at']),
    );
  }

  AiGeneratedFile _mapFile(Row row) =>
      _mapGeneratedFileMap({...row.data, '\$id': row.$id});

  AiGeneratedFile _mapGeneratedFileMap(Map<String, dynamic> d) {
    return AiGeneratedFile(
      id: (d['\$id'] ?? d['id'] ?? '').toString(),
      userId: (d['user_id'] ?? '').toString(),
      conversationId: (d['conversation_id'] ?? '').toString(),
      taskId: d['task_id']?.toString(),
      fileId: (d['file_id'] ?? '').toString(),
      fileName: (d['file_name'] ?? '').toString(),
      fileType: (d['file_type'] ?? '').toString(),
      createdAt: AppUtils.parseDate(d['created_at']),
    );
  }
}

class AiFunctionResult {
  const AiFunctionResult({required this.content, this.model});
  final String content;
  final String? model;
}
