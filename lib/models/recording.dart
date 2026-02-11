class Recording {
  final String id;
  final String title;
  final String filePath;
  final String folderName;
  final String folderId;
  final String duration; // formatted duration string
  final int durationInSeconds;
  final DateTime createdAt;
  final String type;
  final String language;
  final String priority;
  final bool isTranscribed;
  final bool isTranslated;
  final double processingCost;
  final DateTime? deletedAt;

  Recording({
    required this.id,
    required this.title,
    required this.filePath,
    required this.folderName,
    required this.folderId,
    required this.duration,
    required this.durationInSeconds,
    required this.createdAt,
    this.type = 'Client',
    this.language = 'English',
    this.priority = 'High',
    this.isTranscribed = false,
    this.isTranslated = false,
    this.processingCost = 0.0,
    this.deletedAt,
  });

  String get formattedDate {
    final now = DateTime.now();
    final difference = now.difference(createdAt);

    if (difference.inMinutes < 60) {
      return '${difference.inMinutes} minutes ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours} hours ago';
    } else if (difference.inDays == 1) {
      return 'Yesterday';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} days ago';
    } else {
      return '${createdAt.day}/${createdAt.month}/${createdAt.year}';
    }
  }

  String get fullDateString {
    const days = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];

    final dayName = days[createdAt.weekday - 1];
    final monthName = months[createdAt.month - 1];
    final hour = createdAt.hour > 12
        ? createdAt.hour - 12
        : (createdAt.hour == 0 ? 12 : createdAt.hour);
    final amPm = createdAt.hour >= 12 ? 'PM' : 'AM';
    final minute = createdAt.minute.toString().padLeft(2, '0');

    return '$dayName, $monthName ${createdAt.day}, ${createdAt.year} at $hour:$minute $amPm';
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'filePath': filePath,
      'folderName': folderName,
      'folderId': folderId,
      'duration': duration,
      'durationInSeconds': durationInSeconds,
      'createdAt': createdAt.toIso8601String(),
      'type': type,
      'language': language,
      'priority': priority,
      'isTranscribed': isTranscribed,
      'isTranslated': isTranslated,
      'processingCost': processingCost,
      'deletedAt': deletedAt?.toIso8601String(),
    };
  }

  factory Recording.fromJson(Map<String, dynamic> json) {
    return Recording(
      id: json['id'],
      title: json['title'],
      filePath: json['filePath'],
      folderName: json['folderName'],
      folderId: json['folderId'],
      duration: json['duration'],
      durationInSeconds: json['durationInSeconds'],
      createdAt: DateTime.parse(json['createdAt']),
      type: json['type'] ?? 'Client',
      language: json['language'] ?? 'English',
      priority: json['priority'] ?? 'High',
      isTranscribed: json['isTranscribed'] ?? false,
      isTranslated: json['isTranslated'] ?? false,
      processingCost: (json['processingCost'] ?? 0.0).toDouble(),
      deletedAt: json['deletedAt'] != null
          ? DateTime.parse(json['deletedAt'])
          : null,
    );
  }

  Recording copyWith({
    String? id,
    String? title,
    String? filePath,
    String? folderName,
    String? folderId,
    String? duration,
    int? durationInSeconds,
    DateTime? createdAt,
    String? type,
    String? language,
    String? priority,
    bool? isTranscribed,
    bool? isTranslated,
    double? processingCost,
    DateTime? deletedAt,
  }) {
    return Recording(
      id: id ?? this.id,
      title: title ?? this.title,
      filePath: filePath ?? this.filePath,
      folderName: folderName ?? this.folderName,
      folderId: folderId ?? this.folderId,
      duration: duration ?? this.duration,
      durationInSeconds: durationInSeconds ?? this.durationInSeconds,
      createdAt: createdAt ?? this.createdAt,
      type: type ?? this.type,
      language: language ?? this.language,
      priority: priority ?? this.priority,
      isTranscribed: isTranscribed ?? this.isTranscribed,
      isTranslated: isTranslated ?? this.isTranslated,
      processingCost: processingCost ?? this.processingCost,
      deletedAt: deletedAt ?? this.deletedAt,
    );
  }
}

class Folder {
  final String id;
  final String name;
  final int recordingCount;
  final DateTime createdAt;

  Folder({
    required this.id,
    required this.name,
    this.recordingCount = 0,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'recordingCount': recordingCount,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory Folder.fromJson(Map<String, dynamic> json) {
    return Folder(
      id: json['id'],
      name: json['name'],
      recordingCount: json['recordingCount'] ?? 0,
      createdAt: DateTime.parse(json['createdAt']),
    );
  }

  Folder copyWith({
    String? id,
    String? name,
    int? recordingCount,
    DateTime? createdAt,
  }) {
    return Folder(
      id: id ?? this.id,
      name: name ?? this.name,
      recordingCount: recordingCount ?? this.recordingCount,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
