import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/supabase_constants.dart';
import '../../../../core/services/supabase_service.dart';
import '../models/job_model.dart';
import '../models/job_photo_model.dart';

/// Fetches and updates jobs and job photos from Supabase.
/// RLS should restrict workers to jobs where assigned_to = auth.uid().
class JobRepository {
  JobRepository() : _client = SupabaseService.client;

  final SupabaseClient _client;

  /// Jobs assigned to the current user (worker).
  Future<List<JobModel>> getAssignedJobs(String userId) async {
    final res = await _client
        .from(SupabaseConstants.tableJobs)
        .select()
        .eq(SupabaseConstants.colAssignedTo, userId)
        .order(SupabaseConstants.colCreatedAt, ascending: false);

    return (res as List)
        .map((e) => JobModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Single job by id. Returns null if not found or RLS denies.
  Future<JobModel?> getJobById(String jobId) async {
    final res = await _client
        .from(SupabaseConstants.tableJobs)
        .select()
        .eq(SupabaseConstants.colId, jobId)
        .maybeSingle();
    if (res == null) return null;
    return JobModel.fromJson(Map<String, dynamic>.from(res));
  }

  /// Update job status.
  Future<void> updateJobStatus(String jobId, JobStatus status) async {
    await _client.from(SupabaseConstants.tableJobs).update({
      SupabaseConstants.colStatus: status.value,
    }).eq(SupabaseConstants.colId, jobId);
  }

  /// Photos for a job (newest first).
  Future<List<JobPhotoModel>> getJobPhotos(String jobId) async {
    final res = await _client
        .from(SupabaseConstants.tableJobPhotos)
        .select()
        .eq(SupabaseConstants.colJobId, jobId)
        .order(SupabaseConstants.colCreatedAt, ascending: false);

    return (res as List)
        .map((e) => JobPhotoModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Upload photo file to Storage and insert row in job_photos.
  /// [type] is 'before' or 'after'. [fileName] can be unique (e.g. uuid + .jpg).
  Future<JobPhotoModel> uploadJobPhoto({
    required String jobId,
    required String filePath,
    required String type,
    String? fileName,
  }) async {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) throw Exception('Not authenticated');

    final name = fileName ?? '${DateTime.now().millisecondsSinceEpoch}.jpg';
    final storagePath = '$jobId/$type/$name';

    await _client.storage
        .from(SupabaseConstants.bucketJobPhotos)
        .upload(
          storagePath,
          File(filePath),
          fileOptions: const FileOptions(upsert: true),
        );

    final url = _client.storage
        .from(SupabaseConstants.bucketJobPhotos)
        .getPublicUrl(storagePath);

    final res = await _client.from(SupabaseConstants.tableJobPhotos).insert({
      SupabaseConstants.colJobId: jobId,
      SupabaseConstants.colImageUrl: url,
      SupabaseConstants.colType: type,
    }).select().single();

    return JobPhotoModel.fromJson(Map<String, dynamic>.from(res));
  }
}
