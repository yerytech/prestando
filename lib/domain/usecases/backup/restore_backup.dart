import 'package:dartz/dartz.dart';
import '../../../core/errors/failures.dart';
import '../../entities/backup.dart';
import '../../repositories/backup_repository.dart';

class RestoreBackup {
  final BackupRepository repository;

  RestoreBackup(this.repository);

  Future<Either<Failure, Backup>> call(String filePath) async {
    final integrity = await repository.verifyBackupIntegrity(filePath);
    return integrity.fold(
      (failure) => Left(failure),
      (valid) {
        if (!valid) {
          return Left(RestoreFailure(message: 'El archivo de respaldo está dañado o es inválido'));
        }
        return repository.restoreBackup(filePath);
      },
    );
  }
}
