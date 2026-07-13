import 'package:dartz/dartz.dart';
import '../../core/errors/failures.dart';
import '../entities/backup.dart';

abstract class BackupRepository {
  Future<Either<Failure, Backup>> createBackup();
  Future<Either<Failure, Backup>> restoreBackup(String filePath);
  Future<Either<Failure, List<Backup>>> getBackupHistory();
  Future<Either<Failure, bool>> verifyBackupIntegrity(String filePath);
  Future<Either<Failure, void>> uploadBackupToDrive(Backup backup);
  Future<Either<Failure, Backup>> downloadBackupFromDrive(String fileId);
  Future<Either<Failure, List<Backup>>> listDriveBackups();
  Future<Either<Failure, void>> deleteDriveBackup(String fileId);
  Future<Either<Failure, Backup>> getLatestBackup();
  Future<Either<Failure, void>> scheduleAutoBackup({required bool enabled, int? intervalHours});
}
