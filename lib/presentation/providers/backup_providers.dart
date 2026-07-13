import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dartz/dartz.dart';
import 'package:prestando/core/errors/failures.dart';
import 'package:prestando/domain/entities/backup.dart';
import 'package:prestando/domain/usecases/backup/create_backup.dart';
import 'package:prestando/domain/usecases/backup/restore_backup.dart';
import 'package:prestando/domain/usecases/backup/upload_backup.dart';
import 'package:prestando/domain/usecases/backup/get_backup_history.dart';
import 'package:prestando/data/repositories/backup_repository_impl.dart';
import 'package:prestando/data/datasources/remote/google_drive_datasource.dart';

class BackupNotifier extends ChangeNotifier {
  final CreateBackup _createBackup;
  final RestoreBackup _restoreBackup;
  final UploadBackup _uploadBackup;
  final GetBackupHistory _getBackupHistory;
  final BackupRepositoryImpl _repository;

  AsyncValue<List<Backup>> backupHistory = const AsyncValue.data([]);
  AsyncValue<Backup?> currentBackup = const AsyncValue.data(null);
  AsyncValue<String> backupStatus = const AsyncValue.data('');
  double progress = 0.0;
  bool isBackingUp = false;

  BackupNotifier()
      : _repository = BackupRepositoryImpl(
          driveDataSource: GoogleDriveDataSource(),
        ),
        _createBackup = CreateBackup(
          BackupRepositoryImpl(driveDataSource: GoogleDriveDataSource()),
        ),
        _restoreBackup = RestoreBackup(
          BackupRepositoryImpl(driveDataSource: GoogleDriveDataSource()),
        ),
        _uploadBackup = UploadBackup(
          BackupRepositoryImpl(driveDataSource: GoogleDriveDataSource()),
        ),
        _getBackupHistory = GetBackupHistory(
          BackupRepositoryImpl(driveDataSource: GoogleDriveDataSource()),
        );

  Future<Either<Failure, Backup>> createBackup() async {
    isBackingUp = true;
    backupStatus = const AsyncValue.data('Creando respaldo...');
    progress = 0.3;
    notifyListeners();

    final result = await _createBackup.call();
    result.fold(
      (failure) {
        backupStatus = AsyncValue.error(failure, StackTrace.current);
      },
      (backup) {
        currentBackup = AsyncValue.data(backup);
        backupStatus = const AsyncValue.data('Respaldo creado exitosamente');
        progress = 1.0;
        loadHistory();
      },
    );

    isBackingUp = false;
    notifyListeners();
    return result;
  }

  Future<Either<Failure, Backup>> restoreBackup(String path) async {
    isBackingUp = true;
    backupStatus = const AsyncValue.data('Restaurando respaldo...');
    progress = 0.3;
    notifyListeners();

    final result = await _restoreBackup.call(path);
    result.fold(
      (failure) {
        backupStatus = AsyncValue.error(failure, StackTrace.current);
      },
      (backup) {
        currentBackup = AsyncValue.data(backup);
        backupStatus = const AsyncValue.data('Respaldo restaurado exitosamente');
        progress = 1.0;
      },
    );

    isBackingUp = false;
    notifyListeners();
    return result;
  }

  Future<Either<Failure, void>> uploadToDrive() async {
    final current = currentBackup.value;
    if (current == null) {
      return Left(BackupFailure(message: 'No hay respaldo para subir'));
    }

    backupStatus = const AsyncValue.data('Subiendo a Google Drive...');
    progress = 0.5;
    notifyListeners();

    final result = await _uploadBackup.call(current);
    result.fold(
      (failure) {
        backupStatus = AsyncValue.error(failure, StackTrace.current);
      },
      (_) {
        backupStatus = const AsyncValue.data('Respaldo subido a Drive exitosamente');
        progress = 1.0;
      },
    );

    notifyListeners();
    return result;
  }

  Future<void> loadHistory() async {
    final result = await _getBackupHistory.call();
    result.fold(
      (failure) {
        backupHistory = AsyncValue.error(failure, StackTrace.current);
      },
      (backups) {
        backupHistory = AsyncValue.data(backups);
      },
    );
    notifyListeners();
  }

  Future<Either<Failure, List<Backup>>> listDriveBackups() async {
    try {
      final result = await _repository.listDriveBackups();
      return result;
    } catch (e) {
      return Left(BackupFailure(message: e.toString()));
    }
  }

  Future<Either<Failure, Backup>> downloadFromDrive(String fileId) async {
    isBackingUp = true;
    backupStatus = const AsyncValue.data('Descargando respaldo de Drive...');
    progress = 0.3;
    notifyListeners();

    try {
      final result = await _repository.downloadBackupFromDrive(fileId);
      result.fold(
        (failure) {
          backupStatus = AsyncValue.error(failure, StackTrace.current);
        },
        (backup) {
          currentBackup = AsyncValue.data(backup);
          backupStatus = const AsyncValue.data('Respaldo descargado exitosamente');
          progress = 1.0;
        },
      );
      return result;
    } catch (e) {
      backupStatus = AsyncValue.error(e, StackTrace.current);
      return Left(BackupFailure(message: e.toString()));
    } finally {
      isBackingUp = false;
      notifyListeners();
    }
  }

  void resetStatus() {
    backupStatus = const AsyncValue.data('');
    progress = 0.0;
    notifyListeners();
  }
}

final backupProvider = ChangeNotifierProvider<BackupNotifier>((ref) {
  return BackupNotifier();
});
