import 'package:dartz/dartz.dart';
import '../../../core/errors/failures.dart';
import '../../repositories/backup_repository.dart';

class VerifyBackupIntegrity {
  final BackupRepository repository;

  VerifyBackupIntegrity(this.repository);

  Future<Either<Failure, bool>> call(String filePath) {
    return repository.verifyBackupIntegrity(filePath);
  }
}
