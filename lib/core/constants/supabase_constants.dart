/// Supabase table and storage bucket names.
/// Keep in sync with your Supabase project schema.
class SupabaseConstants {
  SupabaseConstants._();

  // Tables
  static const String tableUsers = 'users';
  static const String tableJobs = 'jobs';
  static const String tableJobPhotos = 'job_photos';
  static const String tableJobEvents = 'job_events';

  // Columns - users
  static const String colId = 'id';
  static const String colName = 'name';
  static const String colEmail = 'email';
  static const String colRole = 'role';

  // Columns - jobs
  static const String colTitle = 'title';
  static const String colDescription = 'description';
  static const String colLatitude = 'latitude';
  static const String colLongitude = 'longitude';
  static const String colStatus = 'status';
  static const String colAssignedTo = 'assigned_to';
  static const String colCreatedAt = 'created_at';

  // Columns - job_photos (colCreatedAt shared with jobs)
  static const String colJobId = 'job_id';
  static const String colImageUrl = 'image_url';
  static const String colType = 'type';

  // Columns - job_events
  static const String colUserId = 'user_id';
  static const String colEventType = 'event_type';

  // Storage
  static const String bucketJobPhotos = 'job_photos';

  // Job photo types
  static const String photoTypeBefore = 'before';
  static const String photoTypeAfter = 'after';
}
