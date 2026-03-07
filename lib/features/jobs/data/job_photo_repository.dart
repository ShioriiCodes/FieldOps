import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/supabase_constants.dart';
import '../../../../core/services/supabase_service.dart';
import '../models/job_photo_model.dart';

/// Handles job photo uploads to Supabase Storage and job_photos table.
class JobPhotoRepository {
  JobPhotoRepository() : _client = SupabaseService.client;

  final SupabaseClient _client;

  /// Uploads [image] for job [jobId] with [type] ('before' or 'after').
  /// Storage path: job_photos/{jobId}/{timestamp}.jpg
  /// Returns the created [JobPhotoModel].
  Future<JobPhotoModel> uploadPhoto(
    File image,
    String jobId,
    String type,
  ) async {
    if (_client.auth.currentUser == null) {
      throw Exception('Not authenticated');
    }

    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final storagePath = '$jobId/$timestamp.jpg';

    await _client.storage
        .from(SupabaseConstants.bucketJobPhotos)
        .upload(
          storagePath,
          image,
          fileOptions: const FileOptions(upsert: true),
        );

    final imageUrl = _client.storage
        .from(SupabaseConstants.bucketJobPhotos)
        .getPublicUrl(storagePath);

    final res = await _client
        .from(SupabaseConstants.tableJobPhotos)
        .insert({
          SupabaseConstants.colJobId: jobId,
          SupabaseConstants.colImageUrl: imageUrl,
          SupabaseConstants.colType: type,
        })
        .select()
        .single();

    return JobPhotoModel.fromJson(Map<String, dynamic>.from(res));
  }

  /// Fetches all photos for a job.
  Future<List<JobPhotoModel>> getPhotosForJob(String jobId) async {
    final res = await _client
        .from(SupabaseConstants.tableJobPhotos)
        .select()
        .eq(SupabaseConstants.colJobId, jobId)
        .order(SupabaseConstants.colCreatedAt, ascending: false);

    return (res as List)
        .map((e) => JobPhotoModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }
}
