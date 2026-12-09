import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/appwrite/appwrite_service.dart';
import '../../../../core/utils/app_utils.dart';
import '../../../../core/widgets/app_avatar.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../auth/presentation/cubit/auth_state.dart';
import '../cubit/conversations_cubit.dart';

class ConversationsPage extends StatelessWidget {
  const ConversationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<ConversationsCubit>(),
      child: const _ConversationsView(),
    );
  }
}

class _ConversationsView extends StatefulWidget {
  const _ConversationsView();

  @override
  State<_ConversationsView> createState() => _ConversationsViewState();
}

class _ConversationsViewState extends State<_ConversationsView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthCubit>().state;
      if (auth is AuthAuthenticated) {
        context.read<ConversationsCubit>().load(auth.user.userId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = context.select<AuthCubit, AppUser?>((cubit) {
      final state = cubit.state;
      return state is AuthAuthenticated ? state.user : null;
    });

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('messages'))),
      body: BlocBuilder<ConversationsCubit, ConversationsState>(
        builder: (context, state) {
          if (state.loading && state.conversations.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.error != null && state.conversations.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      state.error!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.error),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextButton(
                      onPressed: () {
                        if (user != null) {
                          context
                              .read<ConversationsCubit>()
                              .load(user.userId);
                        }
                      },
                      child: Text(context.tr('retry')),
                    ),
                  ],
                ),
              ),
            );
          }
          if (state.conversations.isEmpty) {
            return AppEmptyState(
              title: context.tr('noMessages'),
              subtitle: context.tr('emptyState'),
              icon: Icons.chat_bubble_outline_rounded,
            );
          }
          return RefreshIndicator(
            onRefresh: () => context.read<ConversationsCubit>().refresh(),
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 900),
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                  itemCount: state.conversations.length,
                  separatorBuilder: (_, __) => const Divider(
                    height: 1,
                    indent: 72,
                    color: AppColors.border,
                  ),
                  itemBuilder: (context, index) {
                    final conversation = state.conversations[index];
                    final avatarId = conversation.counterpartAvatarFileId;
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.xs,
                      ),
                      leading: AppAvatar(
                        name: conversation.counterpartName ?? '',
                        imageUrl: avatarId == null
                            ? null
                            : sl<AppwriteService>().filePreviewUrl(avatarId),
                        size: 48,
                      ),
                      title: Text(
                        conversation.counterpartName ?? context.tr('messages'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        conversation.lastMessagePreview ??
                            conversation.taskTitle ??
                            context.tr('startChat'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: conversation.lastMessageAt == null
                          ? null
                          : Text(
                              AppUtils.relativeTime(conversation.lastMessageAt),
                              style: const TextStyle(
                                  fontSize: 12, color: AppColors.textSecondary),
                            ),
                      onTap: () => context.push(
                        '/app/chat/${conversation.id}',
                        extra: conversation,
                      ),
                    );
                  },
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
