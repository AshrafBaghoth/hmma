import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/appwrite/appwrite_service.dart';
import '../../../../core/utils/app_utils.dart';
import '../../../../core/widgets/app_avatar.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../auth/presentation/cubit/auth_state.dart';
import '../../domain/entities/conversation.dart';
import '../../domain/entities/message.dart';
import '../cubit/chat_cubit.dart';

class ChatPage extends StatelessWidget {
  const ChatPage({super.key, required this.conversationId, this.conversation});

  final String conversationId;
  final Conversation? conversation;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<ChatCubit>(),
      child: _ChatView(
        conversationId: conversationId,
        conversation: conversation,
      ),
    );
  }
}

class _ChatView extends StatefulWidget {
  const _ChatView({required this.conversationId, this.conversation});
  final String conversationId;
  final Conversation? conversation;

  @override
  State<_ChatView> createState() => _ChatViewState();
}

class _ChatViewState extends State<_ChatView> {
  final _controller = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final conversation = widget.conversation;
      final auth = context.read<AuthCubit>().state;
      if (conversation != null && auth is AuthAuthenticated) {
        context.read<ChatCubit>().initialise(
              conversation: conversation,
              currentUserId: auth.user.userId,
            );
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _send() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    _controller.clear();
    context.read<ChatCubit>().send(text);
  }

  Future<void> _openFile(String fileId) async {
    final uri = Uri.parse(sl<AppwriteService>().fileViewUrl(fileId));
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final conversation = widget.conversation;
    final currentUserId = context.select<AuthCubit, String?>((cubit) {
      final state = cubit.state;
      return state is AuthAuthenticated ? state.user.userId : null;
    });

    if (conversation == null) {
      return Scaffold(
        appBar: AppBar(title: Text(context.tr('messages'))),
        body: AppEmptyState(
          title: context.tr('noMessages'),
          subtitle: context.tr('emptyState'),
          icon: Icons.chat_bubble_outline_rounded,
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            AppAvatar(
              name: conversation.counterpartName ?? '',
              imageUrl: conversation.counterpartAvatarFileId == null
                  ? null
                  : sl<AppwriteService>()
                      .filePreviewUrl(conversation.counterpartAvatarFileId!),
              size: 36,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    conversation.counterpartName ?? context.tr('messages'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  if (conversation.taskTitle != null)
                    Text(
                      conversation.taskTitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: AppColors.textSecondary),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 980),
          child: Column(
            children: [
              Expanded(
                child: BlocConsumer<ChatCubit, ChatState>(
                  listenWhen: (_, current) => current.error != null,
                  listener: (context, state) {
                    if (state.error != null) {
                      showAppSnackBar(context, state.error!, error: true);
                    }
                  },
                  builder: (context, state) {
                    if (state.loading && state.messages.isEmpty) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (state.messages.isEmpty) {
                      return AppEmptyState(
                        title: context.tr('startChat'),
                        subtitle: context.tr('typeMessage'),
                        icon: Icons.forum_outlined,
                      );
                    }
                    return ListView.builder(
                      reverse: true,
                      padding: const EdgeInsets.all(AppSpacing.md),
                      itemCount: state.messages.length,
                      itemBuilder: (context, index) {
                        final message =
                            state.messages[state.messages.length - 1 - index];
                        final isMine = message.senderUserId == currentUserId;
                        return _MessageBubble(
                          message: message,
                          isMine: isMine,
                          onOpenFile: _openFile,
                        );
                      },
                    );
                  },
                ),
              ),
              SafeArea(
                top: false,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.sm,
                    AppSpacing.md,
                    AppSpacing.sm,
                  ),
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    border: Border(top: BorderSide(color: AppColors.border)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _controller,
                          minLines: 1,
                          maxLines: 4,
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => _send(),
                          decoration: InputDecoration(
                            hintText: context.tr('typeMessage'),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      BlocSelector<ChatCubit, ChatState, bool>(
                        selector: (state) => state.sending,
                        builder: (context, sending) => IconButton.filled(
                          onPressed: sending ? null : _send,
                          icon: sending
                              ? const SizedBox(
                                  height: 18,
                                  width: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.white,
                                  ),
                                )
                              : const Icon(Icons.send_rounded),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.message,
    required this.isMine,
    required this.onOpenFile,
  });

  final Message message;
  final bool isMine;
  final ValueChanged<String> onOpenFile;

  @override
  Widget build(BuildContext context) {
    final bubbleColor = isMine ? AppColors.primary : AppColors.surfaceMuted;
    final textColor = isMine ? AppColors.white : AppColors.textPrimary;

    return Align(
      alignment: isMine ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
      child: Container(
        margin: const EdgeInsets.only(bottom: AppSpacing.sm),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.ms,
          vertical: AppSpacing.sm,
        ),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        decoration: BoxDecoration(
          color: bubbleColor,
          borderRadius: AppRadius.card,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (message.messageType == MessageType.file &&
                message.attachmentFileId != null)
              InkWell(
                onTap: () => onOpenFile(message.attachmentFileId!),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.attach_file_rounded, size: 18, color: textColor),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        message.content,
                        style: TextStyle(
                          color: textColor,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else
              Text(
                message.content,
                style: TextStyle(color: textColor, height: 1.35),
              ),
            const SizedBox(height: 2),
            Text(
              AppUtils.relativeTime(message.createdAt),
              style: TextStyle(
                color: textColor.withValues(alpha: 0.7),
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
