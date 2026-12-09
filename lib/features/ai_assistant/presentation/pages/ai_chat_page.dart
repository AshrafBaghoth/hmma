import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../auth/presentation/cubit/auth_state.dart';
import '../../domain/entities/ai_entities.dart';
import '../cubit/ai_chat_cubit.dart';

class AiChatPage extends StatelessWidget {
  const AiChatPage({
    super.key,
    required this.assistantType,
    this.conversation,
    this.taskId,
    this.taskTitle,
  });

  final AssistantType assistantType;
  final AiConversation? conversation;
  final String? taskId;
  final String? taskTitle;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<AiChatCubit>(),
      child: _AiChatView(
        assistantType: assistantType,
        conversation: conversation,
        taskId: taskId,
        taskTitle: taskTitle,
      ),
    );
  }
}

class _AiChatView extends StatefulWidget {
  const _AiChatView({
    required this.assistantType,
    this.conversation,
    this.taskId,
    this.taskTitle,
  });

  final AssistantType assistantType;
  final AiConversation? conversation;
  final String? taskId;
  final String? taskTitle;

  @override
  State<_AiChatView> createState() => _AiChatViewState();
}

class _AiChatViewState extends State<_AiChatView> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthCubit>().state;
      if (auth is AuthAuthenticated) {
        context.read<AiChatCubit>().initialise(
          userId: auth.user.userId,
          assistantType: widget.assistantType,
          conversation: widget.conversation,
          taskId: widget.taskId,
          taskTitle: widget.taskTitle,
        );
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _pickAttachment() async {
    try {
      final files = await FilePicker.pickFiles();
      if (files.isEmpty || !mounted) return;
      final file = files.first;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      await context.read<AiChatCubit>().uploadAttachment(
        bytes,
        fileName: file.name,
      );
    } catch (_) {
      if (mounted) {
        showAppSnackBar(context, context.tr('error'), error: true);
      }
    }
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    final sent = await context.read<AiChatCubit>().send(text);
    if (sent && mounted) _controller.clear();
  }

  void _startNewChat() {
    _controller.clear();
    context.read<AiChatCubit>().startNewConversation();
  }

  Future<void> _saveMessageAsFile(String content) async {
    final format = await showModalBottomSheet<AiFileFormat>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  sheetContext.tr('saveAsFile'),
                  style: Theme.of(sheetContext).textTheme.titleMedium,
                ),
              ),
            ),
            for (final option in _formatsFor(widget.assistantType))
              ListTile(
                leading: Icon(_iconFor(option)),
                title: Text(sheetContext.tr(option.labelKey)),
                onTap: () => Navigator.of(sheetContext).pop(option),
              ),
            const SizedBox(height: AppSpacing.sm),
          ],
        ),
      ),
    );
    if (format == null || !mounted) return;
    await context.read<AiChatCubit>().generateFile(
      content: content,
      format: format,
    );
  }

  @override
  Widget build(BuildContext context) {
    final assistant = widget.assistantType;
    final suggestions = _suggestionsFor(assistant, context);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Icon(Icons.auto_awesome, color: AppColors.primary, size: 20),
            const SizedBox(width: AppSpacing.sm),
            Flexible(
              child: Text(
                context.tr(assistant.labelKey),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: _startNewChat,
            icon: const Icon(Icons.add_comment_outlined),
            tooltip: context.tr('startNewChat'),
          ),
        ],
      ),
      body: BlocListener<AiChatCubit, AiChatState>(
        listenWhen: (previous, current) =>
            current.error != null || current.lastGeneratedFile != null,
        listener: (context, state) {
          if (state.error != null) {
            showAppSnackBar(context, context.tr(state.error!), error: true);
            context.read<AiChatCubit>().clearError();
          }
          if (state.lastGeneratedFile != null) {
            showAppSnackBar(context, context.tr('fileSaved'));
            context.read<AiChatCubit>().clearGeneratedFile();
          }
        },
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 980),
            child: Column(
              children: [
            BlocSelector<AiChatCubit, AiChatState, (String?, String?)>(
              selector: (state) => (state.taskId, state.taskTitle),
              builder: (context, task) {
                if (task.$1 == null) return const SizedBox.shrink();
                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  color: AppColors.primarySoft,
                  child: Row(
                    children: [
                      const Icon(
                        Icons.assignment_outlined,
                        size: 18,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              task.$2 ?? context.tr('linkedTask'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.labelLarge
                                  ?.copyWith(color: AppColors.primary),
                            ),
                            Text(
                              context.tr('taskContextHint'),
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: _startNewChat,
                        icon: const Icon(Icons.close_rounded, size: 18),
                        tooltip: context.tr('removeContext'),
                      ),
                    ],
                  ),
                );
              },
            ),
            Expanded(
              child: BlocBuilder<AiChatCubit, AiChatState>(
                builder: (context, state) {
                  if (state.loading && state.messages.isEmpty) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (state.messages.isEmpty && !state.sending) {
                    return ListView(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      children: [
                        const SizedBox(height: 48),
                        const Icon(
                          Icons.auto_awesome,
                          color: AppColors.primary,
                          size: 48,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          context.tr(assistant.descriptionKey),
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: AppColors.textSecondary),
                        ),
                        const SizedBox(height: AppSpacing.xl),
                        for (final suggestion in suggestions)
                          Padding(
                            padding: const EdgeInsets.only(
                              bottom: AppSpacing.sm,
                            ),
                            child: OutlinedButton(
                              onPressed: state.busy
                                  ? null
                                  : () {
                                      _controller.text = suggestion;
                                      _send();
                                    },
                              child: Text(
                                suggestion,
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          context.tr('aiUsageHint'),
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: AppColors.textSecondary),
                        ),
                      ],
                    );
                  }
                  return ListView.builder(
                    controller: _scrollController,
                    reverse: true,
                    padding: const EdgeInsets.all(AppSpacing.md),
                    itemCount: state.messages.length + (state.sending ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (state.sending && index == 0) {
                        return const _ThinkingBubble();
                      }
                      final offset = state.sending ? 1 : 0;
                      final message =
                          state.messages[state.messages.length -
                              1 -
                              (index - offset)];
                      return _AiMessageBubble(
                        message: message,
                        onSaveFile:
                            message.role == AiRole.assistant &&
                                state.conversation != null
                            ? () => _saveMessageAsFile(message.content)
                            : null,
                      );
                    },
                  );
                },
              ),
            ),
            BlocSelector<AiChatCubit, AiChatState, (List<AiAttachment>, bool)>(
              selector: (state) =>
                  (state.attachments, state.uploadingAttachment),
              builder: (context, data) {
                final attachments = data.$1;
                final uploading = data.$2;
                if (attachments.isEmpty && !uploading) {
                  return const SizedBox.shrink();
                }
                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  color: AppColors.surfaceMuted,
                  child: Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    children: [
                      if (uploading)
                        const Padding(
                          padding: EdgeInsets.all(4),
                          child: SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ),
                      for (final attachment in attachments)
                        Chip(
                          label: Text(
                            attachment.name,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onDeleted: () => context
                              .read<AiChatCubit>()
                              .removeAttachment(attachment),
                        ),
                    ],
                  ),
                );
              },
            ),
            SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.sm,
                  AppSpacing.sm,
                  AppSpacing.sm,
                  AppSpacing.sm,
                ),
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  border: Border(top: BorderSide(color: AppColors.border)),
                ),
                child: BlocSelector<AiChatCubit, AiChatState, bool>(
                  selector: (state) => state.busy,
                  builder: (context, busy) => Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      IconButton(
                        onPressed: busy ? null : _pickAttachment,
                        icon: const Icon(Icons.attach_file_rounded),
                        tooltip: context.tr('attachFile'),
                      ),
                      Expanded(
                        child: TextField(
                          controller: _controller,
                          minLines: 1,
                          maxLines: 5,
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => _send(),
                          decoration: InputDecoration(
                            hintText: context.tr('askAnything'),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      IconButton.filled(
                        onPressed: busy ? null : _send,
                        icon: const Icon(Icons.send_rounded),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
          ),
        ),
      ),
    );
  }

  List<String> _suggestionsFor(AssistantType type, BuildContext context) {
    return switch (type) {
      AssistantType.dataEntry => [
        context.tr('dataEntrySuggestion1'),
        context.tr('dataEntrySuggestion2'),
      ],
      AssistantType.brandIdentity => [
        context.tr('brandSuggestion1'),
        context.tr('brandSuggestion2'),
      ],
      AssistantType.contentWriting => [
        context.tr('writingSuggestion1'),
        context.tr('writingSuggestion2'),
      ],
      AssistantType.marketing => [
        context.tr('marketingSuggestion1'),
        context.tr('marketingSuggestion2'),
      ],
      AssistantType.programming => [
        context.tr('programmingSuggestion1'),
        context.tr('programmingSuggestion2'),
      ],
      AssistantType.general => [
        context.tr('generalSuggestion1'),
        context.tr('generalSuggestion2'),
      ],
    };
  }

  List<AiFileFormat> _formatsFor(AssistantType type) {
    return switch (type) {
      AssistantType.dataEntry => const [
        AiFileFormat.csv,
        AiFileFormat.json,
        AiFileFormat.text,
      ],
      AssistantType.brandIdentity => const [
        AiFileFormat.markdown,
        AiFileFormat.text,
      ],
      AssistantType.contentWriting => const [
        AiFileFormat.markdown,
        AiFileFormat.text,
      ],
      AssistantType.marketing => const [
        AiFileFormat.markdown,
        AiFileFormat.csv,
      ],
      AssistantType.programming => const [
        AiFileFormat.text,
        AiFileFormat.markdown,
        AiFileFormat.json,
      ],
      AssistantType.general => const [
        AiFileFormat.markdown,
        AiFileFormat.text,
        AiFileFormat.csv,
      ],
    };
  }

  IconData _iconFor(AiFileFormat format) {
    return switch (format) {
      AiFileFormat.csv => Icons.table_chart_outlined,
      AiFileFormat.text => Icons.description_outlined,
      AiFileFormat.markdown => Icons.article_outlined,
      AiFileFormat.json => Icons.data_object_rounded,
    };
  }
}

class _AiMessageBubble extends StatelessWidget {
  const _AiMessageBubble({required this.message, this.onSaveFile});
  final AiMessage message;
  final VoidCallback? onSaveFile;

  void _copy(BuildContext context) {
    Clipboard.setData(ClipboardData(text: message.content));
    showAppSnackBar(context, context.tr('copied'));
  }

  @override
  Widget build(BuildContext context) {
    final isUser = message.role == AiRole.user;
    return Align(
      alignment: isUser
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: Container(
        margin: const EdgeInsets.only(bottom: AppSpacing.ms),
        padding: const EdgeInsets.all(AppSpacing.ms),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.82,
        ),
        decoration: BoxDecoration(
          color: isUser ? AppColors.primary : AppColors.surfaceMuted,
          borderRadius: AppRadius.card,
          border: isUser ? null : Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isUser)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.auto_awesome,
                      size: 14,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      context.tr('aiAssistant'),
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            SelectableText(
              message.content,
              style: TextStyle(
                color: isUser ? AppColors.white : AppColors.textPrimary,
                height: 1.45,
              ),
            ),
            if (message.attachmentFileIds.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xs),
                child: Text(
                  '${message.attachmentFileIds.length} ${context.tr('attachFile')}',
                  style: TextStyle(
                    fontSize: 11,
                    color: isUser
                        ? AppColors.white.withValues(alpha: 0.7)
                        : AppColors.textSecondary,
                  ),
                ),
              ),
            if (!isUser)
              Wrap(
                alignment: WrapAlignment.end,
                children: [
                  TextButton.icon(
                    onPressed: () => _copy(context),
                    icon: const Icon(Icons.copy_rounded, size: 14),
                    label: Text(context.tr('copy')),
                  ),
                  if (onSaveFile != null)
                    TextButton.icon(
                      onPressed: onSaveFile,
                      icon: const Icon(Icons.save_alt_rounded, size: 14),
                      label: Text(context.tr('saveAsFile')),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _ThinkingBubble extends StatelessWidget {
  const _ThinkingBubble();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Container(
        margin: const EdgeInsets.only(bottom: AppSpacing.ms),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.ms,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: AppColors.surfaceMuted,
          borderRadius: AppRadius.card,
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              height: 14,
              width: 14,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(context.tr('assistantThinking')),
          ],
        ),
      ),
    );
  }
}
