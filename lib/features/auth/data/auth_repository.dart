import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/supabase_constants.dart';
import '../../../../core/services/supabase_service.dart';
import '../models/user_model.dart';

/// Handles Supabase Auth and user profile from `public.users`.
class AuthRepository {
  AuthRepository() : _client = SupabaseService.client;

  final SupabaseClient _client;

  User? get currentUser => _client.auth.currentUser;

  Stream<AuthState> get authStateChanges => _client.auth.onAuthStateChange;

  /// Sign up with email and password. Creates auth user; profile row should be created via DB trigger or API.
  Future<AuthResponse> signUp({
    required String email,
    required String password,
    String? name,
    UserRole role = UserRole.worker,
  }) async {
    final res = await _client.auth.signUp(
      email: email,
      password: password,
      data: {'name': name, 'role': role.name},
    );
    if (res.user != null) {
      await _upsertUserProfile(
        id: res.user!.id,
        email: res.user!.email ?? email,
        name: name,
        role: role,
      );
    }
    return res;
  }

  /// Sign in with email and password.
  Future<AuthResponse> signIn({required String email, required String password}) {
    return _client.auth.signInWithPassword(email: email, password: password);
  }

  /// Sign out.
  Future<void> signOut() => _client.auth.signOut();

  /// Fetch user profile from `public.users`.
  Future<UserModel?> getUserProfile(String userId) async {
    final res = await _client
        .from(SupabaseConstants.tableUsers)
        .select()
        .eq(SupabaseConstants.colId, userId)
        .maybeSingle();
    if (res == null) return null;
    return UserModel.fromJson(Map<String, dynamic>.from(res));
  }

  /// Create or update user profile row (for sign-up and profile updates).
  Future<void> _upsertUserProfile({
    required String id,
    required String email,
    String? name,
    UserRole role = UserRole.worker,
  }) async {
    await _client.from(SupabaseConstants.tableUsers).upsert({
      SupabaseConstants.colId: id,
      SupabaseConstants.colEmail: email,
      SupabaseConstants.colName: name,
      SupabaseConstants.colRole: role.name,
    });
  }
}
