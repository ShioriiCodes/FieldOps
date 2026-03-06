import 'package:flutter/material.dart';

import '../models/job_model.dart';

class JobListTile extends StatelessWidget {
  const JobListTile({
    super.key,
    required this.job,
    this.onTap,
  });

  final JobModel job;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        title: Text(
          job.title,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          job.status.displayName,
          style: TextStyle(
            color: _statusColor(context, job.status),
            fontSize: 13,
          ),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }

  Color _statusColor(BuildContext context, JobStatus status) {
    switch (status) {
      case JobStatus.pending:
        return Theme.of(context).colorScheme.tertiary;
      case JobStatus.inProgress:
        return Theme.of(context).colorScheme.primary;
      case JobStatus.completed:
        return Theme.of(context).colorScheme.secondary;
    }
  }
}
