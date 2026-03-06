import 'package:supabase_flutter/supabase_flutter.dart';

/// Initializes and exposes Supabase client.
/// Call [SupabaseService.initialize] from main() before runApp.
class SupabaseService {
  SupabaseService._();

  static Future<void> initialize({
    required String url,
    required String anonKey,
  }) async {
    await Supabase.initialize(
      url: url,
      anonKey: anonKey,
    );
  }

  static SupabaseClient get client => Supabase.instance.client;

  static GoTrueClient get auth => client.auth;
}
