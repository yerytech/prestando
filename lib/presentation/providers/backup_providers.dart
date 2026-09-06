import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dartz/dartz.dart';
import 'package:prestando/core/errors/failures.dart';
import 'package:prestando/domain/entities/backup.dart';
import 'package:prestando/domain/usecases/backup/create_backup.dart';
import 'package:prestando/domain/usecases/backup/restore_backup.dart';
import 'package:prestando/domain/usecases/backup/get_backup_history.dart';
import 'package:prestando/data/repositories/backup_repository_impl.dart';
import 'package:prestando/data/datasources/remote/google_drive_datasource.dart';
import 'package:prestando/data/datasources/remote/google_auth_datasource.dart';
import 'package:prestando/data/models/backup_data.dart';
import 'package:prestando/data/services/cloud_backup_service.dart';
import 'package:prestando/core/constants/app_constants.dart';

class BackupNotifier extends ChangeNotifier {
  late final BackupRepositoryImpl _repository;
  late final CreateBackup _createBackup;
  late final RestoreBackup _restoreBackup;
  late final GetBackupHistory _getBackupHistory;
  final CloudBackupService _cloudBackupService;

  AsyncValue<List<Backup>> backupHistory = const AsyncValue.data([]);
  AsyncValue<Backup?> currentBackup = const AsyncValue.data(null);
  AsyncValue<String> backupStatus = const AsyncValue.data('');
  double progress = 0.0;
  bool isBackingUp = false;

  BackupNotifier(this._cloudBackupService) {
    _repository = BackupRepositoryImpl(
      driveDataSource: GoogleDriveDataSource(
        authDataSource: GoogleAuthDataSource(),
      ),
    );
    _createBackup = CreateBackup(_repository);
    _restoreBackup = RestoreBackup(_repository);
    _getBackupHistory = GetBackupHistory(_repository);
  }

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
        backupStatus =
            const AsyncValue.data('Respaldo creado exitosamente');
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
        backupStatus =
            const AsyncValue.data('Respaldo restaurado exitosamente');
        progress = 1.0;
      },
    );

    isBackingUp = false;
    notifyListeners();
    return result;
  }

  Future<bool> uploadToCloud() async {
    isBackingUp = true;
    backupStatus = const AsyncValue.data('Subiendo a Google Drive...');
    progress = 0.5;
    notifyListeners();

    try {
      final jsonData = await _repository.exportDataToJson();
      final dataMap = jsonDecode(jsonData) as Map<String, dynamic>;
      final backupData = BackupData(
        version: '1.0',
        appVersion: AppConstants.appVersion,
        lastBackup: DateTime.now(),
        data: dataMap,
      );

      final success = await _cloudBackupService.uploadBackup(backupData);
      if (success) {
        backupStatus =
            const AsyncValue.data('Respaldo subido a Drive exitosamente');
        progress = 1.0;
      } else {
        backupStatus = const AsyncValue.data('Error al subir respaldo');
      }
      isBackingUp = false;
      notifyListeners();
      return success;
    } catch (e) {
      backupStatus = AsyncValue.error(e, StackTrace.current);
      isBackingUp = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> downloadFromCloud() async {
    isBackingUp = true;
    backupStatus =
        const AsyncValue.data('Descargando respaldo de Drive...');
    progress = 0.3;
    notifyListeners();

    try {
      final backupData = await _cloudBackupService.downloadBackup();
      if (backupData == null) {
        backupStatus = const AsyncValue.data('No hay respaldo en Drive');
        isBackingUp = false;
        notifyListeners();
        return false;
      }

      await _repository.importDataFromJson(
        backupData.toJsonString(),
      );

      backupStatus =
          const AsyncValue.data('Respaldo descargado exitosamente');
      progress = 1.0;
      isBackingUp = false;
      notifyListeners();
      return true;
    } catch (e) {
      backupStatus = AsyncValue.error(e, StackTrace.current);
      isBackingUp = false;
      notifyListeners();
      return false;
    }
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

  void resetStatus() {
    backupStatus = const AsyncValue.data('');
    progress = 0.0;
    notifyListeners();
  }
}

final backupProvider = ChangeNotifierProvider<BackupNotifier>((ref) {
  final cloudBackupService = ref.read(cloudBackupServiceProvider.notifier);
  return BackupNotifier(cloudBackupService);
});
