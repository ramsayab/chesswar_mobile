class AppUser {
  final String id;
  final String fullName;
  final String username;
  final String email;
  final String role;
  final int totalXp;

  const AppUser({
    required this.id,
    required this.fullName,
    required this.username,
    required this.email,
    required this.role,
    required this.totalXp,
  });

  int get level => totalXp ~/ 1000 + 1;
  bool get isAdmin => role == 'admin' || role == 'super_admin';

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
    id: json['id'] as String,
    fullName: json['full_name'] as String,
    username: json['username'] as String,
    email: json['email'] as String,
    role: json['role'] as String? ?? 'user',
    totalXp: json['total_xp'] as int? ?? 0,
  );
}
