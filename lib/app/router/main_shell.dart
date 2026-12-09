import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/widgets/app_bottom_navigation.dart';
import '../../features/auth/presentation/cubit/auth_cubit.dart';
import '../../features/auth/presentation/cubit/auth_state.dart';

class MainShell extends StatelessWidget {
  const MainShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final isTalent = context.select<AuthCubit, bool>((cubit) {
      final state = cubit.state;
      return state is AuthAuthenticated ? state.user.isTalent : true;
    });

    final items = [
      _NavEntry(Icons.home_outlined, Icons.home_rounded, context.tr('home')),
      _NavEntry(
        Icons.work_outline_rounded,
        Icons.work_rounded,
        context.tr(isTalent ? 'explore' : 'myTasks'),
      ),
      _NavEntry(
        Icons.chat_bubble_outline_rounded,
        Icons.chat_bubble_rounded,
        context.tr('messages'),
      ),
      _NavEntry(
        Icons.auto_awesome_outlined,
        Icons.auto_awesome,
        context.tr('ai'),
      ),
      _NavEntry(
        Icons.person_outline_rounded,
        Icons.person_rounded,
        context.tr('profile'),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final isDesktop = width >= 1200;
        final isTablet = width >= 768 && width < 1200;

        if (isDesktop || isTablet) {
          return Scaffold(
            body: Row(
              children: [
                SafeArea(
                  child: Material(
                    color: AppColors.surface,
                    child: Container(
                      decoration: const BoxDecoration(
                        border: Border(
                          right: BorderSide(color: AppColors.border),
                          left: BorderSide(color: AppColors.border),
                        ),
                      ),
                      child: NavigationRail(
                        extended: isDesktop,
                        minExtendedWidth: 220,
                        selectedIndex: navigationShell.currentIndex,
                        onDestinationSelected: (index) => navigationShell.goBranch(
                          index,
                          initialLocation: index == navigationShell.currentIndex,
                        ),
                        labelType: isDesktop
                            ? NavigationRailLabelType.none
                            : NavigationRailLabelType.all,
                        leading: Padding(
                          padding: EdgeInsets.symmetric(
                            vertical: isDesktop ? AppSpacing.lg : AppSpacing.md,
                            horizontal: isDesktop ? AppSpacing.md : 0,
                          ),
                          child: isDesktop
                              ? Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Image.asset(
                                      'assets/icons/hema_wordmark.png',
                                      height: 34,
                                      fit: BoxFit.contain,
                                      semanticLabel: context.tr('appName'),
                                    ),
                                  ],
                                )
                              : Image.asset(
                                  'assets/icons/hema_wordmark.png',
                                  height: 28,
                                  fit: BoxFit.contain,
                                  semanticLabel: context.tr('appName'),
                                ),
                        ),
                        destinations: [
                          for (final item in items)
                            NavigationRailDestination(
                              icon: Icon(item.icon),
                              selectedIcon: Icon(item.selectedIcon),
                              label: Text(item.label),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: ColoredBox(
                    color: AppColors.background,
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1280),
                        child: navigationShell,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        return Scaffold(
          body: navigationShell,
          bottomNavigationBar: AppBottomNavigation(
            currentIndex: navigationShell.currentIndex,
            onTap: (index) => navigationShell.goBranch(
              index,
              initialLocation: index == navigationShell.currentIndex,
            ),
            items: [
              for (final item in items)
                AppNavItem(icon: item.icon, label: item.label),
            ],
          ),
        );
      },
    );
  }
}

class _NavEntry {
  const _NavEntry(this.icon, this.selectedIcon, this.label);
  final IconData icon;
  final IconData selectedIcon;
  final String label;
}
