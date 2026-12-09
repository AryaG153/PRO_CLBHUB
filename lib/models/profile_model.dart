class ProfileModel {
  final String id;
  final String email;
  final String fullName;
  final String department;
  final String graduationYear;
  final String role; // 'student' or 'admin'
  final DateTime? createdAt;

  ProfileModel({
    required this.id,
    required this.email,
    required this.fullName,
    required this.department,
    required this.graduationYear,
    this.role = 'student',
    this.createdAt,
  });

  bool get isAdmin => role.trim().toLowerCase() == 'admin';

  factory ProfileModel.fromJson(Map<String, dynamic> json) {
    final email = (json['email'] as String? ?? '').trim();
    final rawRole = (json['role'] as String? ?? 'student').trim().toLowerCase();

    // Verify admin role by DB field or system admin email address
    final role = (email.toLowerCase() == 'admin@clubhub.com')
        ? 'admin'
        : rawRole;

    final rawName = (json['full_name'] as String? ?? '').trim();
    final fullName = rawName.isNotEmpty
        ? rawName
        : (role == 'admin' ? 'System Admin' : 'Student Member');

    return ProfileModel(
      id: json['id'] as String? ?? '',
      email: email,
      fullName: fullName,
      department: (json['department'] as String?)?.trim().isNotEmpty == true
          ? json['department'] as String
          : (role == 'admin' ? 'Administration' : 'General'),
      graduationYear: json['graduation_year']?.toString() ?? '2026',
      role: role,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'full_name': fullName,
      'department': department,
      'graduation_year': graduationYear,
      'role': role,
    };
  }

  ProfileModel copyWith({
    String? fullName,
    String? department,
    String? graduationYear,
    String? role,
  }) {
    return ProfileModel(
      id: id,
      email: email,
      fullName: fullName ?? this.fullName,
      department: department ?? this.department,
      graduationYear: graduationYear ?? this.graduationYear,
      role: role ?? this.role,
      createdAt: createdAt,
    );
  }
}
