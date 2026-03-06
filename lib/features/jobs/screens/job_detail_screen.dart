import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/loading_overlay.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../../shared/widgets/status_badge.dart';
import '../models/job_model.dart';
import '../providers/job_providers.dart';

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
  const _JobDetailContent({
    required this.job,
    required this.onStatusChanged,
  });

  final JobModel job;
  final VoidCallback onStatusChanged;

  @override
  ConsumerState<_JobDetailContent> createState() => _JobDetailContentState();
}

class _JobDetailContentState extends ConsumerState<_JobDetailContent> {
  bool _updating = false;

  Future<void> _updateStatus(JobStatus status) async {
    if (_updating) return;
    setState(() => _updating = true);
    try {
      await ref.read(jobRepositoryProvider).updateJobStatus(widget.job.id, status);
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
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.6),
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
                            initialCenter: LatLng(job.latitude!, job.longitude!),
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
                                    color: Theme.of(context).colorScheme.primary,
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
          const SizedBox(height: 32),
          Text('Actions', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: PrimaryButton(
                  label: 'Start job',
                  icon: Icons.play_arrow_rounded,
                  isSecondary: true,
                  isLoading: _updating,
                  onPressed: job.status == JobStatus.completed
                      ? null
                      : () => _updateStatus(JobStatus.inProgress),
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
