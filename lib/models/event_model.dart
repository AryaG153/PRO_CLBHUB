class EventModel {
  final String id;
  final String title;
  final String description;
  final String venue;
  final DateTime startsAt;
  final String? clubId;
  final String? clubName;
  final String organizer;
  final int capacity;
  final bool isPublished;
  final bool featured;
  final bool isActive;
  final bool isRegistered;
  final DateTime? createdAt;

  // Backward-compatibility getters for existing UI
  String get location => venue;
  DateTime get dateTime => startsAt;

  EventModel({
    required this.id,
    required this.title,
    required this.description,
    required this.venue,
    required this.startsAt,
    this.clubId,
    this.clubName,
    this.organizer = 'College Event',
    this.capacity = 100,
    this.isPublished = true,
    this.featured = false,
    this.isActive = true,
    this.isRegistered = false,
    this.createdAt,
  });

  factory EventModel.fromJson(
    Map<String, dynamic> json, {
    bool isRegistered = false,
  }) {
    final rawStartsAt = json['starts_at'] ?? json['date_time'];
    final rawVenue = json['venue'] ?? json['location'];

    return EventModel(
      id: json['id'].toString(),
      title: json['title'] as String? ?? 'Untitled Event',
      description: json['description'] as String? ?? '',
      venue: rawVenue as String? ?? 'Main Auditorium',
      startsAt: rawStartsAt != null
          ? (DateTime.tryParse(rawStartsAt.toString()) ?? DateTime.now())
          : DateTime.now(),
      clubId: json['club_id']?.toString(),
      clubName: json['clubs'] != null ? json['clubs']['name'] as String? : null,
      organizer:
          json['organizer'] as String? ??
          (json['clubs'] != null
              ? json['clubs']['name'] as String? ?? 'College Event'
              : 'College Event'),
      capacity: json['capacity'] is int
          ? json['capacity'] as int
          : (int.tryParse(json['capacity']?.toString() ?? '100') ?? 100),
      isPublished: json['is_published'] as bool? ?? true,
      featured: json['featured'] as bool? ?? false,
      isActive: json['is_active'] as bool? ?? true,
      isRegistered: isRegistered,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'description': description,
      'venue': venue,
      'starts_at': startsAt.toIso8601String(),
      'club_id': clubId,
      'organizer': organizer,
      'capacity': capacity,
      'is_published': isPublished,
      'featured': featured,
      'is_active': isActive,
    };
  }

  EventModel copyWith({
    String? title,
    String? description,
    String? venue,
    DateTime? startsAt,
    String? clubId,
    String? clubName,
    String? organizer,
    int? capacity,
    bool? isPublished,
    bool? featured,
    bool? isActive,
    bool? isRegistered,
  }) {
    return EventModel(
      id: id,
      title: title ?? this.title,
      description: description ?? this.description,
      venue: venue ?? this.venue,
      startsAt: startsAt ?? this.startsAt,
      clubId: clubId ?? this.clubId,
      clubName: clubName ?? this.clubName,
      organizer: organizer ?? this.organizer,
      capacity: capacity ?? this.capacity,
      isPublished: isPublished ?? this.isPublished,
      featured: featured ?? this.featured,
      isActive: isActive ?? this.isActive,
      isRegistered: isRegistered ?? this.isRegistered,
      createdAt: createdAt,
    );
  }
}
