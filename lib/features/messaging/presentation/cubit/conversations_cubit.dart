import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/conversation.dart';
import '../../domain/usecases/messaging_usecases.dart';

class ConversationsState extends Equatable {
  const ConversationsState({
    this.loading = false,
    this.conversations = const [],
    this.error,
  });

  final bool loading;
  final List<Conversation> conversations;
  final String? error;

  ConversationsState copyWith({
    bool? loading,
    List<Conversation>? conversations,
    String? error,
    bool clearError = false,
  }) {
    return ConversationsState(
      loading: loading ?? this.loading,
      conversations: conversations ?? this.conversations,
      error: clearError ? null : (error ?? this.error),
    );
  }

  @override
  List<Object?> get props => [loading, conversations, error];
}

class ConversationsCubit extends Cubit<ConversationsState> {
  ConversationsCubit({required GetConversationsUseCase getConversations})
      : _getConversations = getConversations,
        super(const ConversationsState());

  final GetConversationsUseCase _getConversations;
  String? _userId;

  Future<void> load(String userId) async {
    _userId = userId;
    emit(state.copyWith(loading: true, clearError: true));
    final result = await _getConversations(userId);
    result.fold(
      (failure) => emit(state.copyWith(loading: false, error: failure.message)),
      (conversations) =>
          emit(state.copyWith(loading: false, conversations: conversations)),
    );
  }

  Future<void> refresh() async {
    final id = _userId;
    if (id == null) return;
    await load(id);
  }
}
