class EventRegistrationModel {
  final String id;
  final String eventId;
  final String eventTitle;
  final DateTime eventDateTime;
  final String eventLocation;
  final String userId;
  final String studentName;
  final String studentEmail;
  final String department;
  final String graduationYear;
  final String status; // 'registered', 'confirmed', 'attended', 'cancelled'
  final DateTime registeredAt;

  EventRegistrationModel({
    required this.id,
    required this.eventId,
    required this.eventTitle,
    required this.eventDateTime,
    required this.eventLocation,
    required this.userId,
    required this.studentName,
    required this.studentEmail,
    required this.department,
    required this.graduationYear,
    required this.status,
    required this.registeredAt,
  });

  factory EventRegistrationModel.fromJson(Map<String, dynamic> json) {
    final profile = json['profiles'] as Map<String, dynamic>?;
    final event = json['events'] as Map<String, dynamic>?;

    DateTime eventDate = DateTime.now();
    if (event != null) {
      final rawDate = event['starts_at'] ?? event['date_time'];
      if (rawDate != null) {
        eventDate = DateTime.tryParse(rawDate.toString()) ?? DateTime.now();
      }
    }

    final venue = event != null
        ? (event['venue'] as String? ??
              event['location'] as String? ??
              'Campus')
        : 'Campus';

    return EventRegistrationModel(
      id: json['id']?.toString() ?? '',
      eventId: json['event_id']?.toString() ?? '',
      eventTitle: event != null
          ? (event['title'] as String? ?? 'Event')
          : 'Event',
      eventDateTime: eventDate,
      eventLocation: venue,
      userId:
          json['profile_id']?.toString() ?? json['user_id']?.toString() ?? '',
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
      status: json['status'] as String? ?? 'confirmed',
      registeredAt: json['registered_at'] != null
          ? (DateTime.tryParse(json['registered_at'].toString()) ??
                DateTime.now())
          : (json['created_at'] != null
                ? (DateTime.tryParse(json['created_at'].toString()) ??
                      DateTime.now())
                : DateTime.now()),
    );
  }
}
