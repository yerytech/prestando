import 'dart:io';

import 'package:dartz/dartz.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/errors/failures.dart';
import '../../domain/repositories/business_repository.dart';
import '../database/app_database.dart';
import '../../core/constants/db_constants.dart';

class BusinessRepositoryImpl implements BusinessRepository {
  @override
  Future<Either<Failure, BusinessSettings>> getSettings() async {
    try {
      final db = await AppDatabase.database;
      final maps = await db.query(
        DbConstants.tableBusinessSettings,
        where: 'id = ?',
        whereArgs: [1],
      );
      if (maps.isEmpty) {
        return Right(const BusinessSettings());
      }
      final map = maps.first;
      return Right(
        BusinessSettings(
          businessName: map['business_name'] as String? ?? 'Mi Negocio',
          logoPath: map['logo_path'] as String?,
          address: map['address'] as String?,
          phone: map['phone'] as String?,
          email: map['email'] as String?,
          rnc: map['rnc'] as String?,
          defaultCumulativeInterest:
              (map['default_cumulative_interest'] as int?) == 1,
          defaultLoanType: map['default_loan_type'] as String? ?? 'weekly',
          backupIntervalHours: map['backup_interval_hours'] as int? ?? 24,
          autoBackupEnabled: (map['auto_backup_enabled'] as int?) == 1,
          notificationsEnabled: (map['notifications_enabled'] as int?) == 1,
          darkMode: (map['dark_mode'] as int?) == 1,
          language: map['language'] as String? ?? 'es',
          defaultPaperSize: map['default_paper_size'] as String? ?? 'mm80',
          lateFeeEnabled: (map['late_fee_enabled'] as int?) == 1,
          lateFeeRate: (map['late_fee_rate'] as num?)?.toDouble() ?? 5.0,
          lateFeeGraceDays: (map['late_fee_grace_days'] as int?) ?? 0,
        ),
      );
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> updateSettings(
    BusinessSettings settings,
  ) async {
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
          'default_cumulative_interest': settings.defaultCumulativeInterest
              ? 1
              : 0,
          'default_loan_type': settings.defaultLoanType,
          'backup_interval_hours': settings.backupIntervalHours,
          'auto_backup_enabled': settings.autoBackupEnabled ? 1 : 0,
          'notifications_enabled': settings.notificationsEnabled ? 1 : 0,
          'dark_mode': settings.darkMode ? 1 : 0,
          'language': settings.language,
          'default_paper_size': settings.defaultPaperSize,
          'late_fee_enabled': settings.lateFeeEnabled ? 1 : 0,
          'late_fee_rate': settings.lateFeeRate,
          'late_fee_grace_days': settings.lateFeeGraceDays,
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

  @override
  Future<Either<Failure, String>> saveLogoPermanently(String sourcePath) async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final ext = p.extension(sourcePath);
      final targetPath = p.join(dir.path, 'business_logo$ext');

      final targetFile = File(targetPath);
      if (await targetFile.exists()) {
        await targetFile.delete();
      }

      final sourceFile = File(sourcePath);
      await sourceFile.copy(targetPath);

      final db = await AppDatabase.database;
      await db.update(
        DbConstants.tableBusinessSettings,
        {'logo_path': targetPath},
        where: 'id = ?',
        whereArgs: [1],
      );

      return Right(targetPath);
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deleteLogo() async {
    try {
      final result = await getSettings();
      return await result.fold((failure) => Left(failure), (settings) async {
        if (settings.logoPath != null) {
          final file = File(settings.logoPath!);
          if (await file.exists()) {
            await file.delete();
          }
        }
        final db = await AppDatabase.database;
        await db.update(
          DbConstants.tableBusinessSettings,
          {'logo_path': null},
          where: 'id = ?',
          whereArgs: [1],
        );
        return const Right(null);
      });
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }
}
