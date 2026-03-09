import 'package:supabase_flutter/supabase_flutter.dart';

import '../constants/supabase_constants.dart';
import 'supabase_service.dart';

/// Service for Supabase Realtime subscriptions (e.g. Postgres changes on [jobs]).
class RealtimeService {
  RealtimeService() : _client = SupabaseService.client;

  final SupabaseClient _client;

  static const String _jobsChannelName = 'jobs-changes';

  /// Subscribes to Postgres changes on the [jobs] table for rows where
  /// [SupabaseConstants.colAssignedTo] equals [userId].
  ///
  /// [onJobChange] is called for INSERT, UPDATE, and DELETE events that match
  /// the filter. Call [RealtimeChannel.unsubscribe] on the returned channel
  /// when done (e.g. in [State.dispose]).
  RealtimeChannel subscribeToAssignedJobs({
    required String userId,
    required void Function(PostgresChangePayload payload) onJobChange,
  }) {
    final ch = _client.channel(_jobsChannelName).onPostgresChanges(
      schema: 'public',
      table: SupabaseConstants.tableJobs,
      event: PostgresChangeEvent.all,
      filter: PostgresChangeFilter(
        type: PostgresChangeFilterType.eq,
        column: SupabaseConstants.colAssignedTo,
        value: userId,
      ),
      callback: onJobChange,
    );
    ch.subscribe();
    return ch;
  }
}
