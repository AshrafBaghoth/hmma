import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/appwrite/appwrite_service.dart';
import '../../../../core/widgets/app_avatar.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../auth/presentation/cubit/auth_state.dart';
import '../../../tasks/presentation/cubit/tasks_cubit.dart';
import '../../../tasks/presentation/widgets/task_card.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<TasksCubit>(),
      child: const _HomeView(),
    );
  }
}

class _HomeView extends StatefulWidget {
  const _HomeView();

  @override
  State<_HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<_HomeView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthCubit>().state;
      if (auth is AuthAuthenticated) {
        final cubit = context.read<TasksCubit>();
        if (auth.user.isTalent) {
          cubit.loadOpen();
        } else {
          cubit.loadBusiness(auth.user.userId);
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = context.select<AuthCubit, AppUser?>((cubit) {
      final state = cubit.state;
      return state is AuthAuthenticated ? state.user : null;
    });
    final isTalent = user?.isTalent ?? true;

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final isDesktop = width >= 1200;
            final isTablet = width >= 768 && width < 1200;
            final horizontal = isDesktop ? AppSpacing.xl : AppSpacing.md;

            return RefreshIndicator(
              onRefresh: () async => context.read<TasksCubit>().refresh(),
              child: CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      horizontal,
                      AppSpacing.md,
                      horizontal,
                      AppSpacing.xl,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _HomeHeader(user: user),
                          const SizedBox(height: AppSpacing.lg),
                          if (isDesktop || isTablet)
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  flex: 3,
                                  child: _HeroCard(isTalent: isTalent),
                                ),
                                const SizedBox(width: AppSpacing.md),
                                Expanded(
                                  flex: 2,
                                  child: _AiBanner(
                                    title: context.tr('aiAssistant'),
                                    subtitle: context.tr('aiSubtitle'),
                                    onTap: () => context.go('/app/ai'),
                                  ),
                                ),
                              ],
                            )
                          else ...[
                            _HeroCard(isTalent: isTalent),
                            const SizedBox(height: AppSpacing.md),
                            _AiBanner(
                              title: context.tr('aiAssistant'),
                              subtitle: context.tr('aiSubtitle'),
                              onTap: () => context.go('/app/ai'),
                            ),
                          ],
                          const SizedBox(height: AppSpacing.section),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  isTalent
                                      ? context.tr('explore')
                                      : context.tr('myTasks'),
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                              ),
                              TextButton(
                                onPressed: () => context.go('/app/tasks'),
                                child: Text(context.tr('viewDetails')),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.sm),
                        ],
                      ),
                    ),
                  ),
                  BlocBuilder<TasksCubit, TasksState>(
                    builder: (context, state) {
                      if (state.loading && state.tasks.isEmpty) {
                        return const SliverFillRemaining(
                          hasScrollBody: false,
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }
                      if (state.error != null && state.tasks.isEmpty) {
                        return SliverPadding(
                          padding: EdgeInsets.symmetric(horizontal: horizontal),
                          sliver: SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: AppSpacing.lg,
                              ),
                              child: Text(
                                state.error!,
                                textAlign: TextAlign.center,
                                style: const TextStyle(color: AppColors.error),
                              ),
                            ),
                          ),
                        );
                      }
                      final tasks = state.tasks.take(isDesktop ? 6 : 4).toList();
                      if (tasks.isEmpty) {
                        return SliverPadding(
                          padding: EdgeInsets.symmetric(horizontal: horizontal),
                          sliver: SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: AppSpacing.xl,
                              ),
                              child: Text(
                                context.tr('noTasks'),
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                          ),
                        );
                      }

                      if (isDesktop || isTablet) {
                        final crossAxisCount = isDesktop ? 2 : 2;
                        return SliverPadding(
                          padding: EdgeInsets.fromLTRB(
                            horizontal,
                            0,
                            horizontal,
                            AppSpacing.xl,
                          ),
                          sliver: SliverGrid(
                            delegate: SliverChildBuilderDelegate(
                              (context, index) {
                                final task = tasks[index];
                                return TaskCard(
                                  task: task,
                                  onTap: () =>
                                      context.push('/app/task/${task.id}'),
                                );
                              },
                              childCount: tasks.length,
                            ),
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: crossAxisCount,
                              mainAxisSpacing: AppSpacing.ms,
                              crossAxisSpacing: AppSpacing.ms,
                              mainAxisExtent: 170,
                            ),
                          ),
                        );
                      }

                      return SliverPadding(
                        padding: EdgeInsets.fromLTRB(
                          horizontal,
                          0,
                          horizontal,
                          AppSpacing.xl,
                        ),
                        sliver: SliverList.separated(
                          itemCount: tasks.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: AppSpacing.ms),
                          itemBuilder: (context, index) {
                            final task = tasks[index];
                            return TaskCard(
                              task: task,
                              onTap: () => context.push('/app/task/${task.id}'),
                            );
                          },
                        ),
                      );
                    },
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

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({required this.user});
  final AppUser? user;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        AppAvatar(
          name: user?.fullName ?? '',
          imageUrl: user?.avatarFileId == null
              ? null
              : sl<AppwriteService>().filePreviewUrl(user!.avatarFileId!),
          size: 44,
        ),
        const SizedBox(width: AppSpacing.ms),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr('appName'),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w800,
                    ),
              ),
              if (user != null)
                Text(
                  user!.fullName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                ),
            ],
          ),
        ),
        IconButton(
          onPressed: () => context.go('/app/ai'),
          icon: const Icon(
            Icons.auto_awesome_outlined,
            color: AppColors.primary,
          ),
          tooltip: context.tr('aiAssistant'),
        ),
      ],
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.isTalent});
  final bool isTalent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: AppRadius.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isTalent ? context.tr('talentDesc') : context.tr('businessDesc'),
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppColors.white,
                  fontWeight: FontWeight.w700,
                  height: 1.4,
                ),
          ),
          const SizedBox(height: AppSpacing.md),
          FilledButton(
            onPressed: () {
              if (isTalent) {
                context.go('/app/tasks');
              } else {
                context.push('/app/task/create');
              }
            },
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.white,
              foregroundColor: AppColors.primary,
              minimumSize: const Size(0, 44),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            ),
            child: Text(
              isTalent ? context.tr('explore') : context.tr('postTask'),
            ),
          ),
        ],
      ),
    );
  }
}

class _AiBanner extends StatelessWidget {
  const _AiBanner({
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.primarySoft,
      borderRadius: AppRadius.card,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.card,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              Container(
                height: 44,
                width: 44,
                decoration: const BoxDecoration(
                  color: AppColors.white,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.auto_awesome,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: AppSpacing.ms),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: Theme.of(context).textTheme.titleSmall),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded,
                  color: AppColors.primary),
            ],
          ),
        ),
      ),
    );
  }
}
