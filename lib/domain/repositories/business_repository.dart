import 'package:dartz/dartz.dart';
import '../../core/errors/failures.dart';

class BusinessSettings {
  final String businessName;
  final String? logoPath;
  final String? address;
  final String? phone;
  final String? email;
  final String? rnc;
  final bool defaultCumulativeInterest;
  final String defaultLoanType;
  final int backupIntervalHours;
  final bool autoBackupEnabled;
  final bool notificationsEnabled;
  final bool darkMode;
  final String language;
  final String defaultPaperSize;
  final bool lateFeeEnabled;
  final double lateFeeRate;
  final int lateFeeGraceDays;

  const BusinessSettings({
    this.businessName = 'Mi Negocio',
    this.logoPath,
    this.address,
    this.phone,
    this.email,
    this.rnc,
    this.defaultCumulativeInterest = true,
    this.defaultLoanType = 'weekly',
    this.backupIntervalHours = 24,
    this.autoBackupEnabled = false,
    this.notificationsEnabled = true,
    this.darkMode = false,
    this.language = 'es',
    this.defaultPaperSize = 'mm80',
    this.lateFeeEnabled = false,
    this.lateFeeRate = 5.0,
    this.lateFeeGraceDays = 0,
  });

  BusinessSettings copyWith({
    String? businessName,
    String? logoPath,
    String? address,
    String? phone,
    String? email,
    String? rnc,
    bool? defaultCumulativeInterest,
    String? defaultLoanType,
    int? backupIntervalHours,
    bool? autoBackupEnabled,
    bool? notificationsEnabled,
    bool? darkMode,
    String? language,
    String? defaultPaperSize,
    bool? lateFeeEnabled,
    double? lateFeeRate,
    int? lateFeeGraceDays,
  }) {
    return BusinessSettings(
      businessName: businessName ?? this.businessName,
      logoPath: logoPath ?? this.logoPath,
      address: address ?? this.address,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      rnc: rnc ?? this.rnc,
      defaultCumulativeInterest: defaultCumulativeInterest ?? this.defaultCumulativeInterest,
      defaultLoanType: defaultLoanType ?? this.defaultLoanType,
      backupIntervalHours: backupIntervalHours ?? this.backupIntervalHours,
      autoBackupEnabled: autoBackupEnabled ?? this.autoBackupEnabled,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      darkMode: darkMode ?? this.darkMode,
      language: language ?? this.language,
      defaultPaperSize: defaultPaperSize ?? this.defaultPaperSize,
      lateFeeEnabled: lateFeeEnabled ?? this.lateFeeEnabled,
      lateFeeRate: lateFeeRate ?? this.lateFeeRate,
      lateFeeGraceDays: lateFeeGraceDays ?? this.lateFeeGraceDays,
    );
  }
}

abstract class BusinessRepository {
  Future<Either<Failure, BusinessSettings>> getSettings();
  Future<Either<Failure, void>> updateSettings(BusinessSettings settings);
  Future<Either<Failure, void>> saveLogoPath(String path);
  Future<Either<Failure, String>> saveLogoPermanently(String sourcePath);
  Future<Either<Failure, void>> deleteLogo();
}
