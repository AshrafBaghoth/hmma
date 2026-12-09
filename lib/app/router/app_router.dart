import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/localization/app_localizations.dart';
import '../../features/ai_assistant/domain/entities/ai_entities.dart';
import '../../features/ai_assistant/presentation/pages/ai_chat_page.dart';
import '../../features/ai_assistant/presentation/pages/ai_home_page.dart';
import '../../features/auth/domain/entities/app_user.dart';
import '../../features/auth/presentation/cubit/auth_cubit.dart';
import '../../features/auth/presentation/cubit/auth_state.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/auth/presentation/pages/onboarding_page.dart';
import '../../features/auth/presentation/pages/register_page.dart';
import '../../features/auth/presentation/pages/splash_page.dart';
import '../../features/deliveries/presentation/pages/submit_delivery_page.dart';
import '../../features/home/presentation/pages/home_page.dart';
import '../../features/messaging/domain/entities/conversation.dart';
import '../../features/messaging/presentation/pages/chat_page.dart';
import '../../features/messaging/presentation/pages/conversations_page.dart';
import '../../features/profiles/presentation/pages/edit_profile_page.dart';
import '../../features/profiles/presentation/pages/profile_page.dart';
import '../../features/profiles/presentation/pages/public_profile_page.dart';
import '../../features/proposals/presentation/pages/proposals_page.dart';
import '../../features/reviews/presentation/pages/review_form_page.dart';
import '../../features/tasks/presentation/pages/create_task_page.dart';
import '../../features/tasks/presentation/pages/task_details_page.dart';
import '../../features/tasks/presentation/pages/tasks_page.dart';
import 'main_shell.dart';

const _authRoutes = {'/onboarding', '/login', '/register'};

GoRouter createAppRouter(AuthCubit authCubit) {
  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: GoRouterRefreshStream(authCubit.stream),
    redirect: (context, state) {
      final auth = authCubit.state;
      final location = state.matchedLocation;
      final onSplash = location == '/splash';
      final onAuthRoute = _authRoutes.contains(location);

      if (auth is AuthUnknown || auth is AuthChecking) {
        return onSplash ? null : '/splash';
      }
      if (auth is AuthAuthenticated) {
        return onSplash || onAuthRoute ? '/app/home' : null;
      }
      if (auth is AuthLoading) return null;
      if (onAuthRoute) return null;
      return '/onboarding';
    },
    errorBuilder: (context, state) => Scaffold(
      body: Center(
        child: Text(
          AppLocalizations.of(context).t('error'),
          style: const TextStyle(color: Color(0xFFDC2626)),
        ),
      ),
    ),
    routes: [
      GoRoute(path: '/splash', builder: (context, state) => const SplashPage()),
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingPage(),
      ),
      GoRoute(path: '/login', builder: (context, state) => const LoginPage()),
      GoRoute(
        path: '/register',
        builder: (context, state) => RegisterPage(
          role: UserRole.fromValue(state.uri.queryParameters['role']),
        ),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            MainShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/app/home',
                builder: (context, state) => const HomePage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/app/tasks',
                builder: (context, state) => const TasksPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/app/messages',
                builder: (context, state) => const ConversationsPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/app/ai',
                builder: (context, state) => const AiHomePage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/app/profile',
                builder: (context, state) => const ProfilePage(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/app/task/create',
        builder: (context, state) => const CreateTaskPage(),
      ),
      GoRoute(
        path: '/app/task/:id',
        builder: (context, state) =>
            TaskDetailsPage(taskId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/app/task/:id/proposals',
        builder: (context, state) =>
            ProposalsPage(taskId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/app/task/:id/deliver',
        builder: (context, state) =>
            SubmitDeliveryPage(taskId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/app/task/:id/review',
        builder: (context, state) => ReviewFormPage(
          taskId: state.pathParameters['id']!,
          revieweeUserId: state.uri.queryParameters['reviewee'] ?? '',
        ),
      ),
      GoRoute(
        path: '/app/chat/:id',
        builder: (context, state) => ChatPage(
          conversationId: state.pathParameters['id']!,
          conversation: state.extra is Conversation
              ? state.extra as Conversation
              : null,
        ),
      ),
      GoRoute(
        path: '/app/ai/chat',
        builder: (context, state) {
          final conversation = state.extra is AiConversation
              ? state.extra as AiConversation
              : null;
          return AiChatPage(
            assistantType: AssistantType.fromValue(
              state.uri.queryParameters['assistant'],
            ),
            conversation: conversation,
            taskId: state.uri.queryParameters['taskId'] ?? conversation?.taskId,
            taskTitle: state.uri.queryParameters['taskTitle'],
          );
        },
      ),
      GoRoute(
        path: '/app/profile/edit',
        builder: (context, state) => const EditProfilePage(),
      ),
      GoRoute(
        path: '/app/user/:id',
        builder: (context, state) =>
            PublicProfilePage(userId: state.pathParameters['id']!),
      ),
    ],
  );
}

class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<dynamic> stream) {
    _subscription = stream.asBroadcastStream().listen((_) => notifyListeners());
  }

  late final StreamSubscription<dynamic> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
