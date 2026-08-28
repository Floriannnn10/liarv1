import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import '../features/splash/splash_screen.dart';
import '../features/auth/auth_screen.dart';
import '../features/home/home_screen.dart';
import '../features/gameplay/gameplay_screen.dart';
import '../features/room/room_screen.dart';
import '../features/matchmaking/matchmaking_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/leaderboard/leaderboard_screen.dart';
import '../features/store/store_screen.dart';
import '../features/customization/customization_screen.dart';
import '../features/friends/friends_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/inventory/inventory_screen.dart';
import '../features/results/results_screen.dart';

import '../services/auth_service.dart';


final appRouter = GoRouter(
  initialLocation: '/splash',

  routes: [
    GoRoute(
      path: '/splash',
      builder: (context, state) => const SplashScreen(),
    ),
    GoRoute(
      path: '/auth',
      builder: (context, state) => const AuthScreen(),
    ),
    GoRoute(
      path: '/home',
      builder: (context, state) => const HomeScreen(),
    ),
    GoRoute(
      path: '/gameplay',
      builder: (context, state) {
        final roomId = state.uri.queryParameters['roomId'];
        return GameplayScreen(roomId: roomId);
      },
    ),
    GoRoute(
      path: '/room',
      builder: (context, state) {
        final roomId = state.uri.queryParameters['roomId'];
        return RoomScreen(roomId: roomId);
      },
    ),
    GoRoute(
      path: '/matchmaking',
      builder: (context, state) => const MatchmakingScreen(),
    ),
    GoRoute(
      path: '/profile',
      redirect: (context, state) {
        if (AuthService().isGuest) {
          return '/auth';
        }
        return null;
      },
      builder: (context, state) => const ProfileScreen(),
    ),
    GoRoute(
      path: '/leaderboard',
      builder: (context, state) => const LeaderboardScreen(),
    ),
    GoRoute(
      path: '/store',
      builder: (context, state) => const StoreScreen(),
    ),
    GoRoute(
      path: '/customization',
      builder: (context, state) => const CustomizationScreen(),
    ),
    GoRoute(
      path: '/friends',
      builder: (context, state) => const FriendsScreen(),
    ),
    GoRoute(
      path: '/settings',
      builder: (context, state) => const SettingsScreen(),
    ),
    GoRoute(
      path: '/inventory',
      builder: (context, state) => const InventoryScreen(),
    ),
    GoRoute(
      path: '/results',
      builder: (context, state) {
        final isVictory = state.uri.queryParameters['victory'] == 'true';
        return ResultsScreen(isVictory: isVictory);
      },
    ),
  ],
);


class FadePageTransition extends Page<void> {
  final Widget child;

  FadePageTransition({required this.child}) : super(key: ValueKey(child));

  @override
  Route<void> createRoute(BuildContext context) {
    return PageRouteBuilder(
      settings: this,
      pageBuilder: (context, animation, secondaryAnimation) => child,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return FadeTransition(opacity: animation, child: child);
      },
    );
  }
}
