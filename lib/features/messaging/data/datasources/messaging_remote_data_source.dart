import 'dart:async';

import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/services/appwrite/appwrite_service.dart';
import '../../../../core/services/appwrite/marketplace_actions.dart';
import '../../../../core/utils/app_utils.dart';
import '../../domain/entities/conversation.dart';
import '../../domain/entities/message.dart';

class MessagingRemoteDataSource {
  MessagingRemoteDataSource(this._appwrite)
      : _actions = MarketplaceActions(_appwrite);

  final AppwriteService _appwrite;
  final MarketplaceActions _actions;

  Future<Conversation?> findConversationByTask(String taskId) async {
    final list = await _appwrite.tables.listRows(
      databaseId: AppConfig.databaseId,
      tableId: 'conversations',
      queries: [Query.equal('task_id', taskId), Query.limit(1)],
    );
    if (list.rows.isEmpty) return null;
    return _mapConversation(list.rows.first);
  }

  Future<Conversation> createConversation({
    required String taskId,
    required String businessUserId,
    required String talentUserId,
  }) async {
    final result = await _actions.call('conversation.create', {
      'taskId': taskId,
    });
    return _mapConversationData(result);
  }

  Future<List<Conversation>> listConversations(String userId) async {
    final participants = await _appwrite.tables.listRows(
      databaseId: AppConfig.databaseId,
      tableId: 'conversation_participants',
      queries: [
        Query.equal('user_id', userId),
        Query.limit(100),
      ],
    );
    final ids = participants.rows
        .map((r) => (r.data['conversation_id'] ?? '').toString())
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList();
    if (ids.isEmpty) return const [];
    final list = await _appwrite.tables.listRows(
      databaseId: AppConfig.databaseId,
      tableId: 'conversations',
      queries: [
        Query.equal('\$id', ids),
        Query.orderDesc('updated_at'),
        Query.limit(100),
      ],
    );
    return list.rows.map(_mapConversation).toList();
  }

  Future<Message?> getMessageById(String messageId) async {
    try {
      final row = await _appwrite.tables.getRow(
        databaseId: AppConfig.databaseId,
        tableId: 'messages',
        rowId: messageId,
      );
      return _mapMessage(row);
    } on AppwriteException catch (e) {
      if (e.code == 404) return null;
      rethrow;
    }
  }

  Future<List<Message>> listMessages(String conversationId) async {
    final list = await _appwrite.tables.listRows(
      databaseId: AppConfig.databaseId,
      tableId: 'messages',
      queries: [
        Query.equal('conversation_id', conversationId),
        Query.orderAsc('created_at'),
        Query.limit(200),
      ],
    );
    return list.rows
        .map(_mapMessage)
        .where((m) => !m.isDeleted)
        .toList();
  }

  Future<Message> sendMessage({
    required String conversationId,
    required String senderUserId,
    required String otherUserId,
    required String content,
    String? attachmentFileId,
    MessageType type = MessageType.text,
  }) async {
    final result = await _actions.call('message.send', {
      'conversationId': conversationId,
      'content': content,
      'attachmentFileId': attachmentFileId,
    });
    return _mapMessageData(result);
  }

  Future<void> markRead({
    required String conversationId,
    required String userId,
  }) async {
    try {
      final list = await _appwrite.tables.listRows(
        databaseId: AppConfig.databaseId,
        tableId: 'conversation_participants',
        queries: [
          Query.equal('conversation_id', conversationId),
          Query.equal('user_id', userId),
          Query.limit(1),
        ],
      );
      if (list.rows.isEmpty) return;
      await _appwrite.tables.updateRow(
        databaseId: AppConfig.databaseId,
        tableId: 'conversation_participants',
        rowId: list.rows.first.$id,
        data: {
          'last_read_at': DateTime.now().toUtc().toIso8601String(),
        },
      );
    } catch (_) {}
  }

  RealtimeSubscription subscribeToMessages(String conversationId) {
    return _appwrite.realtime.subscribe([
      'databases.${AppConfig.databaseId}.tables.messages.rows',
    ]);
  }

  Stream<Message> messageEvents(RealtimeSubscription subscription,
      String conversationId) {
    return subscription.stream
        .map((event) {
          final payload = event.payload;
          final data = payload['data'] is Map
              ? Map<String, dynamic>.from(payload['data'] as Map)
              : payload;
          final id = (data['\$id'] ?? payload['\$id'] ?? '').toString();
          final convId = (data['conversation_id'] ?? '').toString();
          if (convId != conversationId) return null;
          return Message(
            id: id,
            conversationId: convId,
            senderUserId: (data['sender_user_id'] ?? '').toString(),
            content: (data['content'] ?? '').toString(),
            messageType: MessageType.fromValue(data['message_type']?.toString()),
            attachmentFileId: data['attachment_file_id']?.toString(),
            isDeleted: data['is_deleted'] as bool? ?? false,
            createdAt: AppUtils.parseDate(data['created_at']),
          );
        })
        .where((m) => m != null && !m.isDeleted)
        .cast<Message>();
  }

  Conversation _mapConversation(Row row) {
    return _mapConversationData({'\$id': row.$id, 'data': row.data});
  }

  Conversation _mapConversationData(Map<String, dynamic> row) {
    final d = _rowData(row);
    return Conversation(
      id: _rowId(row, d),
      taskId: (d['task_id'] ?? '').toString(),
      businessUserId: (d['business_user_id'] ?? '').toString(),
      talentUserId: (d['talent_user_id'] ?? '').toString(),
      lastMessageId: d['last_message_id']?.toString(),
      lastMessageAt: AppUtils.parseDate(d['last_message_at']),
      createdAt: AppUtils.parseDate(d['created_at']),
      updatedAt: AppUtils.parseDate(d['updated_at']),
    );
  }

  Message _mapMessage(Row row) {
    return _mapMessageData({'\$id': row.$id, 'data': row.data});
  }

  Message _mapMessageData(Map<String, dynamic> row) {
    final d = _rowData(row);
    return Message(
      id: _rowId(row, d),
      conversationId: (d['conversation_id'] ?? '').toString(),
      senderUserId: (d['sender_user_id'] ?? '').toString(),
      content: (d['content'] ?? '').toString(),
      messageType: MessageType.fromValue(d['message_type']?.toString()),
      attachmentFileId: d['attachment_file_id']?.toString(),
      isDeleted: d['is_deleted'] as bool? ?? false,
      createdAt: AppUtils.parseDate(d['created_at']),
    );
  }

  Map<String, dynamic> _rowData(Map<String, dynamic> row) {
    final raw = row['data'];
    return raw is Map
        ? Map<String, dynamic>.from(raw)
        : Map<String, dynamic>.from(row);
  }

  String _rowId(Map<String, dynamic> row, Map<String, dynamic> data) {
    return (row['\$id'] ??
            row['id'] ??
            data['\$id'] ??
            data['id'] ??
            '')
        .toString();
  }
}
