class Audio {
  final String id;
  final String sectionId;
  final String userId;
  final String title;
  final String language;
  final String priority;
  final String filePath;
  final bool isTranscriptGenerated;
  final bool isTranslated;
  final DateTime timestamp;

  Audio({
    required this.id,
    required this.sectionId,
    required this.userId,
    required this.title,
    required this.language,
    required this.priority,
    required this.filePath,
    required this.isTranscriptGenerated,
    required this.isTranslated,
    required this.timestamp,
  });

  factory Audio.fromJson(Map<String, dynamic> json) {
    return Audio(
      id: json['_id'] ?? '',
      sectionId: json['sectionId'] ?? '',
      userId: json['userId'] ?? '',
      title: json['title'] ?? '',
      language: json['language'] ?? '',
      priority: json['priority'] ?? 1,
      filePath: json['filePath'] ?? '',
      isTranscriptGenerated: json['isTranscriptGenerated'] ?? false,
      isTranslated: json['isTranslated'] ?? false,
      timestamp: json['timestamp'] != null
          ? DateTime.parse(json['timestamp'])
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      '_id': id,
      'sectionId': sectionId,
      'userId': userId,
      'title': title,
      'language': language,
      'priority': priority,
      'filePath': filePath,
      'isTranscriptGenerated': isTranscriptGenerated,
      'isTranslated': isTranslated,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  Audio copyWith({
    String? id,
    String? sectionId,
    String? userId,
    String? title,
    String? language,
    String? priority,
    String? filePath,
    bool? isTranscriptGenerated,
    bool? isTranslated,
    DateTime? timestamp,
  }) {
    return Audio(
      id: id ?? this.id,
      sectionId: sectionId ?? this.sectionId,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      language: language ?? this.language,
      priority: priority ?? this.priority,
      filePath: filePath ?? this.filePath,
      isTranscriptGenerated: isTranscriptGenerated ?? this.isTranscriptGenerated,
      isTranslated: isTranslated ?? this.isTranslated,
      timestamp: timestamp ?? this.timestamp,
    );
  }
}
