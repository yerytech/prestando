import 'dart:convert';
import 'dart:io';
import 'package:dartz/dartz.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:crypto/crypto.dart';
import 'package:sqflite/sqflite.dart' show getDatabasesPath;
import '../../core/errors/failures.dart';
import '../../core/errors/exceptions.dart';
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

  // ───────────────────── Backup Local (.db) ─────────────────────

  @override
  Future<Either<Failure, Backup>> createBackup() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final backupDir = Directory(p.join(dir.path, 'backups'));
      if (!await backupDir.exists()) await backupDir.create(recursive: true);

      final timestamp = DateTime.now().millisecondsSinceEpoch.toString();
      final fileName =
          '${AppConstants.backupFileNamePrefix}_$timestamp${AppConstants.backupFileExtension}';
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
        return Left(RestoreFailure(
            message: 'Archivo de respaldo no encontrado'));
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
      return Left(
          RestoreFailure(message: 'Error al restaurar respaldo: $e'));
    }
  }

  @override
  Future<Either<Failure, List<Backup>>> getBackupHistory() async {
    try {
      final db = await AppDatabase.database;
      final backups = await BackupModel.getAll(db);
      return Right(backups.map((m) => m.toEntity()).toList());
    } catch (e) {
      return Left(
          DatabaseFailure(message: 'Error al obtener historial: $e'));
    }
  }

  @override
  Future<Either<Failure, bool>> verifyBackupIntegrity(
      String filePath) async {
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

  // ───────────────────── Backup Google Drive (JSON) ─────────────────────

  /// Sube un backup a Google Drive en formato JSON.
  ///
  /// El flujo es:
  /// 1. Exporta todos los datos de SQLite a un JSON.
  /// 2. Sube el JSON a Google Drive (crea o actualiza prestando_backup.json).
  /// 3. Actualiza el registro en backup_history.
  @override
  Future<Either<Failure, void>> uploadBackupToDrive(
      Backup backup) async {
    try {
      // 1. Exportar datos a JSON.
      final jsonData = await _exportDataToJson();

      // 2. Subir a Google Drive.
      final fileId = await driveDataSource.uploadBackup(jsonData);

      // 3. Actualizar registro local.
      final db = await AppDatabase.database;
      final model = BackupModel.fromEntity(backup.copyWith(
        googleDriveFileId: fileId,
        syncStatus: SyncStatus.synced,
      ));
      await BackupModel.update(db, model);

      return const Right(null);
    } on AuthException catch (e) {
      return Left(AuthFailure(message: e.message));
    } on BackupException catch (e) {
      return Left(BackupFailure(message: e.message));
    } catch (e) {
      return Left(
          BackupFailure(message: 'Error al subir backup a Drive: $e'));
    }
  }

  /// Descarga el backup JSON desde Google Drive.
  ///
  /// El flujo es:
  /// 1. Descarga el JSON desde Google Drive.
  /// 2. Valida que sea JSON válido.
  /// 3. Guarda el archivo localmente.
  /// 4. Retorna una entidad Backup con la metadata.
  @override
  Future<Either<Failure, Backup>> downloadBackupFromDrive(
      String fileId) async {
    try {
      // 1. Descargar JSON desde Drive.
      final jsonData = await driveDataSource.downloadBackup();

      // 2. Validar que sea JSON válido.
      final data = jsonDecode(jsonData);
      if (data is! Map<String, dynamic>) {
        return Left(RestoreFailure(
            message: 'El archivo de respaldo no tiene un formato válido'));
      }

      // 3. Guardar localmente.
      final dir = await getApplicationDocumentsDirectory();
      final backupDir = Directory(p.join(dir.path, 'backups'));
      if (!await backupDir.exists()) {
        await backupDir.create(recursive: true);
      }

      final localPath =
          p.join(backupDir.path, AppConstants.backupJsonFileName);
      await File(localPath).writeAsString(jsonData);

      // 4. Crear entidad Backup.
      final backup = BackupModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        fileName: AppConstants.backupJsonFileName,
        fileSize: jsonData.length.toDouble(),
        createdAt: DateTime.now(),
        googleDriveFileId: fileId,
      );

      return Right(backup.toEntity());
    } on AuthException catch (e) {
      return Left(AuthFailure(message: e.message));
    } on BackupException catch (e) {
      return Left(BackupFailure(message: e.message));
    } catch (e) {
      return Left(RestoreFailure(
          message: 'Error al descargar backup: $e'));
    }
  }

  @override
  Future<Either<Failure, List<Backup>>> listDriveBackups() async {
    try {
      final fileId = await driveDataSource.getBackupFileId();
      if (fileId == null) return const Right([]);

      final metadata = await driveDataSource.getFileMetadata(fileId);
      if (metadata == null) return const Right([]);

      final backup = BackupModel(
        id: metadata.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
        fileName: metadata.name ?? AppConstants.backupJsonFileName,
        fileSize: (metadata.size != null
            ? double.tryParse(metadata.size!) ?? 0
            : 0),
        createdAt: metadata.createdTime != null
            ? DateTime.parse(metadata.createdTime!.toIso8601String())
            : DateTime.now(),
        googleDriveFileId: metadata.id,
      );

      return Right([backup.toEntity()]);
    } catch (e) {
      return Left(
          BackupFailure(message: 'Error al listar backups en Drive: $e'));
    }
  }

  @override
  Future<Either<Failure, void>> deleteDriveBackup(
      String fileId) async {
    try {
      await driveDataSource.deleteFile(fileId);
      return const Right(null);
    } catch (e) {
      return Left(
          BackupFailure(message: 'Error al eliminar backup: $e'));
    }
  }

  @override
  Future<Either<Failure, Backup>> getLatestBackup() async {
    try {
      final db = await AppDatabase.database;
      final latest = await BackupModel.getLatest(db);
      if (latest == null) {
        return Left(NotFoundFailure(message: 'No hay respaldos'));
      }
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
          'backup_interval_hours': intervalHours,
        },
        where: 'id = ?',
        whereArgs: [1],
      );
      return const Right(null);
    } catch (e) {
      return Left(DatabaseFailure(
          message: 'Error al configurar backup automático: $e'));
    }
  }

  // ───────────────────── Exportar/Importar JSON ─────────────────────

  /// Exporta todos los datos de la base de datos a un JSON (método público).
  Future<String> exportDataToJson() async {
    return await _exportDataToJson();
  }

  /// Exporta todos los datos de la base de datos a un JSON.
  ///
  /// Estructura del JSON:
  /// ```json
  /// {
  ///   "version": "1.0",
  ///   "appVersion": "1.0.0",
  ///   "createdAt": "2024-01-01T00:00:00.000Z",
  ///   "data": {
  ///     "businessSettings": {...},
  ///     "clients": [...],
  ///     "loans": [...],
  ///     "payments": [...],
  ///     "receipts": [...]
  ///   }
  /// }
  /// ```
  Future<String> _exportDataToJson() async {
    final db = await AppDatabase.database;

    // Consultar todas las tablas de datos.
    final businessSettings = await db.query(DbConstants.tableBusinessSettings);
    final clients = await db.query(DbConstants.tableClients);
    final loans = await db.query(DbConstants.tableLoans);
    final payments = await db.query(DbConstants.tablePayments);
    final receipts = await db.query(DbConstants.tableReceipts);

    final exportData = {
      'version': '1.0',
      'appVersion': AppConstants.appVersion,
      'createdAt': DateTime.now().toIso8601String(),
      'data': {
        'businessSettings':
            businessSettings.isNotEmpty ? businessSettings.first : {},
        'clients': clients,
        'loans': loans,
        'payments': payments,
        'receipts': receipts,
      },
    };

    return const JsonEncoder.withIndent('  ').convert(exportData);
  }

  /// Importa datos desde un JSON a la base de datos.
  ///
  /// El JSON debe tener la estructura generada por [_exportDataToJson].
  /// Limpia las tablas existentes antes de importar.
  Future<void> importDataFromJson(String jsonData) async {
    final data = jsonDecode(jsonData) as Map<String, dynamic>;
    final content = data['data'] as Map<String, dynamic>;

    final db = await AppDatabase.database;

    await db.transaction((txn) async {
      // Limpiar tablas existentes (en orden por foreign keys).
      await txn.delete(DbConstants.tableReceipts);
      await txn.delete(DbConstants.tablePayments);
      await txn.delete(DbConstants.tableLoans);
      await txn.delete(DbConstants.tableClients);
      await txn.delete(DbConstants.tableBusinessSettings);

      // Importar business settings.
      final settings = content['businessSettings'];
      if (settings is Map<String, dynamic> && settings.isNotEmpty) {
        await txn.insert(DbConstants.tableBusinessSettings, settings);
      }

      // Importar clientes.
      final clients = content['clients'] as List<dynamic>? ?? [];
      for (final client in clients) {
        await txn.insert(
            DbConstants.tableClients, Map<String, dynamic>.from(client));
      }

      // Importar préstamos.
      final loans = content['loans'] as List<dynamic>? ?? [];
      for (final loan in loans) {
        await txn.insert(
            DbConstants.tableLoans, Map<String, dynamic>.from(loan));
      }

      // Importar pagos.
      final payments = content['payments'] as List<dynamic>? ?? [];
      for (final payment in payments) {
        await txn.insert(
            DbConstants.tablePayments, Map<String, dynamic>.from(payment));
      }

      // Importar recibos.
      final receipts = content['receipts'] as List<dynamic>? ?? [];
      for (final receipt in receipts) {
        await txn.insert(
            DbConstants.tableReceipts, Map<String, dynamic>.from(receipt));
      }
    });
  }

  // ───────────────────── Helpers ─────────────────────

  Future<String> _getDbPath() async {
    final dbPath = await getDatabasesPath();
    return p.join(dbPath, DbConstants.databaseName);
  }
}
