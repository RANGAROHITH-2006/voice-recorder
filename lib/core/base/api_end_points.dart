class ApiEndPoints {
  // Base URL - Change this based on your environment
  static const String localbaseUrl = 'https://untruthful-unleisured-saran.ngrok-free.dev';
  static const String livebaseUrl = 'https://audiorecording.zooq.app';

  // Auth Endpoints
  static Future<String> get googleLogin async => '$livebaseUrl/api/auth/google';
  static Future<String> get appleLogin async => '$livebaseUrl/api/auth/apple';
  static Future<String> get logOut async => '$livebaseUrl/api/auth/logout';
  static String get deleteUser => '$livebaseUrl/api/auth/delete/';

  // Folder Endpoints
  static Future<String> get createSection async => '$livebaseUrl/api/section';
  static Future<String> get getSections async => '$livebaseUrl/api/section';

  // Audio Upload Endpoint
  static String uploadAudio(String folderId) => '$livebaseUrl/api/upload/$folderId';
}
