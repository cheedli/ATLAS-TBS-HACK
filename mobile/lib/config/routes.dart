import 'package:go_router/go_router.dart';
import '../models/notification_item.dart';
import '../providers/user_provider.dart';
import '../screens/onboarding/onboarding_screen.dart';
import '../screens/shell/app_shell.dart';
import '../screens/home/home_screen.dart';
import '../screens/discover/discover_screen.dart';
import '../screens/applications/applications_screen.dart';
import '../screens/interview/interview_screen.dart';
import '../screens/chat/chat_screen.dart';
import '../screens/notifications/notifications_screen.dart';
import '../screens/notifications/notification_detail_screen.dart';
import '../screens/settings/settings_screen.dart';

GoRouter createRouter({required UserProvider userProvider}) {
  return GoRouter(
    initialLocation: userProvider.isLoggedIn ? '/home' : '/onboarding',
    refreshListenable: userProvider,
    redirect: (context, state) {
      final isLoggedIn = userProvider.isLoggedIn;
      final path = state.uri.path;
      final isOnboarding = path == '/onboarding';

      if (!isLoggedIn && !isOnboarding) return '/onboarding';
      if (isLoggedIn && isOnboarding) return '/home';
      return null;
    },
    routes: [
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AppShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/discover',
                builder: (context, state) => const DiscoverScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/applications',
                builder: (context, state) => const ApplicationsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/interview',
                builder: (context, state) => const InterviewScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/chat',
                builder: (context, state) => const ChatScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/notifications',
                builder: (context, state) => const NotificationsScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/notification-detail',
        builder: (context, state) {
          final notification = state.extra as NotificationItem;
          return NotificationDetailScreen(notification: notification);
        },
      ),
    ],
  );
}
