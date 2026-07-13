import 'dart:io';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:http/http.dart' as http;
import '../../../core/errors/exceptions.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/constants/app_constants.dart';

class GoogleDriveDataSource {
  drive.DriveApi? _driveApi;

  Future<drive.DriveApi> _getDriveApi() async {
    if (_driveApi != null) return _driveApi!;
    final account = GoogleSignIn().currentUser;
    if (account == null) {
      throw AuthException(message: 'No hay sesión de Google iniciada');
    }
    final authHeaders = await account.authHeaders;
    final client = _AuthClient(authHeaders);
    _driveApi = drive.DriveApi(client);
    return _driveApi!;
  }

  Future<String> _getOrCreateAppFolder() async {
    final api = await _getDriveApi();
    final query = "mimeType='${ApiConstants.googleDriveMimeTypeFolder}' "
        "and name='${AppConstants.googleDriveAppFolderName}' "
        "and 'root' in parents and trashed=false";

    final existing = await api.files.list(q: query, spaces: 'drive');
    if (existing.files != null && existing.files!.isNotEmpty) {
      return existing.files!.first.id!;
    }

    final folder = drive.File()
      ..name = AppConstants.googleDriveAppFolderName
      ..mimeType = ApiConstants.googleDriveMimeTypeFolder
      ..parents = ['root'];

    final created = await api.files.create(folder);
    return created.id!;
  }

  Future<String> uploadFile(String filePath, String fileName) async {
    try {
      final api = await _getDriveApi();
      final folderId = await _getOrCreateAppFolder();
      final file = File(filePath);
      final media = drive.Media(file.openRead(), await file.length());

      final driveFile = drive.File()
        ..name = fileName
        ..parents = [folderId]
        ..mimeType = ApiConstants.backupMimeType;

      final uploaded = await api.files.create(
        driveFile,
        uploadMedia: media,
      );
      return uploaded.id!;
    } catch (e) {
      throw BackupException(message: 'Error al subir archivo a Drive: $e');
    }
  }

  Future<File> downloadFile(String fileId, String localPath) async {
    try {
      final api = await _getDriveApi();
      final file = File(localPath);
      final result = await api.files.get(fileId, downloadOptions: drive.DownloadOptions.fullMedia);
      if (result is! drive.Media) {
        throw BackupException(message: 'Error al descargar archivo de Drive: respuesta inválida');
      }
      final sink = file.openWrite();
      await result.stream.pipe(sink);
      await sink.flush();
      await sink.close();
      return file;
    } catch (e) {
      throw BackupException(message: 'Error al descargar archivo de Drive: $e');
    }
  }

  Future<List<drive.File>> listBackupFiles() async {
    try {
      final api = await _getDriveApi();
      final folderId = await _getOrCreateAppFolder();
      final query = "mimeType='${ApiConstants.backupMimeType}' "
          "and '$folderId' in parents and trashed=false";

      final result = await api.files.list(
        q: query,
        orderBy: 'createdTime desc',
        spaces: 'drive',
      );
      return result.files ?? [];
    } catch (e) {
      throw BackupException(message: 'Error al listar backups en Drive: $e');
    }
  }

  Future<void> deleteFile(String fileId) async {
    try {
      final api = await _getDriveApi();
      await api.files.delete(fileId);
    } catch (e) {
      throw BackupException(message: 'Error al eliminar archivo de Drive: $e');
    }
  }

  Future<drive.File?> getFileMetadata(String fileId) async {
    try {
      final api = await _getDriveApi();
      final result = await api.files.get(fileId);
      return result is drive.File ? result : null;
    } catch (e) {
      return null;
    }
  }
}

class _AuthClient extends http.BaseClient {
  final http.Client _inner = http.Client();
  final Map<String, String> _authHeaders;

  _AuthClient(this._authHeaders);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    request.headers.addAll(_authHeaders);
    return _inner.send(request);
  }
}
