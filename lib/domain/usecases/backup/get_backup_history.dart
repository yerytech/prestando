import 'package:dartz/dartz.dart';
import '../../../core/errors/failures.dart';
import '../../entities/backup.dart';
import '../../repositories/backup_repository.dart';

class GetBackupHistory {
  final BackupRepository repository;

  GetBackupHistory(this.repository);

  Future<Either<Failure, List<Backup>>> call() => repository.getBackupHistory();
}
