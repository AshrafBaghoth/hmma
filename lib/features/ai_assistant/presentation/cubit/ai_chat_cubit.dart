import 'dart:async';
import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/ai_entities.dart';
import '../../domain/repositories/ai_repository.dart';
import '../../domain/usecases/ai_usecases.dart';

class AiChatState extends Equatable {
  const AiChatState({
    this.loading = false,
    this.sending = false,
    this.uploadingAttachment = false,
    this.generatingFile = false,
    this.messages = const [],
    this.attachments = const [],
    this.conversation,
    this.taskId,
    this.taskTitle,
    this.lastGeneratedFile,
    this.error,
  });

  final bool loading;
  final bool sending;
  final bool uploadingAttachment;
  final bool generatingFile;
  final List<AiMessage> messages;
  final List<AiAttachment> attachments;
  final AiConversation? conversation;
  final String? taskId;
  final String? taskTitle;
  final AiGeneratedFile? lastGeneratedFile;
  final String? error;

  bool get busy => sending || uploadingAttachment || generatingFile;

  AiChatState copyWith({
    bool? loading,
    bool? sending,
    bool? uploadingAttachment,
    bool? generatingFile,
    List<AiMessage>? messages,
    List<AiAttachment>? attachments,
    AiConversation? conversation,
    AiGeneratedFile? lastGeneratedFile,
    String? error,
    bool clearError = false,
    bool clearGeneratedFile = false,
  }) {
    return AiChatState(
      loading: loading ?? this.loading,
      sending: sending ?? this.sending,
      uploadingAttachment: uploadingAttachment ?? this.uploadingAttachment,
      generatingFile: generatingFile ?? this.generatingFile,
      messages: messages ?? this.messages,
      attachments: attachments ?? this.attachments,
      conversation: conversation ?? this.conversation,
      taskId: taskId,
      taskTitle: taskTitle,
      lastGeneratedFile: clearGeneratedFile
          ? null
          : (lastGeneratedFile ?? this.lastGeneratedFile),
      error: clearError ? null : (error ?? this.error),
    );
  }

  @override
  List<Object?> get props => [
    loading,
    sending,
    uploadingAttachment,
    generatingFile,
    messages,
    attachments,
    conversation,
    taskId,
    taskTitle,
    lastGeneratedFile,
    error,
  ];
}

class AiChatCubit extends Cubit<AiChatState> {
  AiChatCubit({
    required GetAiMessagesUseCase getMessages,
    required SendAiMessageUseCase sendMessage,
    required UploadAiAttachmentUseCase uploadAttachment,
    required DeleteAiAttachmentUseCase deleteAttachment,
    required GenerateAiFileUseCase generateFile,
  }) : _getMessages = getMessages,
       _sendMessage = sendMessage,
       _uploadAttachment = uploadAttachment,
       _deleteAttachment = deleteAttachment,
       _generateFile = generateFile,
       super(const AiChatState());

  final GetAiMessagesUseCase _getMessages;
  final SendAiMessageUseCase _sendMessage;
  final UploadAiAttachmentUseCase _uploadAttachment;
  final DeleteAiAttachmentUseCase _deleteAttachment;
  final GenerateAiFileUseCase _generateFile;

  late AssistantType _assistantType;
  String? _userId;
  String? _taskId;
  String? _taskTitle;

  void initialise({
    required String userId,
    required AssistantType assistantType,
    AiConversation? conversation,
    String? taskId,
    String? taskTitle,
  }) {
    _userId = userId;
    _assistantType = conversation?.assistantType ?? assistantType;
    _taskId = conversation?.taskId ?? taskId;
    _taskTitle = taskTitle;
    if (conversation != null) {
      emit(
        AiChatState(
          conversation: conversation,
          taskId: _taskId,
          taskTitle: _taskTitle,
        ),
      );
      _load(conversation.id);
    } else {
      emit(AiChatState(taskId: _taskId, taskTitle: _taskTitle));
    }
  }

  Future<void> _load(String conversationId) async {
    emit(state.copyWith(loading: true, clearError: true));
    final result = await _getMessages(conversationId);
    result.fold(
      (failure) => emit(state.copyWith(loading: false, error: failure.message)),
      (messages) => emit(state.copyWith(loading: false, messages: messages)),
    );
  }

  Future<void> uploadAttachment(
    Uint8List bytes, {
    required String fileName,
    String? mimeType,
  }) async {
    final userId = _userId;
    if (userId == null || state.uploadingAttachment || state.sending) return;
    if (state.attachments.length >= 4) {
      emit(state.copyWith(error: 'tooManyAttachments'));
      return;
    }
    emit(state.copyWith(uploadingAttachment: true, clearError: true));
    final result = await _uploadAttachment(
      AiUploadRequest(
        userId: userId,
        bytes: bytes,
        fileName: fileName,
        mimeType: mimeType,
      ),
    );
    result.fold(
      (failure) => emit(
        state.copyWith(uploadingAttachment: false, error: failure.message),
      ),
      (attachment) => emit(
        state.copyWith(
          uploadingAttachment: false,
          attachments: [...state.attachments, attachment],
        ),
      ),
    );
  }

  Future<void> removeAttachment(AiAttachment attachment) async {
    final userId = _userId;
    if (userId == null) return;
    final result = await _deleteAttachment((
      userId: userId,
      fileId: attachment.fileId,
    ));
    result.fold(
      (failure) => emit(state.copyWith(error: failure.message)),
      (_) => emit(
        state.copyWith(
          attachments: state.attachments
              .where((a) => a.fileId != attachment.fileId)
              .toList(),
        ),
      ),
    );
  }

  Future<bool> send(String text) async {
    final userId = _userId;
    final content = text.trim();
    if (userId == null || content.isEmpty || state.busy) return false;
    emit(state.copyWith(sending: true, clearError: true));
    final result = await _sendMessage(
      AiSendRequest(
        userId: userId,
        assistantType: _assistantType,
        message: content,
        conversation: state.conversation,
        taskId: _taskId,
        attachmentFileIds: state.attachments.map((a) => a.fileId).toList(),
      ),
    );
    return result.fold(
      (failure) {
        emit(state.copyWith(sending: false, error: failure.message));
        return false;
      },
      (sent) {
        emit(
          state.copyWith(
            sending: false,
            conversation: sent.conversation,
            messages: [
              ...state.messages,
              sent.userMessage,
              sent.assistantMessage,
            ],
            attachments: const [],
          ),
        );
        return true;
      },
    );
  }

  Future<void> generateFile({
    required String content,
    required AiFileFormat format,
  }) async {
    final userId = _userId;
    final conversation = state.conversation;
    if (userId == null ||
        conversation == null ||
        content.trim().isEmpty ||
        state.busy) {
      return;
    }
    final stamp = DateTime.now().toUtc();
    final name =
        'aden_${_assistantType.value}_${stamp.year}${_pad(stamp.month)}${_pad(stamp.day)}_${_pad(stamp.hour)}${_pad(stamp.minute)}.${format.extension}';
    emit(
      state.copyWith(
        generatingFile: true,
        clearError: true,
        clearGeneratedFile: true,
      ),
    );
    final result = await _generateFile(
      AiGenerateFileRequest(
        userId: userId,
        conversationId: conversation.id,
        fileName: name,
        format: format,
        content: content,
      ),
    );
    result.fold(
      (failure) =>
          emit(state.copyWith(generatingFile: false, error: failure.message)),
      (file) =>
          emit(state.copyWith(generatingFile: false, lastGeneratedFile: file)),
    );
  }

  void startNewConversation() {
    if (state.busy) return;
    _discardAttachments(state.attachments);
    _taskId = null;
    _taskTitle = null;
    emit(const AiChatState());
  }

  void clearError() => emit(state.copyWith(clearError: true));
  void clearGeneratedFile() => emit(state.copyWith(clearGeneratedFile: true));

  void _discardAttachments(List<AiAttachment> attachments) {
    final userId = _userId;
    if (userId == null) return;
    for (final attachment in attachments) {
      unawaited(
        _deleteAttachment((
          userId: userId,
          fileId: attachment.fileId,
        )).then<void>((_) {}, onError: (_) {}),
      );
    }
  }

  @override
  Future<void> close() async {
    if (!state.sending && !state.uploadingAttachment) {
      final userId = _userId;
      if (userId != null) {
        for (final attachment in state.attachments) {
          try {
            await _deleteAttachment((
              userId: userId,
              fileId: attachment.fileId,
            ));
          } catch (_) {
            // Best effort cleanup of unsaved uploads.
          }
        }
      }
    }
    return super.close();
  }

  String _pad(int value) => value.toString().padLeft(2, '0');
}
