import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../auth/presentation/cubit/auth_state.dart';
import '../cubit/review_form_cubit.dart';

class ReviewFormPage extends StatelessWidget {
  const ReviewFormPage({
    super.key,
    required this.taskId,
    required this.revieweeUserId,
  });

  final String taskId;
  final String revieweeUserId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<ReviewFormCubit>(),
      child: _ReviewFormView(
        taskId: taskId,
        revieweeUserId: revieweeUserId,
      ),
    );
  }
}

class _ReviewFormView extends StatefulWidget {
  const _ReviewFormView({
    required this.taskId,
    required this.revieweeUserId,
  });
  final String taskId;
  final String revieweeUserId;

  @override
  State<_ReviewFormView> createState() => _ReviewFormViewState();
}

class _ReviewFormViewState extends State<_ReviewFormView> {
  final _comment = TextEditingController();

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  void _submit() {
    final auth = context.read<AuthCubit>().state;
    if (auth is! AuthAuthenticated) return;
    FocusScope.of(context).unfocus();
    context.read<ReviewFormCubit>().submit(
          taskId: widget.taskId,
          reviewerUserId: auth.user.userId,
          revieweeUserId: widget.revieweeUserId,
          comment: _comment.text.trim().isEmpty
              ? null
              : _comment.text.trim(),
        );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('leaveReview'))),
      body: BlocConsumer<ReviewFormCubit, ReviewFormState>(
        listenWhen: (_, current) =>
            current.error != null || current.submitted != null,
        listener: (context, state) {
          if (state.error != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.error!),
                backgroundColor: AppColors.error,
              ),
            );
          } else if (state.submitted != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(context.tr('reviewSubmitted'))),
            );
            context.pop(true);
          }
        },
        builder: (context, state) {
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              Text(
                context.tr('rateWork'),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: AppSpacing.lg),
              Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 1; i <= 5; i++)
                      IconButton(
                        onPressed: () =>
                            context.read<ReviewFormCubit>().setRating(i),
                        iconSize: 40,
                        icon: Icon(
                          i <= state.rating
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          color: AppColors.warning,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              AppTextField(
                controller: _comment,
                label: context.tr('comment'),
                maxLines: 5,
                minLines: 3,
              ),
              const SizedBox(height: AppSpacing.xl),
              AppButton(
                label: context.tr('submitReview'),
                loading: state.submitting,
                onPressed: _submit,
              ),
            ],
          );
        },
      ),
    );
  }
}
