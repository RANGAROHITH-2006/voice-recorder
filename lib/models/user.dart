class User {
  final String? id;
  final String? email;
  final String? firstName;
  final String? lastName;
  final String? firebaseUserId;
  final String? deviceId;
  final bool? isSubscribe;
  final bool? isProUser;
  final String? createdAt;
  final String? updatedAt;
  final String? profileImageUrl;

  User({
    this.id,
    this.email,
    this.firstName,
    this.lastName,
    this.firebaseUserId,
    this.deviceId,
    this.isSubscribe,
    this.isProUser,
    this.createdAt,
    this.updatedAt,
    this.profileImageUrl,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['_id'] ?? json['id'],
      email: json['email'],
      firstName: json['firstName'],
      lastName: json['lastName'],
      firebaseUserId: json['firebaseUserId'],
      deviceId: json['deviceId'],
      isSubscribe: json['isSubscribe'],
      isProUser: json['isProUser'],
      createdAt: json['createdAt'],
      updatedAt: json['updatedAt'],
      profileImageUrl: json['profileImageUrl'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      '_id': id,
      'email': email,
      'firstName': firstName,
      'lastName': lastName,
      'firebaseUserId': firebaseUserId,
      'deviceId': deviceId,
      'isSubscribe': isSubscribe,
      'isProUser': isProUser,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
      'profileImageUrl': profileImageUrl,
    };
  }

  User copyWith({
    String? id,
    String? email,
    String? firstName,
    String? lastName,
    String? firebaseUserId,
    String? deviceId,
    bool? isSubscribe,
    bool? isProUser,
    String? createdAt,
    String? updatedAt,
    String? profileImageUrl,
  }) {
    return User(
      id: id ?? this.id,
      email: email ?? this.email,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      firebaseUserId: firebaseUserId ?? this.firebaseUserId,
      deviceId: deviceId ?? this.deviceId,
      isSubscribe: isSubscribe ?? this.isSubscribe,
      isProUser: isProUser ?? this.isProUser,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      profileImageUrl: profileImageUrl ?? this.profileImageUrl,
    );
  }
}
