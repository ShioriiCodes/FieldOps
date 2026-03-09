import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/job_card.dart';
import '../../../../shared/widgets/loading_overlay.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../models/job_model.dart';
import '../providers/job_providers.dart';

/// Interval for polling job list while this screen is visible.
const Duration _jobListPollInterval = Duration(seconds: 60);

class JobListScreen extends ConsumerStatefulWidget {
  const JobListScreen({super.key});

  @override
  ConsumerState<JobListScreen> createState() => _JobListScreenState();
}

class _JobListScreenState extends ConsumerState<JobListScreen> {
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    _pollTimer = Timer.periodic(_jobListPollInterval, (_) {
      if (mounted) ref.invalidate(assignedJobsProvider);
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final jobsAsync = ref.watch(assignedJobsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My jobs'),
      ),
      body: jobsAsync.when(
        data: (jobs) {
          if (jobs.isEmpty) {
            return Padding(
              padding: const EdgeInsets.all(AppTheme.pagePadding),
              child: Center(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.work_history_outlined,
                          size: 56,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No jobs assigned',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Once dispatch assigns work to you, your latest jobs will show up here.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: Theme.of(context).colorScheme.onSurfaceVariant,
                              ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(assignedJobsProvider),
            child: ListView(
              padding: const EdgeInsets.all(AppTheme.pagePadding),
              children: [
                Text(
                  'Assigned jobs',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                Text(
                  'Manage field work, review job details, and keep statuses up to date.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        height: 1.5,
                      ),
                ),
                const SizedBox(height: 20),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _SummaryChip(label: '${jobs.length} total'),
                    _SummaryChip(
                      label: '${jobs.where((job) => job.status == JobStatus.inProgress).length} active',
                    ),
                    _SummaryChip(
                      label: '${jobs.where((job) => job.status == JobStatus.completed).length} completed',
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                ...jobs.map((job) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: JobCard(
                      job: job,
                      onTap: () => context.push('/jobs/${job.id}'),
                    ),
                  );
                }),
              ],
            ),
          );
        },
        loading: () => const LoadingOverlay(label: 'Loading jobs'),
        error: (e, _) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('Error: $e', textAlign: TextAlign.center),
              const SizedBox(height: 16),
              PrimaryButton(
                label: 'Retry',
                onPressed: () => ref.invalidate(assignedJobsProvider),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryChip extends StatelessWidget {
  const _SummaryChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
      ),
    );
  }
}
