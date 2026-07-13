import 'dart:io';
import 'package:dartz/dartz.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:crypto/crypto.dart';
import 'package:sqflite/sqflite.dart' show getDatabasesPath;
import '../../core/errors/failures.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/db_constants.dart';
import '../../domain/entities/backup.dart';
import '../../domain/repositories/backup_repository.dart';
import '../database/app_database.dart';
import '../datasources/remote/google_drive_datasource.dart';
import '../models/backup_model.dart';

class BackupRepositoryImpl implements BackupRepository {
  final GoogleDriveDataSource driveDataSource;

  BackupRepositoryImpl({required this.driveDataSource});

  @override
  Future<Either<Failure, Backup>> createBackup() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final backupDir = Directory(p.join(dir.path, 'backups'));
      if (!await backupDir.exists()) await backupDir.create(recursive: true);

      final timestamp = DateTime.now().millisecondsSinceEpoch.toString();
      final fileName = '${AppConstants.backupFileNamePrefix}_$timestamp${AppConstants.backupFileExtension}';
      final backupPath = p.join(backupDir.path, fileName);

      final dbPath = await _getDbPath();
      await File(dbPath).copy(backupPath);

      final file = File(backupPath);
      final fileSize = await file.length();
      final bytes = await file.readAsBytes();
      final hash = sha256.convert(bytes).toString();

      final backup = BackupModel(
        id: timestamp,
        fileName: fileName,
        fileSize: fileSize.toDouble(),
        createdAt: DateTime.now(),
        integrityHash: hash,
      );

      final db = await AppDatabase.database;
      await BackupModel.insert(db, backup);

      return Right(backup.toEntity());
    } catch (e) {
      return Left(BackupFailure(message: 'Error al crear respaldo: $e'));
    }
  }

  @override
  Future<Either<Failure, Backup>> restoreBackup(String filePath) async {
    try {
      final file = File(filePath);
      if (!await file.exists()) {
        return Left(RestoreFailure(message: 'Archivo de respaldo no encontrado'));
      }

      final dbPath = await _getDbPath();
      await AppDatabase.close();
      await file.copy(dbPath);

      await AppDatabase.database;
      final backup = BackupModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        fileName: p.basename(filePath),
        fileSize: await file.length().then((v) => v.toDouble()),
        createdAt: DateTime.now(),
      );

      return Right(backup.toEntity());
    } catch (e) {
      await AppDatabase.database;
      return Left(RestoreFailure(message: 'Error al restaurar respaldo: $e'));
    }
  }

  @override
  Future<Either<Failure, List<Backup>>> getBackupHistory() async {
    try {
      final db = await AppDatabase.database;
      final backups = await BackupModel.getAll(db);
      return Right(backups.map((m) => m.toEntity()).toList());
    } catch (e) {
      return Left(DatabaseFailure(message: 'Error al obtener historial: $e'));
    }
  }

  @override
  Future<Either<Failure, bool>> verifyBackupIntegrity(String filePath) async {
    try {
      final file = File(filePath);
      if (!await file.exists()) return const Right(false);
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) return const Right(false);
      if (bytes.length < 100) return const Right(false);
      return const Right(true);
    } catch (e) {
      return Right(false);
    }
  }

  @override
  Future<Either<Failure, void>> uploadBackupToDrive(Backup backup) async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final backupPath = p.join(dir.path, 'backups', backup.fileName);
      final fileId = await driveDataSource.uploadFile(backupPath, backup.fileName);

      final db = await AppDatabase.database;
      final model = BackupModel.fromEntity(backup.copyWith(
        googleDriveFileId: fileId,
        syncStatus: SyncStatus.synced,
      ));
      await BackupModel.update(db, model);

      return const Right(null);
    } catch (e) {
      return Left(BackupFailure(message: 'Error al subir backup a Drive: $e'));
    }
  }

  @override
  Future<Either<Failure, Backup>> downloadBackupFromDrive(String fileId) async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final downloadDir = Directory(p.join(dir.path, 'backups'));
      if (!await downloadDir.exists()) await downloadDir.create(recursive: true);

      final localPath = p.join(downloadDir.path, 'restored_backup${AppConstants.backupFileExtension}');
      await driveDataSource.downloadFile(fileId, localPath);

      final file = File(localPath);
      final size = await file.length();
      final backup = BackupModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        fileName: 'restored_backup${AppConstants.backupFileExtension}',
        fileSize: size.toDouble(),
        createdAt: DateTime.now(),
        googleDriveFileId: fileId,
      );

      return Right(backup.toEntity());
    } catch (e) {
      return Left(BackupFailure(message: 'Error al descargar backup: $e'));
    }
  }

  @override
  Future<Either<Failure, List<Backup>>> listDriveBackups() async {
    try {
      final files = await driveDataSource.listBackupFiles();
      final backups = files.map((f) => BackupModel(
        id: f.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
        fileName: f.name ?? 'unknown',
        fileSize: (f.size != null ? double.tryParse(f.size!) ?? 0 : 0),
        createdAt: f.createdTime != null ? DateTime.parse(f.createdTime!.toIso8601String()) : DateTime.now(),
        googleDriveFileId: f.id,
      )).toList();
      return Right(backups.map((m) => m.toEntity()).toList());
    } catch (e) {
      return Left(BackupFailure(message: 'Error al listar backups en Drive: $e'));
    }
  }

  @override
  Future<Either<Failure, void>> deleteDriveBackup(String fileId) async {
    try {
      await driveDataSource.deleteFile(fileId);
      return const Right(null);
    } catch (e) {
      return Left(BackupFailure(message: 'Error al eliminar backup: $e'));
    }
  }

  @override
  Future<Either<Failure, Backup>> getLatestBackup() async {
    try {
      final db = await AppDatabase.database;
      final latest = await BackupModel.getLatest(db);
      if (latest == null) return Left(NotFoundFailure(message: 'No hay respaldos'));
      return Right(latest.toEntity());
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> scheduleAutoBackup({
    required bool enabled,
    int? intervalHours,
  }) async {
    try {
      final db = await AppDatabase.database;
      await db.update(
        DbConstants.tableBusinessSettings,
        {
          'auto_backup_enabled': enabled ? 1 : 0,
          if (intervalHours != null) 'backup_interval_hours': intervalHours,
        },
        where: 'id = ?',
        whereArgs: [1],
      );
      return const Right(null);
    } catch (e) {
      return Left(DatabaseFailure(message: 'Error al configurar backup automático: $e'));
    }
  }

  Future<String> _getDbPath() async {
    final dbPath = await getDatabasesPath();
    return p.join(dbPath, DbConstants.databaseName);
  }
}
