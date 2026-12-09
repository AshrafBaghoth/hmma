import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/utils/app_utils.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_confirmation_dialog.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../auth/presentation/cubit/auth_state.dart';
import '../../domain/entities/ai_entities.dart';
import '../cubit/ai_home_cubit.dart';

class AiHomePage extends StatelessWidget {
  const AiHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<AiHomeCubit>(),
      child: const _AiHomeView(),
    );
  }
}

class _AiHomeView extends StatefulWidget {
  const _AiHomeView();

  @override
  State<_AiHomeView> createState() => _AiHomeViewState();
}

class _AiHomeViewState extends State<_AiHomeView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthCubit>().state;
      if (auth is AuthAuthenticated) {
        context.read<AiHomeCubit>().load(auth.user.userId);
      }
    });
  }

  Future<void> _open(AssistantType type, {AiConversation? conversation}) async {
    final taskId = conversation?.taskId;
    final uri = Uri(
      path: '/app/ai/chat',
      queryParameters: {
        'assistant': type.value,
        if (taskId != null) 'taskId': taskId,
      },
    );
    await context.push(uri.toString(), extra: conversation);
    if (mounted) await context.read<AiHomeCubit>().refresh();
  }

  Future<void> _download(AiGeneratedFile file) async {
    final bytes = await context.read<AiHomeCubit>().download(file);
    if (bytes == null || !mounted) return;
    try {
      await FilePicker.saveFile(
        fileName: file.fileName,
        bytes: bytes,
        mimeType: _mimeTypeFor(file.fileName),
        dialogTitle: context.tr('download'),
      );
    } catch (_) {
      if (mounted) {
        showAppSnackBar(context, context.tr('error'), error: true);
      }
    }
  }

  Future<void> _deleteFile(AiGeneratedFile file) async {
    final ok = await showAppConfirmationDialog(
      context,
      title: context.tr('delete'),
      message: context.tr('deleteConfirm'),
      confirmLabel: context.tr('delete'),
      cancelLabel: context.tr('cancel'),
      destructive: true,
    );
    if (!ok || !mounted) return;
    await context.read<AiHomeCubit>().deleteFile(file);
    if (mounted) showAppSnackBar(context, context.tr('fileDeleted'));
  }

  String _mimeTypeFor(String fileName) {
    final extension = fileName.split('.').last.toLowerCase();
    return switch (extension) {
      'csv' => 'text/csv',
      'json' => 'application/json',
      'md' => 'text/markdown',
      'txt' => 'text/plain',
      _ => 'application/octet-stream',
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('aiAssistant'))),
      body: BlocListener<AiHomeCubit, AiHomeState>(
        listenWhen: (_, current) => current.error != null,
        listener: (context, state) {
          if (state.error != null) {
            showAppSnackBar(context, context.tr(state.error!), error: true);
            context.read<AiHomeCubit>().clearError();
          }
        },
        child: RefreshIndicator(
          onRefresh: () => context.read<AiHomeCubit>().refresh(),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final isDesktop = width >= 1200;
              final isTablet = width >= 768 && width < 1200;
              final horizontal = isDesktop ? AppSpacing.xl : AppSpacing.md;
              final crossAxisCount = isDesktop ? 3 : (isTablet ? 3 : 2);
              return ListView(
            padding: EdgeInsets.fromLTRB(horizontal, AppSpacing.md, horizontal, AppSpacing.xl),
            children: [
              Container(
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: AppRadius.card,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.auto_awesome,
                      color: AppColors.white,
                      size: 28,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      context.tr('aiWelcome'),
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: AppColors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      context.tr('aiSubtitle'),
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.white.withValues(alpha: 0.9),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              SectionHeader(title: context.tr('newChat')),
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: crossAxisCount,
                mainAxisSpacing: AppSpacing.ms,
                crossAxisSpacing: AppSpacing.ms,
                childAspectRatio: isDesktop ? 1.2 : 0.95,
                children: [
                  for (final type in AssistantType.values)
                    AppCard(
                      onTap: () => _open(type),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            _iconFor(type),
                            color: AppColors.primary,
                            size: 28,
                          ),
                          const Spacer(),
                          Text(
                            context.tr(type.labelKey),
                            style: Theme.of(context).textTheme.titleSmall
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            context.tr(type.descriptionKey),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              BlocBuilder<AiHomeCubit, AiHomeState>(
                builder: (context, state) {
                  if (state.conversations.isEmpty) {
                    return const SizedBox.shrink();
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SectionHeader(title: context.tr('recentChats')),
                      for (final conversation in state.conversations) ...[
                        AppCard(
                          onTap: () => _open(
                            conversation.assistantType,
                            conversation: conversation,
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.chat_outlined,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: AppSpacing.ms),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      conversation.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(
                                        context,
                                      ).textTheme.titleSmall,
                                    ),
                                    Text(
                                      '${context.tr(conversation.assistantType.labelKey)} · ${AppUtils.relativeTime(conversation.updatedAt ?? conversation.createdAt)}',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            color: AppColors.textSecondary,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                onPressed: () async {
                                  final ok = await showAppConfirmationDialog(
                                    context,
                                    title: context.tr('delete'),
                                    message: context.tr('deleteConfirm'),
                                    confirmLabel: context.tr('delete'),
                                    cancelLabel: context.tr('cancel'),
                                    destructive: true,
                                  );
                                  if (ok && context.mounted) {
                                    await context.read<AiHomeCubit>().delete(
                                      conversation.id,
                                    );
                                  }
                                },
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                      ],
                    ],
                  );
                },
              ),
              const SizedBox(height: AppSpacing.lg),
              BlocBuilder<AiHomeCubit, AiHomeState>(
                builder: (context, state) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SectionHeader(title: context.tr('generatedFiles')),
                      if (state.generatedFiles.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.md,
                          ),
                          child: Text(
                            context.tr('noGeneratedFiles'),
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: AppColors.textSecondary),
                          ),
                        ),
                      for (final file in state.generatedFiles) ...[
                        AppCard(
                          child: Row(
                            children: [
                              const Icon(
                                Icons.description_outlined,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: AppSpacing.ms),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      file.fileName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(
                                        context,
                                      ).textTheme.titleSmall,
                                    ),
                                    Text(
                                      AppUtils.relativeTime(
                                        file.createdAt ?? DateTime.now(),
                                      ),
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            color: AppColors.textSecondary,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                onPressed: () => _download(file),
                                icon: const Icon(Icons.download_outlined),
                                tooltip: context.tr('download'),
                              ),
                              IconButton(
                                onPressed: () => _deleteFile(file),
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  color: AppColors.textSecondary,
                                ),
                                tooltip: context.tr('delete'),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                      ],
                    ],
                  );
                },
              ),
            ],
              );
            },
          ),
        ),
      ),
    );
  }

  IconData _iconFor(AssistantType type) => switch (type) {
    AssistantType.dataEntry => Icons.table_chart_outlined,
    AssistantType.brandIdentity => Icons.palette_outlined,
    AssistantType.contentWriting => Icons.edit_note_rounded,
    AssistantType.marketing => Icons.campaign_outlined,
    AssistantType.programming => Icons.code_rounded,
    AssistantType.general => Icons.lightbulb_outline_rounded,
  };
}
