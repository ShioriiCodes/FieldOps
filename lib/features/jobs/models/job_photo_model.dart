/// Photo type for job (before/after).
enum JobPhotoType {
  before,
  after;

  static JobPhotoType fromString(String? value) {
    switch (value?.toLowerCase()) {
      case 'after':
        return JobPhotoType.after;
      default:
        return JobPhotoType.before;
    }
  }

  String get value => name;
}

/// Job photo from `public.job_photos` table.
/// Alias: [JobPhoto] for consistency with feature naming.
class JobPhotoModel {
  const JobPhotoModel({
    required this.id,
    required this.jobId,
    required this.imageUrl,
    this.type = JobPhotoType.before,
    this.createdAt,
  });

  final String id;
  final String jobId;
  final String imageUrl;
  final JobPhotoType type;
  final DateTime? createdAt;

  factory JobPhotoModel.fromJson(Map<String, dynamic> json) {
    return JobPhotoModel(
      id: json['id'] as String,
      jobId: json['job_id'] as String,
      imageUrl: json['image_url'] as String? ?? '',
      type: JobPhotoType.fromString(json['type'] as String?),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'job_id': jobId,
        'image_url': imageUrl,
        'type': type.value,
        if (createdAt != null) 'created_at': createdAt!.toIso8601String(),
      };
}

/// Alias for [JobPhotoModel].
typedef JobPhoto = JobPhotoModel;
