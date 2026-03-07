import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/providers/auth_providers.dart';
import '../../features/auth/screens/login_screen.dart';
import '../../features/auth/screens/register_screen.dart';
import '../../features/dashboard/screens/dashboard_screen.dart';
import '../../features/jobs/screens/job_detail_screen.dart';
import '../../features/jobs/screens/job_list_screen.dart';
import '../../features/jobs/screens/map_screen.dart';
import '../../features/jobs/screens/upload_photo_screen.dart';
import '../../features/profile/screens/profile_screen.dart';
import '../../features/splash/splash_screen.dart';

/// Route names for type-safe navigation.
class AppRoutes {
  AppRoutes._();

  static const String splash = '/splash';
  static const String login = '/login';
  static const String register = '/register';
  static const String dashboard = '/dashboard';
  static const String jobs = '/jobs';
  static const String jobDetail = '/jobs/:id';
  static const String jobMap = '/jobs/:id/map';
  static const String uploadPhoto = '/jobs/:id/upload-photo';
  static const String profile = '/profile';
}

/// Provides [GoRouter] that reacts to auth state (redirect and initial location).
final goRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: AppRoutes.splash,
    redirect: (BuildContext context, GoRouterState state) {
      final onSplash = state.matchedLocation == AppRoutes.splash;
      if (onSplash) return null;
      final isAuth = ref.read(currentAuthUserProvider) != null;
      final onAuthRoute =
          state.matchedLocation == AppRoutes.login ||
          state.matchedLocation == AppRoutes.register;
      if (!isAuth && !onAuthRoute) return AppRoutes.login;
      if (isAuth && onAuthRoute) return AppRoutes.dashboard;
      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (_, __) => const SplashScreen(),
      ),
      GoRoute(path: AppRoutes.login, builder: (_, _) => const LoginScreen()),
      GoRoute(
        path: AppRoutes.register,
        builder: (_, _) => const RegisterScreen(),
      ),
      GoRoute(
        path: AppRoutes.dashboard,
        builder: (_, _) => const DashboardScreen(),
      ),
      GoRoute(path: AppRoutes.jobs, builder: (_, _) => const JobListScreen()),
      GoRoute(
        path: '/jobs/:id',
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return JobDetailScreen(jobId: id);
        },
      ),
      GoRoute(
        path: '/jobs/:id/map',
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return MapScreen(jobId: id);
        },
      ),
      GoRoute(
        path: '/jobs/:id/upload-photo',
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return UploadPhotoScreen(jobId: id);
        },
      ),
      GoRoute(
        path: AppRoutes.profile,
        builder: (_, _) => const ProfileScreen(),
      ),
    ],
  );
});

/// Legacy: build router with explicit params (e.g. for tests).
GoRouter createAppRouter({
  required String initialLocation,
  required bool isAuthenticated,
}) {
  return GoRouter(
    initialLocation: initialLocation,
    redirect: (BuildContext context, GoRouterState state) {
      final onAuthRoute =
          state.matchedLocation == AppRoutes.login ||
          state.matchedLocation == AppRoutes.register;
      if (!isAuthenticated && !onAuthRoute) return AppRoutes.login;
      if (isAuthenticated && onAuthRoute) return AppRoutes.dashboard;
      return null;
    },
    routes: _appRoutes,
  );
}

final List<RouteBase> _appRoutes = [
  GoRoute(
    path: AppRoutes.splash,
    builder: (_, __) => const SplashScreen(),
  ),
  GoRoute(path: AppRoutes.login, builder: (_, _) => const LoginScreen()),
  GoRoute(path: AppRoutes.register, builder: (_, _) => const RegisterScreen()),
  GoRoute(
    path: AppRoutes.dashboard,
    builder: (_, _) => const DashboardScreen(),
  ),
  GoRoute(path: AppRoutes.jobs, builder: (_, _) => const JobListScreen()),
  GoRoute(
    path: '/jobs/:id',
    builder: (context, state) {
      final id = state.pathParameters['id']!;
      return JobDetailScreen(jobId: id);
    },
  ),
  GoRoute(
    path: '/jobs/:id/map',
    builder: (context, state) {
      final id = state.pathParameters['id']!;
      return MapScreen(jobId: id);
    },
  ),
  GoRoute(
    path: '/jobs/:id/upload-photo',
    builder: (context, state) {
      final id = state.pathParameters['id']!;
      return UploadPhotoScreen(jobId: id);
    },
  ),
  GoRoute(path: AppRoutes.profile, builder: (_, _) => const ProfileScreen()),
];
