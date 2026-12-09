import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/config/app_categories.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/validators/validators.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../auth/presentation/cubit/auth_state.dart';
import '../../domain/entities/task_item.dart';
import '../../domain/usecases/task_usecases.dart';
import '../cubit/create_task_cubit.dart';

class CreateTaskPage extends StatelessWidget {
  const CreateTaskPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<CreateTaskCubit>(),
      child: const _CreateTaskView(),
    );
  }
}

class _CreateTaskView extends StatefulWidget {
  const _CreateTaskView();

  @override
  State<_CreateTaskView> createState() => _CreateTaskViewState();
}

class _CreateTaskViewState extends State<_CreateTaskView> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _budgetMin = TextEditingController();
  final _budgetMax = TextEditingController();
  final _duration = TextEditingController();
  final _district = TextEditingController();
  String _category = AppCategories.all.first.value;
  BudgetType _budgetType = BudgetType.fixed;
  DateTime? _deadline;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _budgetMin.dispose();
    _budgetMax.dispose();
    _duration.dispose();
    _district.dispose();
    super.dispose();
  }

  Future<void> _pickDeadline() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _deadline ?? now.add(const Duration(days: 7)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _deadline = picked);
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final auth = context.read<AuthCubit>().state;
    if (auth is! AuthAuthenticated) return;
    FocusScope.of(context).unfocus();
    context.read<CreateTaskCubit>().submit(
          CreateTaskParams(
            businessUserId: auth.user.userId,
            title: _title.text.trim(),
            description: _description.text.trim(),
            category: _category,
            budgetType: _budgetType,
            estimatedDuration: _duration.text.trim(),
            budgetMin: double.tryParse(_budgetMin.text.trim()),
            budgetMax: double.tryParse(_budgetMax.text.trim()),
            district: _district.text.trim().isEmpty
                ? null
                : _district.text.trim(),
            deadline: _deadline,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = context.isRtl;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('postTask'))),
      body: Form(
        key: _formKey,
        child: BlocListener<CreateTaskCubit, CreateTaskState>(
          listenWhen: (_, current) =>
              current.created != null || current.error != null,
          listener: (context, state) {
            if (state.created != null) {
              context.pushReplacement('/app/task/${state.created!.id}');
            } else if (state.error != null) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(state.error!),
                  backgroundColor: AppColors.error,
                ),
              );
            }
          },
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 900;
              final horizontal = wide ? AppSpacing.xl : AppSpacing.lg;
              final fieldGap = const SizedBox(height: AppSpacing.ms);

              Widget budgetFields() {
                if (_budgetType != BudgetType.fixed) return const SizedBox.shrink();
                if (wide) {
                  return Row(
                    children: [
                      Expanded(
                        child: AppTextField(
                          controller: _budgetMin,
                          label: context.tr('budgetMin'),
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.ms),
                      Expanded(
                        child: AppTextField(
                          controller: _budgetMax,
                          label: context.tr('budgetMax'),
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                          ],
                        ),
                      ),
                    ],
                  );
                }
                return Column(
                  children: [
                    AppTextField(
                      controller: _budgetMin,
                      label: context.tr('budgetMin'),
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                      ],
                    ),
                    fieldGap,
                    AppTextField(
                      controller: _budgetMax,
                      label: context.tr('budgetMax'),
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                      ],
                    ),
                  ],
                );
              }

              final locationDeadline = wide
                  ? Row(
                      children: [
                        Expanded(
                          child: AppTextField(
                            controller: _district,
                            label: context.tr('district'),
                            prefixIcon: Icons.place_outlined,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.ms),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _pickDeadline,
                            icon: const Icon(Icons.calendar_today_outlined, size: 18),
                            label: Text(
                              _deadline == null
                                  ? context.tr('deadline')
                                  : '${_deadline!.year}-${_deadline!.month.toString().padLeft(2, '0')}-${_deadline!.day.toString().padLeft(2, '0')}',
                            ),
                          ),
                        ),
                      ],
                    )
                  : Column(
                      children: [
                        AppTextField(
                          controller: _district,
                          label: context.tr('district'),
                          prefixIcon: Icons.place_outlined,
                        ),
                        fieldGap,
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: _pickDeadline,
                            icon:
                                const Icon(Icons.calendar_today_outlined, size: 18),
                            label: Text(
                              _deadline == null
                                  ? context.tr('deadline')
                                  : '${_deadline!.year}-${_deadline!.month.toString().padLeft(2, '0')}-${_deadline!.day.toString().padLeft(2, '0')}',
                            ),
                          ),
                        ),
                      ],
                    );

              return Center(
                child: SingleChildScrollView(
                  padding: EdgeInsets.all(horizontal),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 900),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppTextField(
                              controller: _title,
                              label: context.tr('taskTitle'),
                              textInputAction: TextInputAction.next,
                              validator: (v) {
                                final key = Validators.requiredText(v, min: 5);
                                return key == null ? null : context.tr(key);
                              },
                            ),
                            fieldGap,
                            AppTextField(
                              controller: _description,
                              label: context.tr('taskDescription'),
                              maxLines: 6,
                              minLines: 4,
                              validator: (v) {
                                final key = Validators.requiredText(v, min: 20);
                                return key == null ? null : context.tr(key);
                              },
                            ),
                            fieldGap,
                            DropdownButtonFormField<String>(
                              initialValue: _category,
                              decoration:
                                  InputDecoration(labelText: context.tr('category')),
                              items: [
                                for (final category in AppCategories.all)
                                  DropdownMenuItem(
                                    value: category.value,
                                    child: Text(category.label(isArabic)),
                                  ),
                              ],
                              onChanged: (value) {
                                if (value != null) setState(() => _category = value);
                              },
                            ),
                            fieldGap,
                            Text(
                              context.tr('budgetType'),
                              style: Theme.of(context).textTheme.labelLarge,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            SegmentedButton<BudgetType>(
                              segments: [
                                ButtonSegment(
                                  value: BudgetType.fixed,
                                  label: Text(context.tr('fixed')),
                                ),
                                ButtonSegment(
                                  value: BudgetType.negotiable,
                                  label: Text(context.tr('negotiable')),
                                ),
                              ],
                              selected: {_budgetType},
                              onSelectionChanged: (value) =>
                                  setState(() => _budgetType = value.first),
                            ),
                            if (_budgetType == BudgetType.fixed) ...[
                              fieldGap,
                              budgetFields(),
                            ],
                            fieldGap,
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
                            fieldGap,
                            locationDeadline,
                            const SizedBox(height: AppSpacing.xl),
                            BlocSelector<CreateTaskCubit, CreateTaskState, bool>(
                              selector: (state) => state.submitting,
                              builder: (context, loading) => SizedBox(
                                width: wide ? 260 : double.infinity,
                                child: AppButton(
                                  label: context.tr('publishTask'),
                                  loading: loading,
                                  onPressed: _submit,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
