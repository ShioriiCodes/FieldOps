/// App user role. Synced with Supabase `users.role`.
enum UserRole {
  admin,
  worker;

  static UserRole fromString(String? value) {
    switch (value?.toLowerCase()) {
      case 'admin':
        return UserRole.admin;
      case 'worker':
        return UserRole.worker;
      default:
        return UserRole.worker;
    }
  }
}

/// App user profile (from `public.users` table).
class UserModel {
  const UserModel({
    required this.id,
    required this.email,
    this.name,
    this.role = UserRole.worker,
  });

  final String id;
  final String email;
  final String? name;
  final UserRole role;

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as String,
      email: json['email'] as String? ?? '',
      name: json['name'] as String?,
      role: UserRole.fromString(json['role'] as String?),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'email': email,
        'name': name,
        'role': role.name,
      };

  String get displayName => name?.trim().isNotEmpty == true ? name! : email;
}
