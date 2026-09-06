class AppConstants {
  AppConstants._();

  static const String appName = 'Prestando';
  static const String appVersion = '1.0.0';
  static const String companyName = 'Mi Negocio';
  static const String currencySymbol = 'RD\$';
  static const String currencyCode = 'DOP';

  static const int searchDebounceMilliseconds = 300;
  static const int animationDurationMilliseconds = 300;

  static const double thermalPrintMaxWidth = 48.0;
  static const int thermalPrintCharsPerLine = 32;

  static const String googleDriveAppFolderName = 'PrestandoBackups';
  static const String backupFileNamePrefix = 'prestando_backup';
  static const String backupFileExtension = '.db';
  static const String backupJsonFileName = 'prestando_backup.json';
  static const String backupZipExtension = '.zip';

  static const int maxRecentBackups = 10;

  static const double defaultInterestRate = 10.0;
  static const int defaultLoanTermWeeks = 4;
  static const int defaultLoanTermMonths = 1;
}
