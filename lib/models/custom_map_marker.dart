class CustomMapMarker {
  final String? id;
  final double latitude;
  final double longitude;
  final String title;
  final String comment;
  final String color;
  final List<String> photos;
  final List<String> videos;
  final String? userId;

  CustomMapMarker({
    this.id,
    required this.latitude,
    required this.longitude,
    required this.title,
    required this.comment,
    required this.color,
    this.photos = const [],
    this.videos = const [],
    this.userId,
  });

  factory CustomMapMarker.fromJson(Map<String, dynamic> json) {
    return CustomMapMarker(
      id: json['_id'],
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      title: json['title'] ?? '',
      comment: json['comment'] ?? '',
      color: json['color'] ?? '#ff0000',
      photos: List<String>.from(json['photos'] ?? []),
      videos: List<String>.from(json['videos'] ?? []),
      userId: json['userId'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) '_id': id,
      'latitude': latitude,
      'longitude': longitude,
      'title': title,
      'comment': comment,
      'color': color,
      'photos': photos,
      'videos': videos,
      if (userId != null) 'userId': userId,
    };
  }
}
