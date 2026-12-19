/// Authenticated user account and profile settings.
class UserModel {
  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.bio,
    required this.dailyGoal,
    required this.themePreference,
    this.createdAt,
  });

  final String id;
  final String name;
  final String email;
  final String bio;
  final int dailyGoal;
  final String themePreference;
  final DateTime? createdAt;

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      bio: (json['bio'] ?? '').toString(),
      dailyGoal: (json['dailyGoal'] as num?)?.toInt() ?? 5,
      themePreference: (json['themePreference'] ?? 'system').toString(),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())?.toLocal()
          : null,
    );
  }
}
