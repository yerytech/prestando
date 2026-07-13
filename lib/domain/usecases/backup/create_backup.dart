import 'package:dartz/dartz.dart';
import '../../../core/errors/failures.dart';
import '../../entities/backup.dart';
import '../../repositories/backup_repository.dart';

class CreateBackup {
  final BackupRepository repository;

  CreateBackup(this.repository);

  Future<Either<Failure, Backup>> call() => repository.createBackup();
}
