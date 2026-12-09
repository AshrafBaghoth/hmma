import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/config/app_categories.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/appwrite/appwrite_service.dart';
import '../../../../core/utils/app_utils.dart';
import '../../../../core/widgets/app_avatar.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_confirmation_dialog.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../auth/presentation/cubit/auth_state.dart';
import '../../../deliveries/domain/entities/delivery.dart';
import '../../../deliveries/presentation/cubit/delivery_cubit.dart';
import '../../../messaging/domain/usecases/messaging_usecases.dart';
import '../../../proposals/presentation/cubit/task_proposals_cubit.dart';
import '../../domain/entities/task_item.dart';
import '../cubit/task_details_cubit.dart';

class TaskDetailsPage extends StatelessWidget {
  const TaskDetailsPage({super.key, required this.taskId});

  final String taskId;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => sl<TaskDetailsCubit>()..load(taskId)),
        BlocProvider(create: (_) => sl<DeliveryCubit>()..load(taskId)),
        BlocProvider(create: (_) => sl<TaskProposalsCubit>()),
      ],
      child: _TaskDetailsView(taskId: taskId),
    );
  }
}

class _TaskDetailsView extends StatefulWidget {
  const _TaskDetailsView({required this.taskId});
  final String taskId;

  @override
  State<_TaskDetailsView> createState() => _TaskDetailsViewState();
}

class _TaskDetailsViewState extends State<_TaskDetailsView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthCubit>().state;
      if (auth is AuthAuthenticated) {
        context.read<TaskProposalsCubit>().load(
          taskId: widget.taskId,
          userId: auth.user.userId,
          isBusiness: auth.user.isBusinessOwner,
        );
      }
    });
  }

  Future<void> _openChat(TaskItem task, AppUser user) async {
    final result = await sl<OpenConversationUseCase>()(
      OpenConversationParams(
        taskId: task.id,
        businessUserId: task.businessUserId,
        talentUserId: task.assignedTalentId ?? user.userId,
      ),
    );
    if (!mounted) return;
    result.fold(
      (failure) => showAppSnackBar(context, failure.message, error: true),
      (conversation) =>
          context.push('/app/chat/${conversation.id}', extra: conversation),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.select<AuthCubit, AppUser?>((cubit) {
      final state = cubit.state;
      return state is AuthAuthenticated ? state.user : null;
    });
    final isArabic = context.isRtl;

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('taskDetails')),
        actions: [
          if (user != null)
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.md),
              child: AppAvatar(
                name: user.fullName,
                imageUrl: user.avatarFileId == null
                    ? null
                    : sl<AppwriteService>().filePreviewUrl(user.avatarFileId!),
                size: 32,
              ),
            ),
        ],
      ),
      body: BlocListener<DeliveryCubit, DeliveryState>(
        listenWhen: (_, current) =>
            current.error != null || current.success != null,
        listener: (context, state) {
          if (state.error != null) {
            showAppSnackBar(context, state.error!, error: true);
            context.read<DeliveryCubit>().clearMessages();
          } else if (state.success != null) {
            showAppSnackBar(context, context.tr(state.success!));
            context.read<DeliveryCubit>().clearMessages();
            context.read<TaskDetailsCubit>().load(widget.taskId);
          }
        },
        child: BlocBuilder<TaskDetailsCubit, TaskDetailsState>(
          builder: (context, state) {
            if (state.loading && state.task == null) {
              return const Center(child: CircularProgressIndicator());
            }
            if (state.error != null && state.task == null) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Text(
                    state.error!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.error),
                  ),
                ),
              );
            }
            final task = state.task;
            if (task == null || user == null) {
              return const SizedBox.shrink();
            }
            final isOwner = task.businessUserId == user.userId;
            final isAssigned = task.assignedTalentId == user.userId;
            final canChat = isOwner || isAssigned;

            return RefreshIndicator(
              onRefresh: () =>
                  context.read<TaskDetailsCubit>().load(widget.taskId),
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 980),
                  child: ListView(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          task.title,
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                      ),
                      StatusChip.forStatus(
                        task.status.value,
                        context.tr(_statusKey(task.status)),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.md,
                    runSpacing: AppSpacing.xs,
                    children: [
                      _Meta(
                        icon: Icons.category_outlined,
                        text: AppCategories.labelFor(task.category, isArabic),
                      ),
                      _Meta(
                        icon: Icons.payments_outlined,
                        text: task.budgetLabel,
                      ),
                      _Meta(
                        icon: Icons.schedule_outlined,
                        text: task.estimatedDuration,
                      ),
                      _Meta(
                        icon: Icons.place_outlined,
                        text: task.district == null
                            ? task.city
                            : '${task.city}, ${task.district}',
                      ),
                      if (task.deadline != null)
                        _Meta(
                          icon: Icons.event_outlined,
                          text: AppUtils.formatDate(task.deadline),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.tr('description'),
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          task.description,
                          style: Theme.of(
                            context,
                          ).textTheme.bodyMedium?.copyWith(height: 1.5),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (task.businessName != null)
                    AppCard(
                      onTap: () =>
                          context.push('/app/user/${task.businessUserId}'),
                      child: Row(
                        children: [
                          AppAvatar(name: task.businessName!, size: 40),
                          const SizedBox(width: AppSpacing.ms),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  task.businessName!,
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                                Text(
                                  context.tr('business'),
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(
                                        color: AppColors.textSecondary,
                                      ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: AppColors.textSecondary,
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: AppSpacing.lg),
                  _Actions(
                    task: task,
                    user: user,
                    isOwner: isOwner,
                    isAssigned: isAssigned,
                    canChat: canChat,
                    onChat: () => _openChat(task, user),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  BlocBuilder<DeliveryCubit, DeliveryState>(
                    builder: (context, deliveryState) {
                      final deliveries = deliveryState.deliveries;
                      if (deliveries.isEmpty) return const SizedBox.shrink();
                      final latest = deliveries.first;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.tr('delivery'),
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          _DeliveryCard(
                            delivery: latest,
                            canReview: isOwner,
                            busy: deliveryState.submitting,
                          ),
                        ],
                      );
                    },
                  ),
                ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  String _statusKey(TaskStatus status) => switch (status) {
    TaskStatus.draft => 'draft',
    TaskStatus.open => 'open',
    TaskStatus.inProgress => 'inProgress',
    TaskStatus.submitted => 'submitted',
    TaskStatus.completed => 'completed',
    TaskStatus.cancelled => 'cancelled',
  };
}

class _Actions extends StatelessWidget {
  const _Actions({
    required this.task,
    required this.user,
    required this.isOwner,
    required this.isAssigned,
    required this.canChat,
    required this.onChat,
  });

  final TaskItem task;
  final AppUser user;
  final bool isOwner;
  final bool isAssigned;
  final bool canChat;
  final VoidCallback onChat;

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[];
    final canApply = !isOwner && task.status == TaskStatus.open;

    if (canApply) {
      children.add(
        AppButton(
          label: context.tr('submitProposal'),
          icon: Icons.send_outlined,
          onPressed: () => context.push('/app/task/${task.id}/proposals'),
        ),
      );
    }
    if (isOwner) {
      children.add(
        AppButton(
          label: '${context.tr('applicants')} (${task.proposalsCount})',
          variant: AppButtonVariant.secondary,
          icon: Icons.people_outline_rounded,
          onPressed: () => context.push('/app/task/${task.id}/proposals'),
        ),
      );
    }
    if (isAssigned &&
        (task.status == TaskStatus.inProgress ||
            task.status == TaskStatus.submitted)) {
      children.add(
        AppButton(
          label: context.tr('aiAssistant'),
          variant: AppButtonVariant.secondary,
          icon: Icons.auto_awesome_outlined,
          onPressed: () {
            final uri = Uri(
              path: '/app/ai/chat',
              queryParameters: {
                'assistant': 'general',
                'taskId': task.id,
                'taskTitle': task.title,
              },
            );
            context.push(uri.toString());
          },
        ),
      );
      children.add(const SizedBox(height: AppSpacing.sm));
    }
    if (isAssigned && task.status == TaskStatus.inProgress) {
      children.add(
        AppButton(
          label: context.tr('submitDelivery'),
          icon: Icons.upload_file_outlined,
          onPressed: () async {
            final submitted = await context.push<bool>(
              '/app/task/${task.id}/deliver',
            );
            if (submitted == true && context.mounted) {
              context.read<TaskDetailsCubit>().load(task.id);
              context.read<DeliveryCubit>().load(task.id);
            }
          },
        ),
      );
    }
    if (canChat &&
        (task.status == TaskStatus.inProgress ||
            task.status == TaskStatus.submitted ||
            task.status == TaskStatus.completed)) {
      children.add(const SizedBox(height: AppSpacing.sm));
      children.add(
        AppButton(
          label: context.tr('startChat'),
          variant: AppButtonVariant.secondary,
          icon: Icons.chat_bubble_outline_rounded,
          onPressed: onChat,
        ),
      );
    }
    if (task.status == TaskStatus.completed) {
      final reviewee = isOwner ? task.assignedTalentId : task.businessUserId;
      if (reviewee != null) {
        children.add(const SizedBox(height: AppSpacing.sm));
        children.add(
          AppButton(
            label: context.tr('leaveReview'),
            variant: AppButtonVariant.secondary,
            icon: Icons.star_outline_rounded,
            onPressed: () =>
                context.push('/app/task/${task.id}/review?reviewee=$reviewee'),
          ),
        );
      }
    }

    if (children.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
  }
}

class _DeliveryCard extends StatelessWidget {
  const _DeliveryCard({
    required this.delivery,
    required this.canReview,
    required this.busy,
  });

  final Delivery delivery;
  final bool canReview;
  final bool busy;

  Future<void> _requestRevision(BuildContext context) async {
    final controller = TextEditingController();
    final note = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.tr('requestRevision')),
        content: TextField(
          controller: controller,
          maxLines: 3,
          decoration: InputDecoration(hintText: context.tr('revisionNote')),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.tr('cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: Text(context.tr('confirm')),
          ),
        ],
      ),
    );
    if (note != null && note.isNotEmpty && context.mounted) {
      context.read<DeliveryCubit>().requestRevision(delivery, note);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  context.tr(switch (delivery.status) {
                    DeliveryStatus.pendingReview => 'deliveryPending',
                    DeliveryStatus.approved => 'deliveryApproved',
                    DeliveryStatus.revisionRequested => 'deliveryRevision',
                  }),
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              StatusChip.forStatus(
                delivery.status.value,
                AppUtils.relativeTime(delivery.createdAt),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            delivery.description,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          if (delivery.externalUrl != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              delivery.externalUrl!,
              style: const TextStyle(color: AppColors.primary),
            ),
          ],
          if (delivery.revisionNote != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              delivery.revisionNote!,
              style: const TextStyle(color: AppColors.error),
            ),
          ],
          if (canReview && delivery.status == DeliveryStatus.pendingReview) ...[
            const SizedBox(height: AppSpacing.ms),
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: context.tr('approveDelivery'),
                    loading: busy,
                    onPressed: () async {
                      final ok = await showAppConfirmationDialog(
                        context,
                        title: context.tr('approveDelivery'),
                        message: context.tr('confirm'),
                        confirmLabel: context.tr('confirm'),
                        cancelLabel: context.tr('cancel'),
                      );
                      if (ok && context.mounted) {
                        context.read<DeliveryCubit>().approve(delivery);
                      }
                    },
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: AppButton(
                    label: context.tr('requestRevision'),
                    variant: AppButtonVariant.secondary,
                    onPressed: busy ? null : () => _requestRevision(context),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: AppColors.textSecondary),
        const SizedBox(width: 4),
        Text(
          text,
          style: Theme.of(
            context,
          ).textTheme.labelMedium?.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }
}
