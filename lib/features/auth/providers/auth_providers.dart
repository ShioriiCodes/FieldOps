import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/auth_repository.dart';
import '../models/user_model.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(),
);

/// Current Supabase auth state (user or null). Used for redirect and UI.
final authStateProvider = StreamProvider<User?>((ref) {
  final repo = ref.watch(authRepositoryProvider);
  return repo.authStateChanges.map((e) => e.session?.user);
});

/// Effective current user: stream value if present, otherwise persisted session.
/// Supabase's onAuthStateChange may not fire when session is restored from storage on app reopen,
/// so we fall back to currentUser (from currentSession) for correct "already signed in" behavior.
final currentAuthUserProvider = Provider<User?>((ref) {
  final streamValue = ref.watch(authStateProvider).valueOrNull;
  if (streamValue != null) return streamValue;
  return ref.watch(authRepositoryProvider).currentUser;
});

/// Current user profile from `public.users`. Null if not logged in or profile missing.
/// Falls back to profile by email when no row exists for current user id.
/// On permission denied (42501), returns a profile built from auth user so the app still works.
final currentUserProfileProvider = FutureProvider<UserModel?>((ref) async {
  final user = ref.watch(currentAuthUserProvider);
  if (user == null) return null;
  final repo = ref.watch(authRepositoryProvider);
  try {
    final byId = await repo.getUserProfile(user.id);
    if (byId != null) return byId;
    final byEmail = await repo.getUserProfileByEmail(user.email ?? '');
    if (byEmail != null) return byEmail;
  } on PostgrestException catch (e) {
    final codeStr = e.code?.toString() ?? '';
    final isPermissionDenied =
        codeStr == '42501' ||
        codeStr == '403' ||
        e.message.contains('42501') ||
        e.message.toLowerCase().contains('permission denied');
    if (isPermissionDenied) {
      return UserModel(
        id: user.id,
        email: user.email ?? '',
        name: user.userMetadata?['name'] as String?,
        role: UserRole.fromString(user.userMetadata?['role'] as String?),
      );
    }
    rethrow;
  }
  return UserModel(
    id: user.id,
    email: user.email ?? '',
    name: user.userMetadata?['name'] as String?,
    role: _roleFromAuthUser(user),
  );
});

/// Reads role from auth user metadata (user_metadata or app_metadata). Defaults to worker.
UserRole _roleFromAuthUser(User user) {
  final role =
      user.userMetadata?['role'] as String? ??
      user.appMetadata['role'] as String?;
  return UserRole.fromString(role);
}
