/// Event type for job timeline. Synced with Supabase `job_events.event_type`.
enum JobEventType {
  jobCreated,
  workerAssigned,
  workerArrived,
  beforePhotoUploaded,
  jobStarted,
  afterPhotoUploaded,
  jobCompleted;

  static JobEventType fromString(String? value) {
    if (value == null) return JobEventType.jobCreated;
    switch (value.toLowerCase()) {
      case 'job_created':
        return JobEventType.jobCreated;
      case 'worker_assigned':
        return JobEventType.workerAssigned;
      case 'worker_arrived':
        return JobEventType.workerArrived;
      case 'before_photo_uploaded':
        return JobEventType.beforePhotoUploaded;
      case 'job_started':
        return JobEventType.jobStarted;
      case 'after_photo_uploaded':
        return JobEventType.afterPhotoUploaded;
      case 'job_completed':
        return JobEventType.jobCompleted;
      default:
        return JobEventType.jobCreated;
    }
  }

  /// Value stored in Supabase.
  String get value {
    switch (this) {
      case JobEventType.jobCreated:
        return 'job_created';
      case JobEventType.workerAssigned:
        return 'worker_assigned';
      case JobEventType.workerArrived:
        return 'worker_arrived';
      case JobEventType.beforePhotoUploaded:
        return 'before_photo_uploaded';
      case JobEventType.jobStarted:
        return 'job_started';
      case JobEventType.afterPhotoUploaded:
        return 'after_photo_uploaded';
      case JobEventType.jobCompleted:
        return 'job_completed';
    }
  }

  /// Label for timeline UI.
  String get displayName {
    switch (this) {
      case JobEventType.jobCreated:
        return 'Job Created';
      case JobEventType.workerAssigned:
        return 'Worker Assigned';
      case JobEventType.workerArrived:
        return 'Worker Arrived';
      case JobEventType.beforePhotoUploaded:
        return 'Before Photo Uploaded';
      case JobEventType.jobStarted:
        return 'Job Started';
      case JobEventType.afterPhotoUploaded:
        return 'After Photo Uploaded';
      case JobEventType.jobCompleted:
        return 'Job Completed';
    }
  }
}

/// Job timeline event from `public.job_events` table.
class JobEventModel {
  const JobEventModel({
    required this.id,
    required this.jobId,
    this.userId,
    required this.eventType,
    required this.createdAt,
  });

  final String id;
  final String jobId;
  final String? userId;
  final JobEventType eventType;
  final DateTime createdAt;

  factory JobEventModel.fromJson(Map<String, dynamic> json) {
    return JobEventModel(
      id: json['id'] as String,
      jobId: json['job_id'] as String,
      userId: json['user_id'] as String?,
      eventType: JobEventType.fromString(json['event_type'] as String?),
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'job_id': jobId,
        'user_id': userId,
        'event_type': eventType.value,
        'created_at': createdAt.toIso8601String(),
      };
}
