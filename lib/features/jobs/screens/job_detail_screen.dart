import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/constants/supabase_constants.dart';
import '../../../../core/providers/location_provider.dart';
import '../../../../core/services/location_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/distance_utils.dart';
import '../../../../shared/widgets/loading_overlay.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../../shared/widgets/status_badge.dart';
import '../../auth/providers/auth_providers.dart';
import '../models/job_event_model.dart';
import '../models/job_model.dart';
import '../providers/job_providers.dart';
import '../widgets/photo_upload_button.dart';

class JobDetailScreen extends ConsumerWidget {
  const JobDetailScreen({super.key, required this.jobId});

  final String jobId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final jobAsync = ref.watch(jobDetailProvider(jobId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Job details'),
        actions: [
          IconButton(
            icon: const Icon(Icons.map_outlined),
            onPressed: () => context.push('/jobs/$jobId/map'),
          ),
          IconButton(
            icon: const Icon(Icons.add_photo_alternate_outlined),
            onPressed: () => context.push('/jobs/$jobId/upload-photo'),
          ),
        ],
      ),
      body: jobAsync.when(
        data: (job) {
          if (job == null) {
            return const Center(child: Text('Job not found'));
          }
          return _JobDetailContent(
            job: job,
            onStatusChanged: () => ref.invalidate(jobDetailProvider(jobId)),
          );
        },
        loading: () => const LoadingOverlay(label: 'Loading job'),
        error: (e, _) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('Error: $e', textAlign: TextAlign.center),
              const SizedBox(height: 16),
              PrimaryButton(
                label: 'Retry',
                onPressed: () => ref.invalidate(jobDetailProvider(jobId)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _JobDetailContent extends ConsumerStatefulWidget {
  const _JobDetailContent({required this.job, required this.onStatusChanged});

  final JobModel job;
  final VoidCallback onStatusChanged;

  @override
  ConsumerState<_JobDetailContent> createState() => _JobDetailContentState();
}

class _JobDetailContentState extends ConsumerState<_JobDetailContent> {
  bool _updating = false;
  double? _lastCheckedDistanceMeters;
  String? _locationErrorMessage;
  bool _isCheckingLocation = false;

  static const double _checkInRadiusMeters = 100.0;

  Future<void> _checkLocation() async {
    final job = widget.job;
    if (!job.hasLocation) return;
    setState(() {
      _isCheckingLocation = true;
      _locationErrorMessage = null;
      _lastCheckedDistanceMeters = null;
    });
    try {
      final locationService = ref.read(locationServiceProvider);
      final result = await locationService.getCurrentLocation();
      if (!mounted) return;
      switch (result) {
        case LocationSuccess(:final latitude, :final longitude):
          final distance = calculateDistance(
            latitude,
            longitude,
            job.latitude!,
            job.longitude!,
          );
          setState(() {
            _lastCheckedDistanceMeters = distance;
            _locationErrorMessage = null;
          });
          break;
        case LocationFailure(:final message):
          setState(() {
            _locationErrorMessage = message;
            _lastCheckedDistanceMeters = null;
          });
          break;
      }
    } finally {
      if (mounted) setState(() => _isCheckingLocation = false);
    }
  }

  bool get _canStartJob {
    final job = widget.job;
    if (job.status == JobStatus.completed) return false;
    if (!job.hasLocation) return true;
    if (_lastCheckedDistanceMeters == null) return false;
    return _lastCheckedDistanceMeters! <= _checkInRadiusMeters;
  }

  String? get _startJobMessage {
    final job = widget.job;
    if (!job.hasLocation) return null;
    if (_lastCheckedDistanceMeters == null) {
      return 'Check your location first to start this job.';
    }
    if (_lastCheckedDistanceMeters! > _checkInRadiusMeters) {
      return 'You must be within 100m of the job location to start.';
    }
    return null;
  }

  Future<void> _updateStatus(JobStatus status) async {
    if (_updating) return;
    setState(() => _updating = true);
    try {
      await ref
          .read(jobRepositoryProvider)
          .updateJobStatus(widget.job.id, status);
      final userId = ref.read(currentAuthUserProvider)?.id;
      if (userId != null) {
        try {
          final eventRepo = ref.read(jobEventRepositoryProvider);
          if (status == JobStatus.inProgress) {
            await eventRepo.insertEvent(
              jobId: widget.job.id,
              userId: userId,
              eventType: JobEventType.jobStarted,
            );
          } else if (status == JobStatus.completed) {
            await eventRepo.insertEvent(
              jobId: widget.job.id,
              userId: userId,
              eventType: JobEventType.jobCompleted,
            );
          }
          ref.invalidate(jobEventsProvider(widget.job.id));
        } catch (_) {
          // Event insert is non-critical; job status already updated
        }
      }
      widget.onStatusChanged();
      if (mounted) ref.invalidate(assignedJobsProvider);
    } finally {
      if (mounted) setState(() => _updating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final job = widget.job;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppTheme.pagePadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          job.title,
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                      ),
                      const SizedBox(width: 12),
                      StatusBadge(status: job.status),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Created ${_formattedDate(job.createdAt)}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          if (job.description != null && job.description!.isNotEmpty) ...[
            _DetailSection(
              title: 'Description',
              icon: Icons.notes_rounded,
              child: Text(
                job.description!,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(height: 1.6),
              ),
            ),
            const SizedBox(height: 16),
          ],
          if (job.hasLocation)
            _DetailSection(
              title: 'Map preview',
              icon: Icons.location_on_outlined,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: SizedBox(
                      height: 180,
                      child: IgnorePointer(
                        child: FlutterMap(
                          options: MapOptions(
                            initialCenter: LatLng(
                              job.latitude!,
                              job.longitude!,
                            ),
                            initialZoom: 14,
                          ),
                          children: [
                            TileLayer(
                              urlTemplate:
                                  'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                              userAgentPackageName: 'com.example.fieldops',
                            ),
                            MarkerLayer(
                              markers: [
                                Marker(
                                  point: LatLng(job.latitude!, job.longitude!),
                                  width: 40,
                                  height: 40,
                                  child: Icon(
                                    Icons.place_rounded,
                                    size: 40,
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.primary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '${job.latitude!.toStringAsFixed(5)}, ${job.longitude!.toStringAsFixed(5)}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () => context.push('/jobs/${job.id}/map'),
                    icon: const Icon(Icons.map_outlined),
                    label: const Text('Open full map'),
                  ),
                ],
              ),
            )
          else
            _DetailSection(
              title: 'Location',
              icon: Icons.location_off_outlined,
              child: Text(
                'No map coordinates available for this job.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          const SizedBox(height: 24),
          _JobLocationCheckSection(
            job: job,
            lastCheckedDistanceMeters: _lastCheckedDistanceMeters,
            locationErrorMessage: _locationErrorMessage,
            isCheckingLocation: _isCheckingLocation,
            onCheckLocation: _checkLocation,
          ),
          const SizedBox(height: 24),
          _JobPhotosSection(jobId: job.id),
          const SizedBox(height: 24),
          _JobEventsSection(jobId: job.id),
          const SizedBox(height: 32),
          Text('Actions', style: Theme.of(context).textTheme.titleLarge),
          if (_startJobMessage != null) ...[
            const SizedBox(height: 8),
            Text(
              _startJobMessage!,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.error,
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: PrimaryButton(
                  label: 'Start job',
                  icon: Icons.play_arrow_rounded,
                  isSecondary: true,
                  isLoading: _updating,
                  onPressed: _canStartJob
                      ? () => _updateStatus(JobStatus.inProgress)
                      : null,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: PrimaryButton(
                  label: 'Complete job',
                  icon: Icons.check_rounded,
                  isLoading: _updating,
                  onPressed: job.status == JobStatus.completed
                      ? null
                      : () => _updateStatus(JobStatus.completed),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _formattedDate(DateTime date) {
    const months = <String>[
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }
}

class _JobLocationCheckSection extends StatelessWidget {
  const _JobLocationCheckSection({
    required this.job,
    required this.lastCheckedDistanceMeters,
    required this.locationErrorMessage,
    required this.isCheckingLocation,
    required this.onCheckLocation,
  });

  final JobModel job;
  final double? lastCheckedDistanceMeters;
  final String? locationErrorMessage;
  final bool isCheckingLocation;
  final VoidCallback onCheckLocation;

  static const double _checkInRadiusMeters = 100.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasLocation = job.hasLocation;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.gps_fixed, color: theme.colorScheme.primary),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'GPS job check-in',
                      style: theme.textTheme.titleMedium,
                    ),
                    Text(
                      'Job location',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (hasLocation) ...[
              Text(
                'Latitude: ${job.latitude!.toStringAsFixed(5)}',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 4),
              Text(
                'Longitude: ${job.longitude!.toStringAsFixed(5)}',
                style: theme.textTheme.bodyMedium,
              ),
            ] else ...[
              Text(
                'No coordinates for this job.',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 8),
              Text(
                'GPS check-in is available when this job has a location. Add latitude and longitude in the admin dashboard or Supabase.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: 16),
            if (hasLocation)
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: isCheckingLocation ? null : onCheckLocation,
                  icon: isCheckingLocation
                      ? SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: theme.colorScheme.primary,
                          ),
                        )
                      : const Icon(Icons.my_location),
                  label: Text(
                    isCheckingLocation ? 'Checking…' : 'Check Location',
                  ),
                ),
              ),
            if (locationErrorMessage != null) ...[
              const SizedBox(height: 12),
              Card(
                color: theme.colorScheme.errorContainer.withValues(alpha: 0.5),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        size: 20,
                        color: theme.colorScheme.error,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          locationErrorMessage!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onErrorContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            if (lastCheckedDistanceMeters != null &&
                locationErrorMessage == null) ...[
              const SizedBox(height: 12),
              Card(
                color: theme.colorScheme.surfaceContainerHighest.withValues(
                  alpha: 0.5,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Distance to job: ${lastCheckedDistanceMeters!.round()} meters',
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(
                            lastCheckedDistanceMeters! <= _checkInRadiusMeters
                                ? Icons.check_circle_rounded
                                : Icons.cancel_rounded,
                            size: 20,
                            color:
                                lastCheckedDistanceMeters! <=
                                    _checkInRadiusMeters
                                ? theme.colorScheme.primary
                                : theme.colorScheme.error,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            lastCheckedDistanceMeters! <= _checkInRadiusMeters
                                ? 'Within allowed range'
                                : 'Too far (must be within 100m)',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color:
                                  lastCheckedDistanceMeters! <=
                                      _checkInRadiusMeters
                                  ? theme.colorScheme.primary
                                  : theme.colorScheme.error,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DetailSection extends StatelessWidget {
  const _DetailSection({
    required this.title,
    required this.icon,
    required this.child,
  });

  final String title;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 10),
                Text(title, style: Theme.of(context).textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: 16),
            child,
          ],
        ),
      ),
    );
  }
}

class _JobPhotosSection extends ConsumerWidget {
  const _JobPhotosSection({required this.jobId});

  final String jobId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final photosAsync = ref.watch(jobPhotosProvider(jobId));

    return photosAsync.when(
      data: (photos) {
        final beforeList = photos
            .where((p) => p.type.value == SupabaseConstants.photoTypeBefore)
            .toList();
        final afterList = photos
            .where((p) => p.type.value == SupabaseConstants.photoTypeAfter)
            .toList();
        final beforeUrl = beforeList.isNotEmpty
            ? beforeList.first.imageUrl
            : null;
        final afterUrl = afterList.isNotEmpty ? afterList.first.imageUrl : null;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.photo_library_outlined,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 10),
                Text(
                  'Job Photos',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
            const SizedBox(height: 16),
            PhotoUploadButton(
              label: 'Before Photo',
              imageUrl: beforeUrl,
              onUpload: () => context.push('/jobs/$jobId/upload-photo'),
            ),
            const SizedBox(height: 12),
            PhotoUploadButton(
              label: 'After Photo',
              imageUrl: afterUrl,
              onUpload: () => context.push('/jobs/$jobId/upload-photo'),
            ),
          ],
        );
      },
      loading: () => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Job Photos', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          const Center(child: CircularProgressIndicator()),
        ],
      ),
      error: (_, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Job Photos', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          PhotoUploadButton(
            label: 'Before Photo',
            onUpload: () => context.push('/jobs/$jobId/upload-photo'),
          ),
          const SizedBox(height: 12),
          PhotoUploadButton(
            label: 'After Photo',
            onUpload: () => context.push('/jobs/$jobId/upload-photo'),
          ),
        ],
      ),
    );
  }
}

class _JobEventsSection extends ConsumerWidget {
  const _JobEventsSection({required this.jobId});

  final String jobId;

  static IconData _iconForEvent(JobEventType type) {
    switch (type) {
      case JobEventType.jobCreated:
        return Icons.add_circle_outline;
      case JobEventType.workerAssigned:
        return Icons.person_add_outlined;
      case JobEventType.workerArrived:
        return Icons.location_on_outlined;
      case JobEventType.beforePhotoUploaded:
        return Icons.photo_camera_outlined;
      case JobEventType.jobStarted:
        return Icons.play_arrow_rounded;
      case JobEventType.afterPhotoUploaded:
        return Icons.photo_library_outlined;
      case JobEventType.jobCompleted:
        return Icons.check_circle_outline;
    }
  }

  static String _formatTimestamp(DateTime date) {
    const months = <String>[
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final now = DateTime.now();
    final today = now.year == date.year &&
        now.month == date.month &&
        now.day == date.day;
    if (today) {
      return '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    }
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final eventsAsync = ref.watch(jobEventsProvider(jobId));

    return eventsAsync.when(
      data: (events) {
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.history_rounded,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'Activity Timeline',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (events.isEmpty)
                  Text(
                    'No activity yet.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  )
                else
                  ...events.map(
                    (e) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        _iconForEvent(e.eventType),
                        color: Theme.of(context).colorScheme.primary,
                        size: 24,
                      ),
                      title: Text(e.eventType.displayName),
                      subtitle: Text(_formatTimestamp(e.createdAt)),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
      loading: () => Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Activity Timeline',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              const Center(child: CircularProgressIndicator()),
            ],
          ),
        ),
      ),
      error: (_, __) => Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Activity Timeline',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text(
                'Could not load activity.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
