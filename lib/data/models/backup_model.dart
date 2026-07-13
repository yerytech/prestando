import 'package:sqflite/sqflite.dart';
import '../../core/constants/db_constants.dart';
import '../../domain/entities/backup.dart';

class BackupModel extends Backup {
  const BackupModel({
    required super.id,
    required super.fileName,
    required super.fileSize,
    required super.createdAt,
    super.status,
    super.syncStatus,
    super.googleDriveFileId,
    super.integrityHash,
  });

  factory BackupModel.fromEntity(Backup backup) {
    return BackupModel(
      id: backup.id,
      fileName: backup.fileName,
      fileSize: backup.fileSize,
      createdAt: backup.createdAt,
      status: backup.status,
      syncStatus: backup.syncStatus,
      googleDriveFileId: backup.googleDriveFileId,
      integrityHash: backup.integrityHash,
    );
  }

  factory BackupModel.fromMap(Map<String, dynamic> map) {
    return BackupModel(
      id: map['id'] as String,
      fileName: map['file_name'] as String,
      fileSize: (map['file_size'] as num).toDouble(),
      createdAt: DateTime.parse(map['created_at'] as String),
      status: _parseStatus(map['status'] as String),
      syncStatus: _parseSyncStatus(map['sync_status'] as String),
      googleDriveFileId: map['google_drive_file_id'] as String?,
      integrityHash: map['integrity_hash'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'file_name': fileName,
      'file_size': fileSize,
      'created_at': createdAt.toIso8601String(),
      'status': _statusToString(status),
      'sync_status': _syncStatusToString(syncStatus),
      'google_drive_file_id': googleDriveFileId,
      'integrity_hash': integrityHash,
    };
  }

  Backup toEntity() => Backup(
        id: id,
        fileName: fileName,
        fileSize: fileSize,
        createdAt: createdAt,
        status: status,
        syncStatus: syncStatus,
        googleDriveFileId: googleDriveFileId,
        integrityHash: integrityHash,
      );

  static BackupStatus _parseStatus(String status) {
    switch (status) {
      case 'success':
        return BackupStatus.success;
      case 'failed':
        return BackupStatus.failed;
      case 'in_progress':
        return BackupStatus.inProgress;
      default:
        return BackupStatus.success;
    }
  }

  static String _statusToString(BackupStatus status) {
    switch (status) {
      case BackupStatus.success:
        return 'success';
      case BackupStatus.failed:
        return 'failed';
      case BackupStatus.inProgress:
        return 'in_progress';
    }
  }

  static SyncStatus _parseSyncStatus(String status) {
    switch (status) {
      case 'synced':
        return SyncStatus.synced;
      case 'pending':
        return SyncStatus.pending;
      case 'error':
        return SyncStatus.error;
      default:
        return SyncStatus.synced;
    }
  }

  static String _syncStatusToString(SyncStatus status) {
    switch (status) {
      case SyncStatus.synced:
        return 'synced';
      case SyncStatus.pending:
        return 'pending';
      case SyncStatus.error:
        return 'error';
    }
  }

  static Future<List<BackupModel>> getAll(Database db) async {
    final maps = await db.query(
      DbConstants.tableBackupHistory,
      orderBy: 'created_at DESC',
    );
    return maps.map((m) => BackupModel.fromMap(m)).toList();
  }

  static Future<BackupModel?> getLatest(Database db) async {
    final maps = await db.query(
      DbConstants.tableBackupHistory,
      orderBy: 'created_at DESC',
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return BackupModel.fromMap(maps.first);
  }

  static Future<int> insert(Database db, BackupModel backup) async {
    return db.insert(DbConstants.tableBackupHistory, backup.toMap());
  }

  static Future<int> update(Database db, BackupModel backup) async {
    return db.update(
      DbConstants.tableBackupHistory,
      backup.toMap(),
      where: 'id = ?',
      whereArgs: [backup.id],
    );
  }

  static Future<int> delete(Database db, String id) async {
    return db.delete(
      DbConstants.tableBackupHistory,
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
