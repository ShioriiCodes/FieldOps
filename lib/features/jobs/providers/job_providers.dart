import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/auth_providers.dart';
import '../data/job_event_repository.dart';
import '../data/job_photo_repository.dart';
import '../data/job_repository.dart';
import '../models/job_event_model.dart';
import '../models/job_model.dart';
import '../models/job_photo_model.dart';

final jobRepositoryProvider = Provider<JobRepository>((ref) => JobRepository());

final jobPhotoRepositoryProvider =
    Provider<JobPhotoRepository>((ref) => JobPhotoRepository());

final jobEventRepositoryProvider =
    Provider<JobEventRepository>((ref) => JobEventRepository());

/// Jobs assigned to the current user (workers only; admin is on website).
final assignedJobsProvider = FutureProvider<List<JobModel>>((ref) async {
  final user = ref.watch(currentAuthUserProvider);
  if (user == null) return [];
  final repo = ref.watch(jobRepositoryProvider);
  return repo.getAssignedJobs(user.id);
});

/// Single job by id.
final jobDetailProvider =
    FutureProvider.family<JobModel?, String>((ref, jobId) async {
  final repo = ref.watch(jobRepositoryProvider);
  return repo.getJobById(jobId);
});

/// Job photos for a job. Use ref.invalidate(jobPhotosProvider(jobId)) after upload.
final jobPhotosProvider =
    FutureProvider.family<List<JobPhotoModel>, String>((ref, jobId) async {
  final repo = ref.watch(jobRepositoryProvider);
  return repo.getJobPhotos(jobId);
});

/// Job timeline events. Use ref.invalidate(jobEventsProvider(jobId)) after inserting an event.
final jobEventsProvider =
    FutureProvider.family<List<JobEventModel>, String>((ref, jobId) async {
  final repo = ref.watch(jobEventRepositoryProvider);
  return repo.getEvents(jobId);
});
