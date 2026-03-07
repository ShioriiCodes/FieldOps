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

  /// Sign up with email and password. Creates auth user; profile row in public.users when permitted.
  /// If permission denied on users table, registration still succeeds; profile will load from auth fallback on login.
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
      try {
        await _upsertUserProfile(
          id: res.user!.id,
          email: res.user!.email ?? email,
          name: name,
          role: role,
        );
      } on PostgrestException catch (e) {
        final codeStr = e.code?.toString() ?? '';
        final isPermissionDenied = codeStr == '42501' ||
            codeStr == '403' ||
            e.message.contains('42501') ||
            e.message.toLowerCase().contains('permission denied');
        if (!isPermissionDenied) rethrow;
        // Permission denied on users table: auth user is created; profile will use auth fallback on login.
      }
    }
    return res;
  }

  /// Sign in with email and password.
  /// Ensures a row exists in public.users when missing; skips if profile exists or if DB permission denied (app still works via auth fallback).
  Future<AuthResponse> signIn({required String email, required String password}) async {
    final res = await _client.auth.signInWithPassword(email: email, password: password);
    if (res.user == null) return res;
    try {
      final existing = await getUserProfile(res.user!.id);
      if (existing == null) {
        try {
          await _upsertUserProfile(
            id: res.user!.id,
            email: res.user!.email ?? email,
            name: res.user!.userMetadata?['name'] as String?,
            role: UserRole.fromString(res.user!.userMetadata?['role'] as String?),
          );
        } on PostgrestException catch (e) {
          if (e.code != '23505' || !e.message.contains('users_email_key')) rethrow;
          await _linkProfileToCurrentUser(
            email: res.user!.email ?? email,
            currentUserId: res.user!.id,
          );
        }
      }
    } on PostgrestException catch (e) {
      final codeStr = e.code?.toString() ?? '';
      final isPermissionDenied = codeStr == '42501' ||
          codeStr == '403' ||
          e.message.contains('42501') ||
          e.message.toLowerCase().contains('permission denied');
      if (!isPermissionDenied) rethrow;
      // Permission denied on users table: sign-in still succeeds; profile will load from auth fallback.
    }
    return res;
  }

  /// Sign out.
  Future<void> signOut() => _client.auth.signOut();

  /// Fetch user profile from `public.users` by user id.
  Future<UserModel?> getUserProfile(String userId) async {
    final res = await _client
        .from(SupabaseConstants.tableUsers)
        .select()
        .eq(SupabaseConstants.colId, userId)
        .maybeSingle();
    if (res == null) return null;
    return UserModel.fromJson(Map<String, dynamic>.from(res));
  }

  /// Fetch user profile by email. Use when profile by id is null (e.g. after duplicate-email link).
  Future<UserModel?> getUserProfileByEmail(String email) async {
    if (email.isEmpty) return null;
    final res = await _client
        .from(SupabaseConstants.tableUsers)
        .select()
        .eq(SupabaseConstants.colEmail, email)
        .maybeSingle();
    if (res == null) return null;
    return UserModel.fromJson(Map<String, dynamic>.from(res));
  }

  /// Link existing profile row (by email) to current auth user so lookups by id succeed.
  /// Call after duplicate-email on insert. Gets old row by email, reassigns jobs to current user, then updates row id.
  Future<void> _linkProfileToCurrentUser({
    required String email,
    required String currentUserId,
  }) async {
    try {
      final row = await _client
          .from(SupabaseConstants.tableUsers)
          .select(SupabaseConstants.colId)
          .eq(SupabaseConstants.colEmail, email)
          .maybeSingle();
      if (row == null) return;
      final oldId = row[SupabaseConstants.colId] as String?;
      if (oldId == null || oldId == currentUserId) return;
      await _client
          .from(SupabaseConstants.tableJobs)
          .update({SupabaseConstants.colAssignedTo: currentUserId})
          .eq(SupabaseConstants.colAssignedTo, oldId);
      await _client
          .from(SupabaseConstants.tableUsers)
          .update({SupabaseConstants.colId: currentUserId})
          .eq(SupabaseConstants.colId, oldId);
    } catch (_) {
      // If RLS or FK blocks the update, profile will still load via getUserProfileByEmail fallback.
    }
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
