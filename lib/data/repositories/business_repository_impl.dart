import 'package:dartz/dartz.dart';
import '../../core/errors/failures.dart';
import '../../domain/repositories/business_repository.dart';
import '../database/app_database.dart';
import '../../core/constants/db_constants.dart';

class BusinessRepositoryImpl implements BusinessRepository {
  @override
  Future<Either<Failure, BusinessSettings>> getSettings() async {
    try {
      final db = await AppDatabase.database;
      final maps = await db.query(DbConstants.tableBusinessSettings, where: 'id = ?', whereArgs: [1]);
      if (maps.isEmpty) {
        return Right(const BusinessSettings());
      }
      final map = maps.first;
      return Right(BusinessSettings(
        businessName: map['business_name'] as String? ?? 'Mi Negocio',
        logoPath: map['logo_path'] as String?,
        address: map['address'] as String?,
        phone: map['phone'] as String?,
        email: map['email'] as String?,
        rnc: map['rnc'] as String?,
        defaultCumulativeInterest: (map['default_cumulative_interest'] as int?) == 1,
        defaultLoanType: map['default_loan_type'] as String? ?? 'weekly',
        backupIntervalHours: map['backup_interval_hours'] as int? ?? 24,
        autoBackupEnabled: (map['auto_backup_enabled'] as int?) == 1,
        notificationsEnabled: (map['notifications_enabled'] as int?) == 1,
        darkMode: (map['dark_mode'] as int?) == 1,
        language: map['language'] as String? ?? 'es',
      ));
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> updateSettings(BusinessSettings settings) async {
    try {
      final db = await AppDatabase.database;
      await db.update(
        DbConstants.tableBusinessSettings,
        {
          'business_name': settings.businessName,
          'logo_path': settings.logoPath,
          'address': settings.address,
          'phone': settings.phone,
          'email': settings.email,
          'rnc': settings.rnc,
          'default_cumulative_interest': settings.defaultCumulativeInterest ? 1 : 0,
          'default_loan_type': settings.defaultLoanType,
          'backup_interval_hours': settings.backupIntervalHours,
          'auto_backup_enabled': settings.autoBackupEnabled ? 1 : 0,
          'notifications_enabled': settings.notificationsEnabled ? 1 : 0,
          'dark_mode': settings.darkMode ? 1 : 0,
          'language': settings.language,
        },
        where: 'id = ?',
        whereArgs: [1],
      );
      return const Right(null);
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> saveLogoPath(String path) async {
    try {
      final db = await AppDatabase.database;
      await db.update(
        DbConstants.tableBusinessSettings,
        {'logo_path': path},
        where: 'id = ?',
        whereArgs: [1],
      );
      return const Right(null);
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }
}
