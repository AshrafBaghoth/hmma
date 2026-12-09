import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/appwrite/appwrite_service.dart';
import '../../../../core/utils/app_utils.dart';
import '../../../../core/widgets/app_avatar.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_confirmation_dialog.dart';
import '../../../../core/widgets/language_toggle.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../auth/presentation/cubit/auth_state.dart';
import '../../../reviews/presentation/cubit/reviews_cubit.dart';
import '../../domain/entities/talent_profile.dart';
import '../cubit/profile_cubit.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => sl<ProfileCubit>()),
        BlocProvider(create: (_) => sl<ReviewsCubit>()),
      ],
      child: const _ProfileView(),
    );
  }
}

class _ProfileView extends StatefulWidget {
  const _ProfileView();

  @override
  State<_ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<_ProfileView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthCubit>().state;
      if (auth is AuthAuthenticated) {
        context.read<ProfileCubit>().load(auth.user.userId);
        context.read<ReviewsCubit>().loadForUser(auth.user.userId);
      }
    });
  }

  Future<void> _changeAvatar() async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 75,
        maxWidth: 1024,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      await context.read<ProfileCubit>().uploadAvatar(bytes, picked.name);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.tr('error'))),
        );
      }
    }
  }

  Future<void> _signOut() async {
    final confirmed = await showAppConfirmationDialog(
      context,
      title: context.tr('signOut'),
      message: context.tr('deleteConfirm'),
      confirmLabel: context.tr('signOut'),
      cancelLabel: context.tr('cancel'),
      destructive: true,
    );
    if (confirmed && mounted) {
      await context.read<AuthCubit>().logout();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('profile')),
        actions: [
          IconButton(
            tooltip: context.tr('completeProfile'),
            onPressed: () => context.push('/app/profile/edit'),
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: context.tr('signOut'),
            onPressed: _signOut,
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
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
            final talent = state.talent;
            final business = state.business;
            final isArabic = context.isRtl;

            return RefreshIndicator(
              onRefresh: () async {
                await context.read<ProfileCubit>().load(user.userId);
                await context.read<ReviewsCubit>().loadForUser(user.userId);
              },
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 980),
                  child: ListView(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    children: [
                  Center(
                    child: Stack(
                      children: [
                        AppAvatar(
                          name: user.fullName,
                          imageUrl: user.avatarFileId == null
                              ? null
                              : sl<AppwriteService>()
                                  .filePreviewUrl(user.avatarFileId!),
                          size: 96,
                        ),
                        PositionedDirectional(
                          end: 0,
                          bottom: 0,
                          child: Material(
                            color: AppColors.primary,
                            shape: const CircleBorder(),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: state.saving ? null : _changeAvatar,
                              child: const Padding(
                                padding: EdgeInsets.all(6),
                                child: Icon(
                                  Icons.camera_alt_outlined,
                                  size: 16,
                                  color: AppColors.white,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.ms),
                  Center(
                    child: Text(
                      user.fullName,
                      style: Theme.of(context)
                          .textTheme
                          .titleLarge
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Center(
                    child: Text(
                      user.isTalent
                          ? context.tr('talent')
                          : context.tr('businessOwner'),
                      style: Theme.of(context)
                          .textTheme
                          .labelMedium
                          ?.copyWith(color: AppColors.primary),
                    ),
                  ),
                  if (user.city.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Center(
                      child: Text(
                        user.district == null
                            ? user.city
                            : '${user.city}, ${user.district}',
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: AppColors.textSecondary),
                      ),
                    ),
                  ],
                  if (user.bio != null && user.bio!.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.md),
                    AppCard(child: Text(user.bio!)),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  if (user.isTalent && talent != null) ...[
                    _TalentStats(talent: talent),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  if (!user.isTalent && business != null) ...[
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            business.businessName,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          if (business.businessCategory != null)
                            Text(
                              business.businessCategory!,
                              style: Theme.of(context)
                                  .textTheme
                                  .labelMedium
                                  ?.copyWith(color: AppColors.primary),
                            ),
                          if (business.businessDescription != null) ...[
                            const SizedBox(height: AppSpacing.sm),
                            Text(business.businessDescription!),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  if (user.isTalent && state.skills.isNotEmpty) ...[
                    SectionHeader(title: context.tr('skills')),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: [
                        for (final skill in state.skills)
                          Chip(label: Text(skill.name(isArabic))),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  if (user.isTalent && state.portfolio.isNotEmpty) ...[
                    SectionHeader(title: context.tr('portfolio')),
                    for (final item in state.portfolio) ...[
                      AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.title,
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            if (item.description != null)
                              Text(
                                item.description!,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall,
                              ),
                            if (item.externalUrl != null)
                              Text(
                                item.externalUrl!,
                                style: const TextStyle(
                                  color: AppColors.primary,
                                  fontSize: 12,
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    const SizedBox(height: AppSpacing.md),
                  ],
                  SectionHeader(title: context.tr('reviews')),
                  BlocBuilder<ReviewsCubit, ReviewsState>(
                    builder: (context, reviewState) {
                      if (reviewState.loading && reviewState.reviews.isEmpty) {
                        return const Padding(
                          padding: EdgeInsets.all(AppSpacing.lg),
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }
                      if (reviewState.reviews.isEmpty) {
                        return AppCard(
                          child: Text(
                            context.tr('noReviews'),
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        );
                      }
                      return Column(
                        children: [
                          for (final review in reviewState.reviews.take(5))
                            AppCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          review.reviewerName ??
                                              context.tr('talent'),
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleSmall,
                                        ),
                                      ),
                                      Row(
                                        children: [
                                          const Icon(
                                            Icons.star_rounded,
                                            size: 16,
                                            color: AppColors.warning,
                                          ),
                                          Text('${review.rating}'),
                                        ],
                                      ),
                                    ],
                                  ),
                                  if (review.comment != null) ...[
                                    const SizedBox(height: AppSpacing.xs),
                                    Text(review.comment!),
                                  ],
                                  if (review.createdAt != null) ...[
                                    const SizedBox(height: AppSpacing.xs),
                                    Text(
                                      AppUtils.relativeTime(review.createdAt),
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppCard(
                    child: Row(
                      children: [
                        const Icon(Icons.language_rounded),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(child: Text(context.tr('language'))),
                        const LanguageToggle(),
                      ],
                    ),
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
}

class _TalentStats extends StatelessWidget {
  const _TalentStats({required this.talent});
  final TalentProfile talent;

  @override
  Widget build(BuildContext context) {
    final experience = talent.experienceLevel;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _Stat(
                  label: context.tr('specialty'),
                  value: talent.specialty,
                ),
              ),
              Expanded(
                child: _Stat(
                  label: context.tr('rating'),
                  value: talent.averageRating.toStringAsFixed(1),
                ),
              ),
              Expanded(
                child: _Stat(
                  label: context.tr('completed'),
                  value: '${talent.completedTasksCount}',
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.ms),
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.xs,
            children: [
              if (experience != null)
                Chip(
                  label: Text(context.tr(experience.name)),
                  avatar: const Icon(Icons.trending_up_rounded, size: 16),
                ),
              Chip(
                label: Text(
                  talent.availability
                      ? context.tr('availability')
                      : context.tr('assigned'),
                ),
                avatar: Icon(
                  talent.availability
                      ? Icons.check_circle_outline
                      : Icons.pause_circle_outline,
                  size: 16,
                  color: talent.availability
                      ? AppColors.success
                      : AppColors.textSecondary,
                ),
              ),
              if (talent.hourlyRate != null)
                Chip(
                  label: Text(
                    AppUtils.formatMoney(talent.hourlyRate!, 'YER'),
                  ),
                  avatar: const Icon(Icons.payments_outlined, size: 16),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        Text(
          label,
          style: Theme.of(context)
              .textTheme
              .bodySmall
              ?.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }
}
