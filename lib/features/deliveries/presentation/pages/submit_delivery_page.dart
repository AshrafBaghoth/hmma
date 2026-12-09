import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/validators/validators.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../auth/presentation/cubit/auth_state.dart';
import '../../../proposals/presentation/cubit/task_proposals_cubit.dart';
import '../../../tasks/presentation/cubit/task_details_cubit.dart';
import '../../domain/usecases/delivery_usecases.dart';
import '../cubit/delivery_cubit.dart';

class SubmitDeliveryPage extends StatelessWidget {
  const SubmitDeliveryPage({super.key, required this.taskId});

  final String taskId;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => sl<TaskDetailsCubit>()..load(taskId)),
        BlocProvider(create: (_) => sl<TaskProposalsCubit>()),
        BlocProvider(create: (_) => sl<DeliveryCubit>()),
      ],
      child: _SubmitDeliveryView(taskId: taskId),
    );
  }
}

class _SubmitDeliveryView extends StatefulWidget {
  const _SubmitDeliveryView({required this.taskId});
  final String taskId;

  @override
  State<_SubmitDeliveryView> createState() => _SubmitDeliveryViewState();
}

class _SubmitDeliveryViewState extends State<_SubmitDeliveryView> {
  final _formKey = GlobalKey<FormState>();
  final _description = TextEditingController();
  final _link = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthCubit>().state;
      if (auth is AuthAuthenticated) {
        context.read<TaskProposalsCubit>().load(
              taskId: widget.taskId,
              userId: auth.user.userId,
              isBusiness: false,
            );
      }
    });
  }

  @override
  void dispose() {
    _description.dispose();
    _link.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final auth = context.read<AuthCubit>().state;
    final proposal = context.read<TaskProposalsCubit>().state.myProposal;
    final task = context.read<TaskDetailsCubit>().state.task;
    if (auth is! AuthAuthenticated || proposal == null || task == null) return;
    FocusScope.of(context).unfocus();
    context.read<DeliveryCubit>().submit(
          SubmitDeliveryParams(
            taskId: widget.taskId,
            proposalId: proposal.id,
            talentUserId: auth.user.userId,
            businessUserId: task.businessUserId,
            description: _description.text.trim(),
            externalUrl: _link.text.trim().isEmpty ? null : _link.text.trim(),
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('submitDelivery'))),
      body: BlocListener<DeliveryCubit, DeliveryState>(
        listenWhen: (_, current) =>
            current.error != null || current.success != null,
        listener: (context, state) {
          if (state.error != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.error!),
                backgroundColor: AppColors.error,
              ),
            );
            context.read<DeliveryCubit>().clearMessages();
          } else if (state.success != null) {
            context.pop(true);
          }
        },
        child: BlocBuilder<TaskDetailsCubit, TaskDetailsState>(
          builder: (context, detailsState) {
            return BlocBuilder<TaskProposalsCubit, TaskProposalsState>(
              builder: (context, proposalsState) {
                final loading =
                    detailsState.loading || proposalsState.loading;
                final task = detailsState.task;
                final proposal = proposalsState.myProposal;
                if (loading && (task == null || proposal == null)) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (task == null ||
                    proposal == null ||
                    proposal.status.value != 'accepted') {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      child: Text(
                        proposalsState.error ??
                            detailsState.error ??
                            context.tr('error'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppColors.error),
                      ),
                    ),
                  );
                }
                return Form(
                  key: _formKey,
                  child: ListView(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    children: [
                      AppTextField(
                        controller: _description,
                        label: context.tr('deliveryDescription'),
                        maxLines: 6,
                        minLines: 4,
                        validator: (v) {
                          final key = Validators.requiredText(v, min: 10);
                          return key == null ? null : context.tr(key);
                        },
                      ),
                      const SizedBox(height: AppSpacing.ms),
                      AppTextField(
                        controller: _link,
                        label: context.tr('externalLink'),
                        keyboardType: TextInputType.url,
                        prefixIcon: Icons.link_rounded,
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      BlocSelector<DeliveryCubit, DeliveryState, bool>(
                        selector: (state) => state.submitting,
                        builder: (context, submitting) => AppButton(
                          label: context.tr('submitDelivery'),
                          loading: submitting,
                          onPressed: _submit,
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
