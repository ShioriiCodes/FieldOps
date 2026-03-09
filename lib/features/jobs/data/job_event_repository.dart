import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/supabase_constants.dart';
import '../../../../core/services/supabase_service.dart';
import '../models/job_event_model.dart';

/// Fetches and inserts job timeline events from Supabase `job_events` table.
class JobEventRepository {
  JobEventRepository() : _client = SupabaseService.client;

  final SupabaseClient _client;

  /// Events for a job, newest first.
  Future<List<JobEventModel>> getEvents(String jobId) async {
    final res = await _client
        .from(SupabaseConstants.tableJobEvents)
        .select()
        .eq(SupabaseConstants.colJobId, jobId)
        .order(SupabaseConstants.colCreatedAt, ascending: false);

    return (res as List)
        .map((e) => JobEventModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Inserts a timeline event. [userId] is the current worker (e.g. auth.uid()).
  Future<JobEventModel> insertEvent({
    required String jobId,
    required String userId,
    required JobEventType eventType,
  }) async {
    final res = await _client
        .from(SupabaseConstants.tableJobEvents)
        .insert({
          SupabaseConstants.colJobId: jobId,
          SupabaseConstants.colUserId: userId,
          SupabaseConstants.colEventType: eventType.value,
        })
        .select()
        .single();

    return JobEventModel.fromJson(Map<String, dynamic>.from(res));
  }
}
