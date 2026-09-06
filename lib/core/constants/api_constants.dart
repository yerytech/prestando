class ApiConstants {
  ApiConstants._();

  static const String googleDriveScope = 'https://www.googleapis.com/auth/drive.file';
  static const String googleDriveMimeTypeFolder = 'application/vnd.google-apps.folder';
  static const String googleDriveMimeTypeJson = 'application/json';
  static const String googleDriveMimeTypeZip = 'application/zip';
  static const String googleDriveMimeTypeSqlite = 'application/vnd.sqlite3';

  static const int googleDriveUploadChunkSize = 262144;
  static const int googleDriveMaxRetries = 3;
  static const Duration googleDriveTimeout = Duration(seconds: 60);

  static const String backupMimeType = 'application/json';
}
