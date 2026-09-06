class CloudConfig {
  CloudConfig._();

  static const String driveAppdataScope =
      'https://www.googleapis.com/auth/drive.appdata';

  static const String backupFileName = 'prestando_backup.json';

  static const String _webClientId =
      '901381021784-9n5cto4k8l0i7fu709192rtaaghf1gon.apps.googleusercontent.com';

  static String get webClientId => _webClientId;
}
