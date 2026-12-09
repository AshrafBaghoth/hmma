import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/appwrite/appwrite_service.dart';
import '../../../../core/utils/app_utils.dart';
import '../../../../core/widgets/app_avatar.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../reviews/presentation/cubit/reviews_cubit.dart';
import '../cubit/profile_cubit.dart';

class PublicProfilePage extends StatelessWidget {
  const PublicProfilePage({super.key, required this.userId});

  final String userId;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => sl<ProfileCubit>()..load(userId)),
        BlocProvider(create: (_) => sl<ReviewsCubit>()..loadForUser(userId)),
      ],
      child: const _PublicProfileView(),
    );
  }
}

class _PublicProfileView extends StatelessWidget {
  const _PublicProfileView();

  @override
  Widget build(BuildContext context) {
    final isArabic = context.isRtl;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('profile'))),
      body: BlocBuilder<ProfileCubit, ProfileState>(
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

          return ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              Center(
                child: AppAvatar(
                  name: user.fullName,
                  imageUrl: user.avatarFileId == null
                      ? null
                      : sl<AppwriteService>()
                          .filePreviewUrl(user.avatarFileId!),
                  size: 96,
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
              if (user.isVerified) ...[
                const SizedBox(height: AppSpacing.xs),
                const Center(
                  child: Icon(
                    Icons.verified_rounded,
                    color: AppColors.success,
                    size: 18,
                  ),
                ),
              ],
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
              if (talent != null) ...[
                const SizedBox(height: AppSpacing.md),
                AppCard(
                  child: Row(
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
                ),
              ],
              if (business != null) ...[
                const SizedBox(height: AppSpacing.md),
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
              ],
              if (state.skills.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                SectionHeader(title: context.tr('skills')),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    for (final skill in state.skills)
                      Chip(label: Text(skill.name(isArabic))),
                  ],
                ),
              ],
              if (state.portfolio.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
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
                          Text(item.description!),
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
              ],
              const SizedBox(height: AppSpacing.md),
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
                        style:
                            const TextStyle(color: AppColors.textSecondary),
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
                                  const Icon(
                                    Icons.star_rounded,
                                    size: 16,
                                    color: AppColors.warning,
                                  ),
                                  Text('${review.rating}'),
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
                                  style:
                                      Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ],
                          ),
                        ),
                    ],
                  );
                },
              ),
            ],
          );
        },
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
