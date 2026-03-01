class UserProfile {
  final String? id;
  final String name;
  final String? email;
  final String? university;
  final String? field;
  final String? goal;
  final List<String> skills;
  final String? timeline;
  final String preference;
  final DateTime? createdAt;

  UserProfile({
    this.id,
    required this.name,
    this.email,
    this.university,
    this.field,
    this.goal,
    this.skills = const [],
    this.timeline,
    this.preference = 'local',
    this.createdAt,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'],
      name: json['name'] ?? '',
      email: json['email'],
      university: json['university'],
      field: json['field'],
      goal: json['goal'],
      skills: (json['skills'] as List<dynamic>?)?.cast<String>() ?? [],
      timeline: json['timeline'],
      preference: json['preference'] ?? 'local',
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      if (email != null) 'email': email,
      if (university != null) 'university': university,
      if (field != null) 'field': field,
      if (goal != null) 'goal': goal,
      'skills': skills,
      if (timeline != null) 'timeline': timeline,
      'preference': preference,
    };
  }

  factory UserProfile.fromOnboarding(Map<String, dynamic> profile) {
    return UserProfile(
      name: profile['name'] ?? 'Student',
      university: profile['university'],
      field: profile['field'],
      goal: profile['goal'],
      skills: (profile['skills'] as List<dynamic>?)?.cast<String>() ?? [],
      timeline: profile['timeline'],
      preference: profile['preference'] ?? 'local',
    );
  }
}
