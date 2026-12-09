import 'package:equatable/equatable.dart';

enum AssistantType {
  dataEntry('data_entry', 'dataEntry', 'dataEntryDesc'),
  brandIdentity('brand_identity', 'brandIdentity', 'brandDesc'),
  contentWriting('content_writing', 'contentWriting', 'writingDesc'),
  marketing('marketing', 'marketing', 'marketingDesc'),
  programming('programming', 'programming', 'programmingDesc'),
  general('general', 'general', 'generalDesc');

  const AssistantType(this.value, this.labelKey, this.descriptionKey);
  final String value;
  final String labelKey;
  final String descriptionKey;

  static AssistantType fromValue(String? value) {
    return AssistantType.values.firstWhere(
      (a) => a.value == value,
      orElse: () => AssistantType.general,
    );
  }
}

enum AiRole {
  user('user'),
  assistant('assistant'),
  system('system');

  const AiRole(this.value);
  final String value;

  static AiRole fromValue(String? value) {
    return switch (value) {
      'assistant' => AiRole.assistant,
      'system' => AiRole.system,
      _ => AiRole.user,
    };
  }
}

class AiAttachment extends Equatable {
  const AiAttachment({required this.fileId, required this.name});

  final String fileId;
  final String name;

  @override
  List<Object?> get props => [fileId, name];
}

enum AiFileFormat {
  csv('csv', 'text/csv', 'saveAsCsv'),
  text('txt', 'text/plain', 'saveAsText'),
  markdown('md', 'text/markdown', 'saveAsMarkdown'),
  json('json', 'application/json', 'saveAsJson');

  const AiFileFormat(this.extension, this.mimeType, this.labelKey);
  final String extension;
  final String mimeType;
  final String labelKey;

  static AiFileFormat fromValue(String? value) {
    return AiFileFormat.values.firstWhere(
      (format) => format.extension == value,
      orElse: () => AiFileFormat.text,
    );
  }
}

class AiConversation extends Equatable {
  const AiConversation({
    required this.id,
    required this.userId,
    required this.assistantType,
    required this.title,
    this.taskId,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String userId;
  final AssistantType assistantType;
  final String title;
  final String? taskId;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  AiConversation copyWith({String? title, DateTime? updatedAt}) =>
      AiConversation(
        id: id,
        userId: userId,
        assistantType: assistantType,
        title: title ?? this.title,
        taskId: taskId,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  @override
  List<Object?> get props => [
    id,
    userId,
    assistantType,
    title,
    taskId,
    createdAt,
    updatedAt,
  ];
}

class AiMessage extends Equatable {
  const AiMessage({
    required this.id,
    required this.conversationId,
    required this.userId,
    required this.role,
    required this.content,
    this.attachmentFileIds = const [],
    this.createdAt,
  });

  final String id;
  final String conversationId;
  final String userId;
  final AiRole role;
  final String content;
  final List<String> attachmentFileIds;
  final DateTime? createdAt;

  @override
  List<Object?> get props => [
    id,
    conversationId,
    userId,
    role,
    content,
    attachmentFileIds,
    createdAt,
  ];
}

class AiGeneratedFile extends Equatable {
  const AiGeneratedFile({
    required this.id,
    required this.userId,
    required this.conversationId,
    required this.fileId,
    required this.fileName,
    required this.fileType,
    this.taskId,
    this.createdAt,
  });

  final String id;
  final String userId;
  final String conversationId;
  final String? taskId;
  final String fileId;
  final String fileName;
  final String fileType;
  final DateTime? createdAt;

  @override
  List<Object?> get props => [
    id,
    userId,
    conversationId,
    fileId,
    fileName,
    fileType,
    taskId,
  ];
}
