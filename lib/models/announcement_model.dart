class AnnouncementModel {
  final String id;
  final String title;
  final String description;
  final String source;
  final String category;
  final String? relatedClubId;
  final String? imagePath;
  final String? slug;
  final bool isPublished;
  final DateTime publishedAt;
  final DateTime createdAt;

  // Backward-compatibility getters for existing UI
  String get content => description;
  String get author => source;

  AnnouncementModel({
    required this.id,
    required this.title,
    required this.description,
    required this.source,
    this.category = 'General',
    this.relatedClubId,
    this.imagePath,
    this.slug,
    this.isPublished = true,
    DateTime? publishedAt,
    DateTime? createdAt,
  }) : publishedAt = publishedAt ?? DateTime.now(),
       createdAt = createdAt ?? DateTime.now();

  factory AnnouncementModel.fromJson(Map<String, dynamic> json) {
    final rawDesc = json['description'] ?? json['content'] ?? '';
    final rawSource = json['source'] ?? json['author'] ?? 'ClubHub Admin';

    return AnnouncementModel(
      id: json['id']?.toString() ?? '',
      title: json['title'] as String? ?? '',
      description: rawDesc.toString(),
      source: rawSource.toString(),
      category: json['category'] as String? ?? 'General',
      relatedClubId: json['related_club_id']?.toString(),
      imagePath: json['image_path'] as String?,
      slug: json['slug'] as String?,
      isPublished: json['is_published'] as bool? ?? true,
      publishedAt: json['published_at'] != null
          ? (DateTime.tryParse(json['published_at'].toString()) ??
                DateTime.now())
          : DateTime.now(),
      createdAt: json['created_at'] != null
          ? (DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now())
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'description': description,
      'source': source,
      'category': category,
      'is_published': isPublished,
      if (relatedClubId != null) 'related_club_id': relatedClubId,
      if (imagePath != null) 'image_path': imagePath,
      if (slug != null) 'slug': slug,
      'published_at': publishedAt.toUtc().toIso8601String(),
    };
  }

  AnnouncementModel copyWith({
    String? title,
    String? description,
    String? source,
    String? category,
    String? relatedClubId,
    String? imagePath,
    String? slug,
    bool? isPublished,
    DateTime? publishedAt,
    DateTime? createdAt,
  }) {
    return AnnouncementModel(
      id: id,
      title: title ?? this.title,
      description: description ?? this.description,
      source: source ?? this.source,
      category: category ?? this.category,
      relatedClubId: relatedClubId ?? this.relatedClubId,
      imagePath: imagePath ?? this.imagePath,
      slug: slug ?? this.slug,
      isPublished: isPublished ?? this.isPublished,
      publishedAt: publishedAt ?? this.publishedAt,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
