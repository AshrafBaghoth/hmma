import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/utils/app_utils.dart';
import '../../../../core/validators/validators.dart';
import '../../../../core/widgets/app_avatar.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_confirmation_dialog.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../auth/presentation/cubit/auth_state.dart';
import '../../../tasks/domain/entities/task_item.dart';
import '../../../tasks/presentation/cubit/task_details_cubit.dart';
import '../../domain/entities/proposal.dart';
import '../cubit/task_proposals_cubit.dart';

class ProposalsPage extends StatelessWidget {
  const ProposalsPage({super.key, required this.taskId});

  final String taskId;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => sl<TaskDetailsCubit>()..load(taskId)),
        BlocProvider(create: (_) => sl<TaskProposalsCubit>()),
      ],
      child: _ProposalsView(taskId: taskId),
    );
  }
}

class _ProposalsView extends StatefulWidget {
  const _ProposalsView({required this.taskId});
  final String taskId;

  @override
  State<_ProposalsView> createState() => _ProposalsViewState();
}

class _ProposalsViewState extends State<_ProposalsView> {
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

  @override
  Widget build(BuildContext context) {
    final user = context.select<AuthCubit, AppUser?>((cubit) {
      final state = cubit.state;
      return state is AuthAuthenticated ? state.user : null;
    });

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('proposals'))),
      body: BlocListener<TaskProposalsCubit, TaskProposalsState>(
        listenWhen: (_, current) =>
            current.error != null || current.success != null,
        listener: (context, state) {
          if (state.error != null) {
            showAppSnackBar(context, state.error!, error: true);
            context.read<TaskProposalsCubit>().clearMessages();
          } else if (state.success != null) {
            showAppSnackBar(context, context.tr(state.success!));
            context.read<TaskProposalsCubit>().clearMessages();
            context.read<TaskDetailsCubit>().load(widget.taskId);
          }
        },
        child: BlocBuilder<TaskDetailsCubit, TaskDetailsState>(
          builder: (context, detailsState) {
            final task = detailsState.task;
            if (task == null && detailsState.loading) {
              return const Center(child: CircularProgressIndicator());
            }
            if (task == null || user == null) {
              return Center(
                child: Text(
                  detailsState.error ?? context.tr('error'),
                  style: const TextStyle(color: AppColors.error),
                ),
              );
            }
            return BlocBuilder<TaskProposalsCubit, TaskProposalsState>(
              builder: (context, state) {
                if (user.isBusinessOwner) {
                  return _buildBusiness(context, task, state);
                }
                return _buildTalent(context, task, state);
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildBusiness(
    BuildContext context,
    TaskItem task,
    TaskProposalsState state,
  ) {
    if (state.loading && state.proposals.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.proposals.isEmpty) {
      return AppEmptyState(
        title: context.tr('noProposals'),
        subtitle: context.tr('emptyState'),
        icon: Icons.inbox_outlined,
      );
    }
    return RefreshIndicator(
      onRefresh: () => context.read<TaskProposalsCubit>().refresh(),
      child: ListView.separated(
        padding: const EdgeInsets.all(AppSpacing.md),
        itemCount: state.proposals.length,
        separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.ms),
        itemBuilder: (context, index) {
          final proposal = state.proposals[index];
          return _ProposalCard(
            proposal: proposal,
            busy: state.submitting,
            canDecide: proposal.status == ProposalStatus.pending &&
                task.status == TaskStatus.open,
            onAccept: () async {
              final ok = await showAppConfirmationDialog(
                context,
                title: context.tr('accept'),
                message: context.tr('confirm'),
                confirmLabel: context.tr('accept'),
                cancelLabel: context.tr('cancel'),
              );
              if (ok && context.mounted) {
                context.read<TaskProposalsCubit>().accept(proposal);
              }
            },
            onReject: () =>
                context.read<TaskProposalsCubit>().reject(proposal),
            onTap: () =>
                context.push('/app/user/${proposal.talentUserId}'),
          );
        },
      ),
    );
  }

  Widget _buildTalent(
    BuildContext context,
    TaskItem task,
    TaskProposalsState state,
  ) {
    final proposal = state.myProposal;
    if (state.loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (proposal != null) {
      return ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          _ProposalCard(
            proposal: proposal,
            busy: state.submitting,
            onWithdraw: proposal.status == ProposalStatus.pending
                ? () => context.read<TaskProposalsCubit>().withdraw()
                : null,
          ),
        ],
      );
    }
    if (task.status != TaskStatus.open) {
      return AppEmptyState(
        title: context.tr('noProposals'),
        subtitle: context.tr('emptyState'),
        icon: Icons.inbox_outlined,
      );
    }
    return _ProposalForm(task: task);
  }
}

class _ProposalForm extends StatefulWidget {
  const _ProposalForm({required this.task});
  final TaskItem task;

  @override
  State<_ProposalForm> createState() => _ProposalFormState();
}

class _ProposalFormState extends State<_ProposalForm> {
  final _formKey = GlobalKey<FormState>();
  final _price = TextEditingController();
  final _duration = TextEditingController();
  final _message = TextEditingController();

  @override
  void dispose() {
    _price.dispose();
    _duration.dispose();
    _message.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    context.read<TaskProposalsCubit>().submit(
          businessUserId: widget.task.businessUserId,
          proposedPrice: double.parse(_price.text.trim()),
          estimatedDuration: _duration.text.trim(),
          message: _message.text.trim(),
          currentProposalsCount: widget.task.proposalsCount,
        );
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.task.title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  widget.task.budgetLabel,
                  style: Theme.of(context)
                      .textTheme
                      .labelMedium
                      ?.copyWith(color: AppColors.primary),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          AppTextField(
            controller: _price,
            label: context.tr('proposedPrice'),
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
            ],
            validator: (v) {
              final value = double.tryParse(v?.trim() ?? '');
              if (value == null || value <= 0) {
                return context.tr('required');
              }
              return null;
            },
          ),
          const SizedBox(height: AppSpacing.ms),
          AppTextField(
            controller: _duration,
            label: context.tr('duration'),
            hint: 'e.g. 5 days',
            textInputAction: TextInputAction.next,
            validator: (v) {
              final key = Validators.requiredText(v, min: 2);
              return key == null ? null : context.tr(key);
            },
          ),
          const SizedBox(height: AppSpacing.ms),
          AppTextField(
            controller: _message,
            label: context.tr('proposalMessage'),
            maxLines: 5,
            minLines: 3,
            validator: (v) {
              final key = Validators.requiredText(v, min: 10);
              return key == null ? null : context.tr(key);
            },
          ),
          const SizedBox(height: AppSpacing.lg),
          BlocSelector<TaskProposalsCubit, TaskProposalsState, bool>(
            selector: (state) => state.submitting,
            builder: (context, loading) => AppButton(
              label: context.tr('sendProposal'),
              icon: Icons.send_outlined,
              loading: loading,
              onPressed: _submit,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProposalCard extends StatelessWidget {
  const _ProposalCard({
    required this.proposal,
    required this.busy,
    this.canDecide = false,
    this.onAccept,
    this.onReject,
    this.onWithdraw,
    this.onTap,
  });

  final Proposal proposal;
  final bool busy;
  final bool canDecide;
  final VoidCallback? onAccept;
  final VoidCallback? onReject;
  final VoidCallback? onWithdraw;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppAvatar(
                name: proposal.talentName ?? '',
                size: 40,
              ),
              const SizedBox(width: AppSpacing.ms),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      proposal.talentName ?? context.tr('talent'),
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    if (proposal.createdAt != null)
                      Text(
                        AppUtils.relativeTime(proposal.createdAt),
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: AppColors.textSecondary),
                      ),
                  ],
                ),
              ),
              StatusChip.forStatus(
                proposal.status.value,
                context.tr(proposal.status.value),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.ms),
          Row(
            children: [
              Text(
                AppUtils.formatMoney(
                  proposal.proposedPrice,
                  proposal.currency,
                ),
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(color: AppColors.primary),
              ),
              const SizedBox(width: AppSpacing.ms),
              Text(
                proposal.estimatedDuration,
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: AppColors.textSecondary),
              ),
            ],
          ),
          if (proposal.message.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              proposal.message,
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(height: 1.4),
            ),
          ],
          if (canDecide) ...[
            const SizedBox(height: AppSpacing.ms),
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: context.tr('accept'),
                    loading: busy,
                    onPressed: onAccept,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: AppButton(
                    label: context.tr('reject'),
                    variant: AppButtonVariant.secondary,
                    onPressed: busy ? null : onReject,
                  ),
                ),
              ],
            ),
          ],
          if (onWithdraw != null) ...[
            const SizedBox(height: AppSpacing.ms),
            AppButton(
              label: context.tr('withdraw'),
              variant: AppButtonVariant.secondary,
              loading: busy,
              onPressed: onWithdraw,
            ),
          ],
        ],
      ),
    );
  }
}
