class Landmark {
  final String id;
  final String name;
  final String nameAm;
  final String type;
  final String category;
  final String kebele;
  final double latitude;
  final double longitude;
  final String nearbyLandmark;
  final String verificationStatus;
  final List<String> keywords;

  Landmark({
    required this.id,
    required this.name,
    required this.nameAm,
    required this.type,
    required this.category,
    required this.kebele,
    required this.latitude,
    required this.longitude,
    required this.nearbyLandmark,
    required this.verificationStatus,
    required this.keywords,
  });

  factory Landmark.fromJson(Map<String, dynamic> json) {
    return Landmark(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      nameAm: json['name_am'] ?? '',
      type: json['type'] ?? '',
      category: json['category'] ?? '',
      kebele: json['kebele'] ?? '',
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      nearbyLandmark: json['nearby_landmark'] ?? '',
      verificationStatus: json['verification_status'] ?? '',
      keywords: (json['keywords'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'name_am': nameAm,
      'type': type,
      'category': category,
      'kebele': kebele,
      'latitude': latitude,
      'longitude': longitude,
      'nearby_landmark': nearbyLandmark,
      'verification_status': verificationStatus,
      'keywords': keywords,
    };
  }

  /// Search matching English or Amharic name, category, kebele, or keywords
  bool matches(String query) {
    final q = query.toLowerCase().trim();
    if (q.isEmpty) return false;
    return name.toLowerCase().contains(q) ||
        nameAm.toLowerCase().contains(q) ||
        type.toLowerCase().contains(q) ||
        category.toLowerCase().contains(q) ||
        kebele.toLowerCase().contains(q) ||
        keywords.any((k) => k.toLowerCase().contains(q));
  }

  /// Formatted bilingual display string
  String get displayName => "$nameAm ($name)";
}

class LandmarkMatch {
  final Landmark landmark;
  final double distanceMeters;

  LandmarkMatch({required this.landmark, required this.distanceMeters});

  String get localizedDescription {
    if (distanceMeters < 50) {
      return landmark.displayName;
    } else {
      return "${landmark.displayName} (~${distanceMeters.toStringAsFixed(0)}m)";
    }
  }
}
