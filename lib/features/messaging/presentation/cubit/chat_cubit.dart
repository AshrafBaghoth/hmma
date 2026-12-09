import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/conversation.dart';
import '../../domain/entities/message.dart';
import '../../domain/repositories/messaging_repository.dart';
import '../../domain/usecases/messaging_usecases.dart';

class ChatState extends Equatable {
  const ChatState({
    this.loading = false,
    this.sending = false,
    this.messages = const [],
    this.error,
  });

  final bool loading;
  final bool sending;
  final List<Message> messages;
  final String? error;

  ChatState copyWith({
    bool? loading,
    bool? sending,
    List<Message>? messages,
    String? error,
    bool clearError = false,
  }) {
    return ChatState(
      loading: loading ?? this.loading,
      sending: sending ?? this.sending,
      messages: messages ?? this.messages,
      error: clearError ? null : (error ?? this.error),
    );
  }

  @override
  List<Object?> get props => [loading, sending, messages, error];
}

class ChatCubit extends Cubit<ChatState> {
  ChatCubit({
    required GetMessagesUseCase getMessages,
    required SendMessageUseCase sendMessage,
    required MarkReadUseCase markRead,
    required WatchMessagesUseCase watchMessages,
  })  : _getMessages = getMessages,
        _sendMessage = sendMessage,
        _markRead = markRead,
        _watchMessages = watchMessages,
        super(const ChatState());

  final GetMessagesUseCase _getMessages;
  final SendMessageUseCase _sendMessage;
  final MarkReadUseCase _markRead;
  final WatchMessagesUseCase _watchMessages;

  MessageStream? _stream;
  StreamSubscription<Message>? _subscription;
  Conversation? _conversation;
  String? _currentUserId;

  String get currentUserId => _currentUserId ?? '';

  Future<void> initialise({
    required Conversation conversation,
    required String currentUserId,
  }) async {
    _conversation = conversation;
    _currentUserId = currentUserId;
    emit(state.copyWith(loading: true, clearError: true));
    final result = await _getMessages(conversation.id);
    result.fold(
      (failure) => emit(state.copyWith(loading: false, error: failure.message)),
      (messages) => emit(state.copyWith(loading: false, messages: messages)),
    );
    await _markRead(
      MarkReadParams(conversationId: conversation.id, userId: currentUserId),
    );
    _startWatching(conversation.id);
  }

  void _startWatching(String conversationId) {
    try {
      _stream = _watchMessages(conversationId);
      _subscription = _stream!.stream.listen((message) {
        if (isClosed) return;
        if (state.messages.any((m) => m.id == message.id)) return;
        emit(state.copyWith(messages: [...state.messages, message]));
        final userId = _currentUserId;
        if (userId != null) {
          _markRead(
            MarkReadParams(conversationId: conversationId, userId: userId),
          );
        }
      });
    } catch (_) {
      // Realtime is best-effort; sending still works without it.
    }
  }

  Future<void> send(String content) async {
    final conversation = _conversation;
    final userId = _currentUserId;
    final text = content.trim();
    if (conversation == null || userId == null || text.isEmpty) return;
    if (state.sending) return;
    emit(state.copyWith(sending: true, clearError: true));
    final result = await _sendMessage(
      SendMessageParams(
        conversationId: conversation.id,
        senderUserId: userId,
        otherUserId: conversation.counterpartId(userId),
        content: text,
      ),
    );
    result.fold(
      (failure) => emit(state.copyWith(sending: false, error: failure.message)),
      (message) {
        final exists = state.messages.any((m) => m.id == message.id);
        emit(state.copyWith(
          sending: false,
          messages: exists ? state.messages : [...state.messages, message],
        ));
      },
    );
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    _stream?.close();
    return super.close();
  }
}
