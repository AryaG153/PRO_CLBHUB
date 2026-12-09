class ClubModel {
  final String id;
  final String name;
  final String category;
  final String description;
  final String president;
  final String activities;
  final String icon;
  final String? logoUrl;
  final bool featured;
  final bool isActive;
  final bool needsAdminReview;
  final int memberCount;
  final bool isJoined;
  final String membershipStatus; // 'active', 'pending', 'none'
  final DateTime? createdAt;

  // Backward-compatibility getter for iconName
  String get iconName => icon;

  ClubModel({
    required this.id,
    required this.name,
    required this.category,
    required this.description,
    this.president = 'Placeholder: President (TBD)',
    this.activities = '',
    this.icon = '✨',
    this.logoUrl,
    this.featured = false,
    this.isActive = true,
    this.needsAdminReview = false,
    this.memberCount = 0,
    this.isJoined = false,
    this.membershipStatus = 'none',
    this.createdAt,
  });

  factory ClubModel.fromJson(
    Map<String, dynamic> json, {
    bool isJoined = false,
    String membershipStatus = 'none',
    int? calculatedMemberCount,
  }) {
    final rawPresident = json['president'] as String?;
    final rawActivities = json['activities'] as String?;
    final rawIcon = (json['icon'] ?? json['icon_name']) as String?;

    return ClubModel(
      id: json['id'].toString(),
      name: json['name'] as String? ?? 'Unnamed Club',
      category: json['category'] as String? ?? 'General',
      description: json['description'] as String? ?? '',
      president: (rawPresident != null && rawPresident.trim().isNotEmpty)
          ? rawPresident
          : 'Placeholder: President (TBD)',
      activities: (rawActivities != null && rawActivities.trim().isNotEmpty)
          ? rawActivities
          : '',
      icon: (rawIcon != null && rawIcon.trim().isNotEmpty)
          ? rawIcon.trim()
          : '✨',
      logoUrl: json['logo_url'] as String?,
      featured: json['featured'] as bool? ?? false,
      isActive: json['is_active'] as bool? ?? true,
      needsAdminReview: json['needs_admin_review'] as bool? ?? false,
      memberCount: calculatedMemberCount ?? (json['member_count'] as int? ?? 0),
      isJoined: isJoined,
      membershipStatus: isJoined
          ? (membershipStatus != 'none' ? membershipStatus : 'active')
          : membershipStatus,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'category': category,
      'description': description,
      'president': president,
      'activities': activities,
      'icon': icon.isNotEmpty ? icon : '✨',
      if (logoUrl != null && logoUrl!.isNotEmpty) 'logo_url': logoUrl,
      'featured': featured,
      'is_active': isActive,
      'needs_admin_review': needsAdminReview,
    };
  }

  ClubModel copyWith({
    String? name,
    String? category,
    String? description,
    String? president,
    String? activities,
    String? icon,
    String? logoUrl,
    bool? featured,
    bool? isActive,
    bool? needsAdminReview,
    int? memberCount,
    bool? isJoined,
    String? membershipStatus,
  }) {
    return ClubModel(
      id: id,
      name: name ?? this.name,
      category: category ?? this.category,
      description: description ?? this.description,
      president: president ?? this.president,
      activities: activities ?? this.activities,
      icon: icon ?? this.icon,
      logoUrl: logoUrl ?? this.logoUrl,
      featured: featured ?? this.featured,
      isActive: isActive ?? this.isActive,
      needsAdminReview: needsAdminReview ?? this.needsAdminReview,
      memberCount: memberCount ?? this.memberCount,
      isJoined: isJoined ?? this.isJoined,
      membershipStatus: membershipStatus ?? this.membershipStatus,
      createdAt: createdAt,
    );
  }
}
