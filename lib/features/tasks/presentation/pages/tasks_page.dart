import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/config/app_categories.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../auth/presentation/cubit/auth_state.dart';
import '../cubit/tasks_cubit.dart';
import '../widgets/task_card.dart';

class TasksPage extends StatelessWidget {
  const TasksPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<TasksCubit>(),
      child: const _TasksView(),
    );
  }
}

class _TasksView extends StatefulWidget {
  const _TasksView();

  @override
  State<_TasksView> createState() => _TasksViewState();
}

class _TasksViewState extends State<_TasksView> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final state = context.read<AuthCubit>().state;
      if (state is AuthAuthenticated) {
        final cubit = context.read<TasksCubit>();
        if (state.user.isTalent) {
          cubit.loadOpen();
        } else {
          cubit.loadBusiness(state.user.userId);
        }
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = context.select<AuthCubit, AppUser?>((cubit) {
      final state = cubit.state;
      return state is AuthAuthenticated ? state.user : null;
    });
    final isBusiness = user?.isBusinessOwner ?? false;
    final isArabic = context.isRtl;

    return Scaffold(
      appBar: AppBar(
        title: Text(isBusiness ? context.tr('myTasks') : context.tr('explore')),
      ),
      floatingActionButton: isBusiness
          ? FloatingActionButton.extended(
              onPressed: () => context.push('/app/task/create'),
              icon: const Icon(Icons.add_rounded),
              label: Text(context.tr('postTask')),
            )
          : null,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final isDesktop = width >= 1200;
          final isTablet = width >= 768 && width < 1200;
          final horizontal = isDesktop ? AppSpacing.xl : AppSpacing.md;
          final crossAxisCount = isDesktop ? 2 : (isTablet ? 2 : 1);

          return Column(
            children: [
              if (!isBusiness)
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    horizontal,
                    AppSpacing.sm,
                    horizontal,
                    AppSpacing.sm,
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 720),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextField(
                        controller: _searchController,
                        textInputAction: TextInputAction.search,
                        onSubmitted: (value) =>
                            context.read<TasksCubit>().search(value),
                        decoration: InputDecoration(
                          hintText: context.tr('search'),
                          prefixIcon: const Icon(Icons.search_rounded, size: 20),
                          suffixIcon: IconButton(
                            icon: const Icon(Icons.close_rounded, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              context.read<TasksCubit>().search('');
                            },
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              SizedBox(
                height: 44,
                child: BlocBuilder<TasksCubit, TasksState>(
                  builder: (context, state) {
                    return ListView(
                      scrollDirection: Axis.horizontal,
                      padding: EdgeInsets.symmetric(horizontal: horizontal),
                      children: [
                        Padding(
                          padding: const EdgeInsetsDirectional.only(end: AppSpacing.sm),
                          child: ChoiceChip(
                            selected: state.category == null,
                            label: Text(context.tr('all')),
                            onSelected: (_) =>
                                context.read<TasksCubit>().filterCategory(null),
                          ),
                        ),
                        for (final category in AppCategories.all)
                          Padding(
                            padding:
                                const EdgeInsetsDirectional.only(end: AppSpacing.sm),
                            child: ChoiceChip(
                              selected: state.category == category.value,
                              label: Text(category.label(isArabic)),
                              onSelected: (_) => context
                                  .read<TasksCubit>()
                                  .filterCategory(category.value),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
              Expanded(
                child: BlocBuilder<TasksCubit, TasksState>(
                  builder: (context, state) {
                    if (state.loading && state.tasks.isEmpty) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (state.error != null && state.tasks.isEmpty) {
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
                                onPressed: () =>
                                    context.read<TasksCubit>().refresh(),
                                child: Text(context.tr('retry')),
                              ),
                            ],
                          ),
                        ),
                      );
                    }
                    if (state.tasks.isEmpty) {
                      return RefreshIndicator(
                        onRefresh: () => context.read<TasksCubit>().refresh(),
                        child: ListView(
                          children: [
                            SizedBox(
                              height: 360,
                              child: AppEmptyState(
                                title: context.tr('noTasks'),
                                subtitle: context.tr('emptyState'),
                                icon: Icons.work_outline_rounded,
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    return RefreshIndicator(
                      onRefresh: () => context.read<TasksCubit>().refresh(),
                      child: CustomScrollView(
                        slivers: [
                          SliverPadding(
                            padding: EdgeInsets.fromLTRB(
                              horizontal,
                              AppSpacing.sm,
                              horizontal,
                              AppSpacing.major,
                            ),
                            sliver: crossAxisCount == 1
                                ? SliverList.separated(
                                    itemCount: state.tasks.length,
                                    separatorBuilder: (_, __) =>
                                        const SizedBox(height: AppSpacing.ms),
                                    itemBuilder: (context, index) {
                                      final task = state.tasks[index];
                                      return TaskCard(
                                        task: task,
                                        showStatus: isBusiness,
                                        onTap: () => context
                                            .push('/app/task/${task.id}'),
                                      );
                                    },
                                  )
                                : SliverGrid(
                                    delegate: SliverChildBuilderDelegate(
                                      (context, index) {
                                        final task = state.tasks[index];
                                        return TaskCard(
                                          task: task,
                                          showStatus: isBusiness,
                                          onTap: () => context
                                              .push('/app/task/${task.id}'),
                                        );
                                      },
                                      childCount: state.tasks.length,
                                    ),
                                    gridDelegate:
                                        SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: crossAxisCount,
                                      mainAxisSpacing: AppSpacing.ms,
                                      crossAxisSpacing: AppSpacing.ms,
                                      mainAxisExtent: 170,
                                    ),
                                  ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
