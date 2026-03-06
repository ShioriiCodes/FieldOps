/// Job status. Synced with Supabase `jobs.status`.
enum JobStatus {
  pending,
  inProgress,
  completed;

  static JobStatus fromString(String? value) {
    switch (value?.toLowerCase()) {
      case 'pending':
        return JobStatus.pending;
      case 'in_progress':
      case 'inprogress':
        return JobStatus.inProgress;
      case 'completed':
        return JobStatus.completed;
      default:
        return JobStatus.pending;
    }
  }

  String get value {
    switch (this) {
      case JobStatus.inProgress:
        return 'in_progress';
      default:
        return name;
    }
  }

  String get displayName {
    switch (this) {
      case JobStatus.pending:
        return 'Pending';
      case JobStatus.inProgress:
        return 'In Progress';
      case JobStatus.completed:
        return 'Completed';
    }
  }
}

/// Job entity from `public.jobs` table.
class JobModel {
  const JobModel({
    required this.id,
    required this.title,
    this.description,
    this.latitude,
    this.longitude,
    this.status = JobStatus.pending,
    this.assignedTo,
    required this.createdAt,
  });

  final String id;
  final String title;
  final String? description;
  final double? latitude;
  final double? longitude;
  final JobStatus status;
  final String? assignedTo;
  final DateTime createdAt;

  factory JobModel.fromJson(Map<String, dynamic> json) {
    return JobModel(
      id: json['id'] as String,
      title: json['title'] as String? ?? '',
      description: json['description'] as String?,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      status: JobStatus.fromString(json['status'] as String?),
      assignedTo: json['assigned_to'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'latitude': latitude,
        'longitude': longitude,
        'status': status.value,
        'assigned_to': assignedTo,
        'created_at': createdAt.toIso8601String(),
      };

  JobModel copyWith({
    String? id,
    String? title,
    String? description,
    double? latitude,
    double? longitude,
    JobStatus? status,
    String? assignedTo,
    DateTime? createdAt,
  }) {
    return JobModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      status: status ?? this.status,
      assignedTo: assignedTo ?? this.assignedTo,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  bool get hasLocation => latitude != null && longitude != null;
}
