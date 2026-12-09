class ClubMembershipModel {
  final String id;
  final String clubId;
  final String clubName;
  final String profileId;
  final String studentName;
  final String studentEmail;
  final String department;
  final String graduationYear;
  final String status; // 'active', 'pending', 'approved', 'rejected'
  final DateTime joinedAt;

  // Backward-compatibility getter for userId
  String get userId => profileId;

  ClubMembershipModel({
    required this.id,
    required this.clubId,
    required this.clubName,
    required this.profileId,
    required this.studentName,
    required this.studentEmail,
    required this.department,
    required this.graduationYear,
    this.status = 'active',
    required this.joinedAt,
  });

  factory ClubMembershipModel.fromJson(Map<String, dynamic> json) {
    final profile = json['profiles'] as Map<String, dynamic>?;
    final club = json['clubs'] as Map<String, dynamic>?;
    final resolvedProfileId =
        json['profile_id']?.toString() ?? json['user_id']?.toString() ?? '';

    return ClubMembershipModel(
      id: json['id']?.toString() ?? '',
      clubId: json['club_id']?.toString() ?? '',
      clubName: club != null ? (club['name'] as String? ?? 'Club') : 'Club',
      profileId: resolvedProfileId,
      studentName: profile != null
          ? (profile['full_name'] as String? ?? 'Student')
          : 'Student',
      studentEmail: profile != null ? (profile['email'] as String? ?? '') : '',
      department: profile != null
          ? (profile['department'] as String? ?? 'General')
          : 'General',
      graduationYear: profile != null
          ? (profile['graduation_year']?.toString() ?? '2026')
          : '2026',
      status: json['status'] as String? ?? 'active',
      joinedAt: json['joined_at'] != null
          ? (DateTime.tryParse(json['joined_at'].toString()) ?? DateTime.now())
          : (json['created_at'] != null
                ? (DateTime.tryParse(json['created_at'].toString()) ??
                      DateTime.now())
                : DateTime.now()),
    );
  }

  Map<String, dynamic> toJson() {
    return {'club_id': clubId, 'profile_id': profileId, 'status': status};
  }
}
