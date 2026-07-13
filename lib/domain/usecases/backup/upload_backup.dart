import 'package:dartz/dartz.dart';
import '../../../core/errors/failures.dart';
import '../../entities/backup.dart';
import '../../repositories/backup_repository.dart';

class UploadBackup {
  final BackupRepository repository;

  UploadBackup(this.repository);

  Future<Either<Failure, void>> call(Backup backup) {
    return repository.uploadBackupToDrive(backup);
  }
}
