class ActivityLogModel {
  final String id;
  final String? userId;
  final String userEmail;
  final String action;
  final String details;
  final DateTime createdAt;

  ActivityLogModel({
    required this.id,
    this.userId,
    required this.userEmail,
    required this.action,
    required this.details,
    required this.createdAt,
  });

  factory ActivityLogModel.fromJson(Map<String, dynamic> json) {
    return ActivityLogModel(
      id: json['id'].toString(),
      userId: json['user_id']?.toString(),
      userEmail: json['profiles'] != null
          ? json['profiles']['email'] as String? ?? 'Unknown User'
          : (json['user_email'] as String? ?? 'System'),
      action: json['action'] as String? ?? 'Activity',
      details: json['details'] as String? ?? '',
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'].toString())
          : DateTime.now(),
    );
  }
}
