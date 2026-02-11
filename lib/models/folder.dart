class Folder {
  final String? id;
  final String title;
  final String type; // 'personal', 'client', or 'work'
  final String? workspaceId;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  Folder({
    this.id,
    required this.title,
    required this.type,
    this.workspaceId,
    this.createdAt,
    this.updatedAt,
  });

  factory Folder.fromJson(Map<String, dynamic> json) {
    return Folder(
      id: json['_id'] ?? json['id'],
      title: json['title'] ?? '',
      type: json['type'] ?? 'personal',
      workspaceId: json['workspace_id'] ?? json['workspaceId'],
      createdAt: json['createdAt'] != null 
          ? DateTime.parse(json['createdAt']) 
          : null,
      updatedAt: json['updatedAt'] != null 
          ? DateTime.parse(json['updatedAt']) 
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) '_id': id,
      'title': title,
      'type': type,
      if (workspaceId != null) 'workspace_id': workspaceId,
      if (createdAt != null) 'createdAt': createdAt!.toIso8601String(),
      if (updatedAt != null) 'updatedAt': updatedAt!.toIso8601String(),
    };
  }

  Folder copyWith({
    String? id,
    String? title,
    String? type,
    String? workspaceId,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Folder(
      id: id ?? this.id,
      title: title ?? this.title,
      type: type ?? this.type,
      workspaceId: workspaceId ?? this.workspaceId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  // Helper method to get display name for type
  String get typeDisplayName {
    switch (type.toLowerCase()) {
      case 'Personal':
        return 'Personal';
      case 'Client':
        return 'Client';
      case 'Company':
        return 'Company';
      default:
        return type;
    }
  }

  // Helper method to check folder type
  bool get isPersonal => type.toLowerCase() == 'Personal';
  bool get isClient => type.toLowerCase() == 'Client';
  bool get isWork => type.toLowerCase() == 'Company';
}
