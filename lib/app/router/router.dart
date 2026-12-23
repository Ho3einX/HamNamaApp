import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/services/deep_links.dart';
import '../../core/services/providers.dart';
import '../../core/storage/preferences.dart';
import '../../features/authentication/presentation/banned_screen.dart';
import '../../features/authentication/presentation/otp_screen.dart';
import '../../features/authentication/presentation/phone_screen.dart';
import '../../features/authentication/presentation/profile_completion_screen.dart';
import '../../features/authentication/presentation/session_controller.dart';
import '../../features/categories/presentation/categories_screen.dart';
import '../../features/favorites/presentation/favorites_screen.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/movie_details/presentation/comments_screen.dart';
import '../../features/movie_details/presentation/movie_details_screen.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../../features/onboarding/presentation/splash_screen.dart';
import '../../features/profile/presentation/edit_profile_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/profile/presentation/sessions_screen.dart';
import '../../features/room_creation/presentation/create_room_screen.dart';
import '../../features/room_lobby/presentation/invite_screen.dart';
import '../../features/room_lobby/presentation/room_screen.dart';
import '../../features/rooms/presentation/rooms_hub_screen.dart';
import '../../features/search/presentation/search_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/subscriptions/presentation/card_to_card_screen.dart';
import '../../features/subscriptions/presentation/payments_history_screen.dart';
import '../../features/subscriptions/presentation/plans_screen.dart';
import 'app_shell.dart';
import 'transitions.dart';

abstract final class Routes {
  static const splash = '/splash';
  static const onboarding = '/onboarding';
  static const phone = '/auth/phone';
  static const otp = '/auth/otp';
  static const profileSetup = '/auth/profile';
  static const banned = '/banned';
  static const home = '/home';
  static const search = '/search';
  static const rooms = '/rooms';
  static const profile = '/profile';
  static const favorites = '/favorites';
  static const categories = '/categories';
  static const settings = '/settings';
  static const sessions = '/settings/sessions';
  static const editProfile = '/profile/edit';
  static const plans = '/subscriptions';
  static const payments = '/subscriptions/payments';
  static const room = '/room';
  static String movie(String id) => '/movie/$id';
  static String comments(String id) => '/movie/$id/comments';
  static String invite(String token) => '/invite/$token';
  static String createRoom(String movieId, {String? mediaId}) =>
      Uri(path: '/room/create', queryParameters: {'movieId': movieId, 'mediaId': ?mediaId}).toString();
  static String cardToCard(String planId) => '/subscriptions/card/$planId';
}

final _rootKey = GlobalKey<NavigatorState>(debugLabel: 'root');

/// Bridges Riverpod state to GoRouter's refreshListenable.
class _RouterRefresh extends ChangeNotifier {
  _RouterRefresh(Ref ref) {
    ref.listen(sessionProvider, (_, _) => notifyListeners());
    ref.listen(pendingInviteProvider, (_, _) => notifyListeners());
  }
}

final routerProvider = Provider<GoRouter>((ref) {
  ref.watch(deepLinkServiceProvider);
  final refresh = _RouterRefresh(ref);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    navigatorKey: _rootKey,
    initialLocation: Routes.splash,
    refreshListenable: refresh,
    debugLogDiagnostics: false,
    redirect: (context, state) {
      final session = ref.read(sessionProvider);
      final loc = state.matchedLocation;
      final isAuthRoute = loc.startsWith('/auth') || loc == Routes.onboarding;
      switch (session) {
        case SessionLoading():
          return loc == Routes.splash ? null : Routes.splash;
        case Banned():
          return loc == Routes.banned ? null : Routes.banned;
        case SignedOut():
          if (loc.startsWith('/invite/')) {
            // remember the invitation and continue after login
            ref.read(pendingInviteProvider.notifier).set(state.pathParameters['token']);
          }
          if (isAuthRoute) return null;
          final onboarded = ref.read(preferencesProvider).getBool(Preferences.onboardingDone) ?? false;
          return onboarded ? Routes.phone : Routes.onboarding;
        case NeedsProfile():
          return loc == Routes.profileSetup ? null : Routes.profileSetup;
        case SignedIn():
          final pending = ref.read(pendingInviteProvider);
          if (pending != null) {
            ref.read(pendingInviteProvider.notifier).take();
            return Routes.invite(pending);
          }
          if (isAuthRoute || loc == Routes.splash || loc == Routes.banned) return Routes.home;
          return null;
      }
    },
    routes: [
      GoRoute(path: Routes.splash, builder: (_, _) => const SplashScreen()),
      GoRoute(path: Routes.onboarding, pageBuilder: (_, s) => fadePage(s, const OnboardingScreen())),
      GoRoute(path: Routes.phone, pageBuilder: (_, s) => fadePage(s, const PhoneScreen())),
      GoRoute(path: Routes.otp, pageBuilder: (_, s) => slidePage(s, OtpScreen(phone: s.extra as String? ?? ''))),
      GoRoute(path: Routes.profileSetup, pageBuilder: (_, s) => fadePage(s, const ProfileCompletionScreen())),
      GoRoute(path: Routes.banned, builder: (_, _) => const BannedScreen()),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(shell: shell),
        branches: [
          StatefulShellBranch(routes: [GoRoute(path: Routes.home, builder: (_, _) => const HomeScreen())]),
          StatefulShellBranch(
            routes: [GoRoute(path: Routes.search, builder: (_, s) => SearchScreen(initialQuery: s.uri.queryParameters['q']))],
          ),
          StatefulShellBranch(routes: [GoRoute(path: Routes.rooms, builder: (_, _) => const RoomsHubScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: Routes.profile, builder: (_, _) => const ProfileScreen())]),
        ],
      ),
      GoRoute(
        parentNavigatorKey: _rootKey,
        path: '/movie/:id',
        pageBuilder: (_, s) => slidePage(s, MovieDetailsScreen(movieId: s.pathParameters['id']!, heroTag: s.extra as String?)),
        routes: [
          GoRoute(
            parentNavigatorKey: _rootKey,
            path: 'comments',
            pageBuilder: (_, s) => slidePage(s, CommentsScreen(movieId: s.pathParameters['id']!)),
          ),
        ],
      ),
      GoRoute(parentNavigatorKey: _rootKey, path: Routes.favorites, pageBuilder: (_, s) => slidePage(s, const FavoritesScreen())),
      GoRoute(parentNavigatorKey: _rootKey, path: Routes.categories, pageBuilder: (_, s) => slidePage(s, const CategoriesScreen())),
      GoRoute(
        parentNavigatorKey: _rootKey,
        path: '/room/create',
        pageBuilder: (_, s) => slidePage(s, CreateRoomScreen(movieId: s.uri.queryParameters['movieId'], mediaId: s.uri.queryParameters['mediaId'])),
      ),
      GoRoute(parentNavigatorKey: _rootKey, path: Routes.room, pageBuilder: (_, s) => fadePage(s, const RoomScreen())),
      // https://host/room/<token> (when delivered by the platform router) -> invite landing
      GoRoute(parentNavigatorKey: _rootKey, path: '/room/:token', redirect: (_, s) => Routes.invite(s.pathParameters['token']!)),
      GoRoute(
        parentNavigatorKey: _rootKey,
        path: '/invite/:token',
        pageBuilder: (_, s) => slidePage(s, InviteScreen(token: s.pathParameters['token']!)),
      ),
      GoRoute(parentNavigatorKey: _rootKey, path: Routes.plans, pageBuilder: (_, s) => slidePage(s, const PlansScreen())),
      GoRoute(parentNavigatorKey: _rootKey, path: Routes.payments, pageBuilder: (_, s) => slidePage(s, const PaymentsHistoryScreen())),
      GoRoute(
        parentNavigatorKey: _rootKey,
        path: '/subscriptions/card/:planId',
        pageBuilder: (_, s) => slidePage(s, CardToCardScreen(planId: s.pathParameters['planId']!)),
      ),
      GoRoute(parentNavigatorKey: _rootKey, path: Routes.settings, pageBuilder: (_, s) => slidePage(s, const SettingsScreen())),
      GoRoute(parentNavigatorKey: _rootKey, path: Routes.sessions, pageBuilder: (_, s) => slidePage(s, const SessionsScreen())),
      GoRoute(parentNavigatorKey: _rootKey, path: Routes.editProfile, pageBuilder: (_, s) => slidePage(s, const EditProfileScreen())),
    ],
  );
});
