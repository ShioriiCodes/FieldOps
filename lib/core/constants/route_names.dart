/// Route path constants for go_router.
class RouteNames {
  RouteNames._();

  static const String login = '/login';
  static const String register = '/register';
  static const String dashboard = '/dashboard';
  static const String jobs = '/jobs';
  static const String jobDetail = '/jobs/:id';
  static const String jobPhotoUpload = '/jobs/:id/photo';
  static const String map = '/jobs/:id/map';
  static const String profile = '/profile';

  static String jobDetailPath(String id) => '/jobs/$id';
  static String jobPhotoUploadPath(String id) => '/jobs/$id/photo';
  static String mapPath(String id) => '/jobs/$id/map';
}
