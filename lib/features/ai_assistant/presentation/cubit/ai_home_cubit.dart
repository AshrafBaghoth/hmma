import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/ai_entities.dart';
import '../../domain/usecases/ai_usecases.dart';

class AiHomeState extends Equatable {
  const AiHomeState({
    this.loading = false,
    this.conversations = const [],
    this.generatedFiles = const [],
    this.error,
  });

  final bool loading;
  final List<AiConversation> conversations;
  final List<AiGeneratedFile> generatedFiles;
  final String? error;

  AiHomeState copyWith({
    bool? loading,
    List<AiConversation>? conversations,
    List<AiGeneratedFile>? generatedFiles,
    String? error,
    bool clearError = false,
  }) {
    return AiHomeState(
      loading: loading ?? this.loading,
      conversations: conversations ?? this.conversations,
      generatedFiles: generatedFiles ?? this.generatedFiles,
      error: clearError ? null : (error ?? this.error),
    );
  }

  @override
  List<Object?> get props => [loading, conversations, generatedFiles, error];
}

class AiHomeCubit extends Cubit<AiHomeState> {
  AiHomeCubit({
    required GetAiConversationsUseCase getConversations,
    required DeleteAiConversationUseCase deleteConversation,
    required GetAiFilesUseCase getFiles,
    required DownloadAiFileUseCase downloadFile,
    required DeleteAiGeneratedFileUseCase deleteFile,
  }) : _getConversations = getConversations,
       _deleteConversation = deleteConversation,
       _getFiles = getFiles,
       _downloadFile = downloadFile,
       _deleteFile = deleteFile,
       super(const AiHomeState());

  final GetAiConversationsUseCase _getConversations;
  final DeleteAiConversationUseCase _deleteConversation;
  final GetAiFilesUseCase _getFiles;
  final DownloadAiFileUseCase _downloadFile;
  final DeleteAiGeneratedFileUseCase _deleteFile;

  String? _userId;

  Future<void> load(String userId) async {
    _userId = userId;
    emit(state.copyWith(loading: true, clearError: true));
    final conversations = await _getConversations(userId);
    final files = await _getFiles(userId);
    conversations.fold(
      (failure) => emit(state.copyWith(loading: false, error: failure.message)),
      (items) => files.fold(
        (failure) => emit(
          state.copyWith(
            loading: false,
            conversations: items,
            error: failure.message,
          ),
        ),
        (generated) => emit(
          state.copyWith(
            loading: false,
            conversations: items,
            generatedFiles: generated,
          ),
        ),
      ),
    );
  }

  Future<void> refresh() async {
    final id = _userId;
    if (id == null) return;
    await load(id);
  }

  void clearError() => emit(state.copyWith(clearError: true));

  Future<void> delete(String conversationId) async {
    final result = await _deleteConversation(conversationId);
    result.fold(
      (failure) => emit(state.copyWith(error: failure.message)),
      (_) => emit(
        state.copyWith(
          conversations: state.conversations
              .where((c) => c.id != conversationId)
              .toList(),
          generatedFiles: state.generatedFiles
              .where((f) => f.conversationId != conversationId)
              .toList(),
        ),
      ),
    );
  }

  Future<Uint8List?> download(AiGeneratedFile file) async {
    final result = await _downloadFile(file.fileId);
    return result.fold((failure) {
      emit(state.copyWith(error: failure.message));
      return null;
    }, (bytes) => bytes);
  }

  Future<void> deleteFile(AiGeneratedFile file) async {
    final userId = _userId;
    if (userId == null) return;
    final result = await _deleteFile((
      userId: userId,
      rowId: file.id,
      fileId: file.fileId,
    ));
    result.fold(
      (failure) => emit(state.copyWith(error: failure.message)),
      (_) => emit(
        state.copyWith(
          generatedFiles: state.generatedFiles
              .where((f) => f.id != file.id)
              .toList(),
        ),
      ),
    );
  }
}
