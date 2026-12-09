import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/validators/validators.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_confirmation_dialog.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../auth/presentation/cubit/auth_state.dart';
import '../cubit/profile_cubit.dart';

class EditProfilePage extends StatelessWidget {
  const EditProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<ProfileCubit>(),
      child: const _EditProfileView(),
    );
  }
}

class _EditProfileView extends StatefulWidget {
  const _EditProfileView();

  @override
  State<_EditProfileView> createState() => _EditProfileViewState();
}

class _EditProfileViewState extends State<_EditProfileView> {
  final _formKey = GlobalKey<FormState>();
  final _fullName = TextEditingController();
  final _phone = TextEditingController();
  final _city = TextEditingController();
  final _district = TextEditingController();
  final _bio = TextEditingController();
  final _specialty = TextEditingController();
  final _hourlyRate = TextEditingController();
  final _businessName = TextEditingController();
  final _businessDescription = TextEditingController();
  final _businessCategory = TextEditingController();

  bool _prefilled = false;
  bool _availability = true;
  String? _experience;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthCubit>().state;
      if (auth is AuthAuthenticated) {
        context.read<ProfileCubit>().load(auth.user.userId);
      }
    });
  }

  @override
  void dispose() {
    _fullName.dispose();
    _phone.dispose();
    _city.dispose();
    _district.dispose();
    _bio.dispose();
    _specialty.dispose();
    _hourlyRate.dispose();
    _businessName.dispose();
    _businessDescription.dispose();
    _businessCategory.dispose();
    super.dispose();
  }

  void _prefillIfNeeded(ProfileState state) {
    if (_prefilled || state.user == null) return;
    final user = state.user!;
    _fullName.text = user.fullName;
    _phone.text = user.phone ?? '';
    _city.text = user.city;
    _district.text = user.district ?? '';
    _bio.text = user.bio ?? '';
    _businessName.text = state.business?.businessName ?? '';
    _businessDescription.text =
        state.business?.businessDescription ?? '';
    _businessCategory.text = state.business?.businessCategory ?? '';
    _specialty.text = state.talent?.specialty ?? '';
    _hourlyRate.text = state.talent?.hourlyRate?.toStringAsFixed(0) ?? '';
    _availability = state.talent?.availability ?? true;
    _experience = state.talent?.experienceLevel?.name;
    _prefilled = true;
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    final cubit = context.read<ProfileCubit>();
    final user = cubit.state.user;
    if (user == null) return;
    await cubit.saveBase(
      fullName: _fullName.text,
      phone: _phone.text.trim().isEmpty ? null : _phone.text.trim(),
      city: _city.text,
      district: _district.text.trim().isEmpty ? null : _district.text.trim(),
      bio: _bio.text.trim().isEmpty ? null : _bio.text.trim(),
    );
    if (!mounted) return;
    if (user.isTalent) {
      await cubit.saveTalent(
        specialty: _specialty.text,
        experienceLevel: _experience,
        hourlyRate: double.tryParse(_hourlyRate.text.trim()),
        availability: _availability,
      );
    } else {
      await cubit.saveBusiness(
        businessName: _businessName.text,
        businessDescription: _businessDescription.text.trim().isEmpty
            ? null
            : _businessDescription.text.trim(),
        businessCategory: _businessCategory.text.trim().isEmpty
            ? null
            : _businessCategory.text.trim(),
        city: _city.text,
        district: _district.text.trim().isEmpty ? null : _district.text.trim(),
      );
    }
  }

  Future<void> _addPortfolio() async {
    final title = TextEditingController();
    final description = TextEditingController();
    final link = TextEditingController();
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.tr('addPortfolio')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppTextField(
                controller: title,
                label: context.tr('title'),
              ),
              const SizedBox(height: AppSpacing.sm),
              AppTextField(
                controller: description,
                label: context.tr('description'),
                maxLines: 3,
              ),
              const SizedBox(height: AppSpacing.sm),
              AppTextField(
                controller: link,
                label: context.tr('link'),
                keyboardType: TextInputType.url,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.tr('cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.tr('save')),
          ),
        ],
      ),
    );
    if (result == true &&
        title.text.trim().isNotEmpty &&
        mounted) {
      await context.read<ProfileCubit>().addPortfolio(
            title: title.text.trim(),
            description: description.text.trim().isEmpty
                ? null
                : description.text.trim(),
            externalUrl:
                link.text.trim().isEmpty ? null : link.text.trim(),
          );
    }
    title.dispose();
    description.dispose();
    link.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('completeProfile'))),
      body: BlocListener<ProfileCubit, ProfileState>(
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
            context.read<ProfileCubit>().clearMessages();
          } else if (state.success != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(context.tr(state.success!))),
            );
            context.read<ProfileCubit>().clearMessages();
          }
        },
        child: BlocBuilder<ProfileCubit, ProfileState>(
          builder: (context, state) {
            if (state.loading && state.user == null) {
              return const Center(child: CircularProgressIndicator());
            }
            final user = state.user;
            if (user == null) {
              return Center(
                child: Text(
                  state.error ?? context.tr('error'),
                  style: const TextStyle(color: AppColors.error),
                ),
              );
            }
            _prefillIfNeeded(state);
            final isArabic = context.isRtl;

            return Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.md),
                children: [
                  AppTextField(
                    controller: _fullName,
                    label: context.tr('fullName'),
                    validator: (v) {
                      final key = Validators.requiredText(v, min: 3);
                      return key == null ? null : context.tr(key);
                    },
                  ),
                  const SizedBox(height: AppSpacing.ms),
                  AppTextField(
                    controller: _phone,
                    label: context.tr('phone'),
                    keyboardType: TextInputType.phone,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9+]')),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.ms),
                  Row(
                    children: [
                      Expanded(
                        child: AppTextField(
                          controller: _city,
                          label: context.tr('city'),
                          validator: (v) {
                            final key = Validators.requiredText(v);
                            return key == null ? null : context.tr(key);
                          },
                        ),
                      ),
                      const SizedBox(width: AppSpacing.ms),
                      Expanded(
                        child: AppTextField(
                          controller: _district,
                          label: context.tr('district'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.ms),
                  AppTextField(
                    controller: _bio,
                    label: context.tr('bio'),
                    maxLines: 4,
                    minLines: 3,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  if (user.isTalent) ...[
                    SectionHeader(title: context.tr('talent')),
                    AppTextField(
                      controller: _specialty,
                      label: context.tr('specialty'),
                      validator: (v) {
                        final key = Validators.requiredText(v);
                        return key == null ? null : context.tr(key);
                      },
                    ),
                    const SizedBox(height: AppSpacing.ms),
                    DropdownButtonFormField<String>(
                      initialValue: _experience,
                      decoration: InputDecoration(
                        labelText: context.tr('experienceLevel'),
                      ),
                      items: [
                        for (final level in ['beginner', 'intermediate', 'expert'])
                          DropdownMenuItem(
                            value: level,
                            child: Text(context.tr(level)),
                          ),
                      ],
                      onChanged: (value) =>
                          setState(() => _experience = value),
                    ),
                    const SizedBox(height: AppSpacing.ms),
                    AppTextField(
                      controller: _hourlyRate,
                      label: context.tr('hourlyRate'),
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.ms),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(context.tr('availability')),
                      value: _availability,
                      onChanged: (value) =>
                          setState(() => _availability = value),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    SectionHeader(title: context.tr('skills')),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: [
                        for (final skill in state.allSkills)
                          FilterChip(
                            selected: state.skills
                                .any((s) => s.id == skill.id),
                            label: Text(skill.name(isArabic)),
                            onSelected: (_) =>
                                context.read<ProfileCubit>().toggleSkill(skill.id),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    SectionHeader(
                      title: context.tr('portfolio'),
                      trailing: TextButton.icon(
                        onPressed: _addPortfolio,
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: Text(context.tr('addPortfolio')),
                      ),
                    ),
                    for (final item in state.portfolio)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: AppCard(
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.title,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleSmall,
                                    ),
                                    if (item.description != null)
                                      Text(
                                        item.description!,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall,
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
                                    await context
                                        .read<ProfileCubit>()
                                        .removePortfolio(item.id);
                                  }
                                },
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  color: AppColors.error,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ] else ...[
                    SectionHeader(title: context.tr('businessOwner')),
                    AppTextField(
                      controller: _businessName,
                      label: context.tr('businessName'),
                      validator: (v) {
                        final key = Validators.requiredText(v, min: 2);
                        return key == null ? null : context.tr(key);
                      },
                    ),
                    const SizedBox(height: AppSpacing.ms),
                    AppTextField(
                      controller: _businessDescription,
                      label: context.tr('businessDescription'),
                      maxLines: 4,
                      minLines: 3,
                    ),
                    const SizedBox(height: AppSpacing.ms),
                    AppTextField(
                      controller: _businessCategory,
                      label: context.tr('category'),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.xl),
                  AppButton(
                    label: context.tr('save'),
                    loading: state.saving,
                    onPressed: _save,
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
