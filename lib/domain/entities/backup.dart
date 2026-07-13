enum BackupStatus { success, failed, inProgress }
enum SyncStatus { synced, pending, error }

class Backup {
  final String id;
  final String fileName;
  final double fileSize;
  final DateTime createdAt;
  final BackupStatus status;
  final SyncStatus syncStatus;
  final String? googleDriveFileId;
  final String? integrityHash;

  const Backup({
    required this.id,
    required this.fileName,
    required this.fileSize,
    required this.createdAt,
    this.status = BackupStatus.success,
    this.syncStatus = SyncStatus.synced,
    this.googleDriveFileId,
    this.integrityHash,
  });

  String get formattedSize {
    if (fileSize < 1024) return '${fileSize.toStringAsFixed(0)} B';
    if (fileSize < 1024 * 1024) return '${(fileSize / 1024).toStringAsFixed(1)} KB';
    return '${(fileSize / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  Backup copyWith({
    String? id,
    String? fileName,
    double? fileSize,
    DateTime? createdAt,
    BackupStatus? status,
    SyncStatus? syncStatus,
    String? googleDriveFileId,
    String? integrityHash,
  }) {
    return Backup(
      id: id ?? this.id,
      fileName: fileName ?? this.fileName,
      fileSize: fileSize ?? this.fileSize,
      createdAt: createdAt ?? this.createdAt,
      status: status ?? this.status,
      syncStatus: syncStatus ?? this.syncStatus,
      googleDriveFileId: googleDriveFileId ?? this.googleDriveFileId,
      integrityHash: integrityHash ?? this.integrityHash,
    );
  }
}
