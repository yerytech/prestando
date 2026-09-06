import 'dart:convert';
import 'dart:typed_data';
// ignore_for_file: prefer_initializing_formals
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:http/http.dart' as http;
import '../../../core/errors/exceptions.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/constants/app_constants.dart';
import '../remote/google_auth_datasource.dart';

/// GoogleDriveDataSource maneja exclusivamente las operaciones con Google Drive.
///
/// NO maneja autenticación directamente; obtiene los auth headers
/// (que contienen el access token) a través de [GoogleAuthDataSource].
///
/// El access token se obtiene de GoogleSignInAccount.authHeaders, que retorna
/// un Map con 'Authorization: Bearer access_token'. Este token es válido
/// para los scopes configurados en el GoogleSignIn (incluye drive.file).
///
/// Se utiliza el scope drive.file (NO drive.full) para acceder únicamente
/// a los archivos creados por la aplicación, no al Drive completo del usuario.
class GoogleDriveDataSource {
  final GoogleAuthDataSource authDataSource;
  drive.DriveApi? _driveApi;

  GoogleDriveDataSource({required GoogleAuthDataSource authDataSource})
      : authDataSource = authDataSource;

  /// Obtiene una instancia autenticada de DriveApi.
  ///
  /// Utiliza los auth headers de GoogleAuthDataSource que contienen
  /// el access token con scope drive.file.
  Future<drive.DriveApi> _getDriveApi() async {
    if (_driveApi != null) return _driveApi!;

    final headers = await authDataSource.getAuthHeaders();
    if (headers == null) {
      throw AuthException(
        message: 'No hay sesión de Google iniciada',
      );
    }

    final client = _AuthClient(headers);
    _driveApi = drive.DriveApi(client);
    return _driveApi!;
  }

  /// Invalida la instancia cacheada de DriveApi.
  /// Se usa cuando se renueva el access token.
  void invalidateDriveApi() {
    _driveApi = null;
  }

  // ───────────────────── Carpeta de backups ─────────────────────

  /// Obtiene o crea la carpeta de backups en Google Drive.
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

  // ───────────────────── Subir backup ─────────────────────

  /// Sube un backup JSON a Google Drive.
  ///
  /// Si ya existe un archivo con el mismo nombre ([AppConstants.backupJsonFileName]),
  /// lo actualiza. Si no existe, lo crea.
  ///
  /// Retorna el ID del archivo en Drive.
  Future<String> uploadBackup(String jsonData) async {
    try {
      final api = await _getDriveApi();
      final folderId = await _getOrCreateAppFolder();

      // Buscar si ya existe un backup con el mismo nombre.
      final existingFileId = await _findBackupFileId();

      final media = drive.Media(
        Stream.value(utf8.encode(jsonData)),
        jsonData.length,
      );

      if (existingFileId != null) {
        // Actualizar archivo existente.
        final updated = await api.files.update(
          drive.File()
            ..name = AppConstants.backupJsonFileName
            ..mimeType = ApiConstants.googleDriveMimeTypeJson,
          existingFileId,
          uploadMedia: media,
        );
        return updated.id!;
      } else {
        // Crear nuevo archivo.
        final driveFile = drive.File()
          ..name = AppConstants.backupJsonFileName
          ..parents = [folderId]
          ..mimeType = ApiConstants.googleDriveMimeTypeJson;

        final created = await api.files.create(
          driveFile,
          uploadMedia: media,
        );
        return created.id!;
      }
    } on AuthException {
      rethrow;
    } on BackupException {
      rethrow;
    } catch (e) {
      throw BackupException(
        message: 'Error al subir backup a Drive: $e',
      );
    }
  }

  // ───────────────────── Descargar backup ─────────────────────

  /// Descarga el backup JSON desde Google Drive.
  ///
  /// Retorna el contenido JSON como String.
  /// Lanza [BackupException] si no hay backup o falla la descarga.
  Future<String> downloadBackup() async {
    try {
      final fileId = await _findBackupFileId();
      if (fileId == null) {
        throw BackupException(
          message: 'No se encontró ningún respaldo en Drive',
        );
      }

      final api = await _getDriveApi();
      final result = await api.files.get(
        fileId,
        downloadOptions: drive.DownloadOptions.fullMedia,
      );

      if (result is! drive.Media) {
        throw BackupException(
          message: 'Respuesta inválida al descargar backup',
        );
      }

      // Leer todo el stream y convertir a String.
      final chunks = await result.stream.toList();
      final bytes = Uint8List.fromList(chunks.expand((c) => c).toList());
      return utf8.decode(bytes);
    } on AuthException {
      rethrow;
    } on BackupException {
      rethrow;
    } catch (e) {
      throw BackupException(
        message: 'Error al descargar backup de Drive: $e',
      );
    }
  }

  // ───────────────────── Buscar backup ─────────────────────

  /// Busca el archivo de backup en Drive por nombre.
  ///
  /// Retorna el file ID si existe, null si no.
  Future<String?> _findBackupFileId() async {
    try {
      final api = await _getDriveApi();
      final folderId = await _getOrCreateAppFolder();

      final query = "name='${AppConstants.backupJsonFileName}' "
          "and '$folderId' in parents "
          "and mimeType='${ApiConstants.googleDriveMimeTypeJson}' "
          "and trashed=false";

      final result = await api.files.list(
        q: query,
        spaces: 'drive',
      );

      if (result.files != null && result.files!.isNotEmpty) {
        return result.files!.first.id;
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  /// Verifica si existe un backup en Drive.
  Future<bool> hasBackup() async {
    try {
      final fileId = await _findBackupFileId();
      return fileId != null;
    } catch (e) {
      return false;
    }
  }

  /// Obtiene el file ID del backup en Drive.
  Future<String?> getBackupFileId() async {
    return await _findBackupFileId();
  }

  // ───────────────────── Eliminar backup ─────────────────────

  /// Elimina un archivo de backup de Drive por su file ID.
  Future<void> deleteFile(String fileId) async {
    try {
      final api = await _getDriveApi();
      await api.files.delete(fileId);
    } catch (e) {
      throw BackupException(
        message: 'Error al eliminar archivo de Drive: $e',
      );
    }
  }

  /// Elimina todos los backups de la aplicación en Drive.
  Future<void> deleteAllBackups() async {
    try {
      final api = await _getDriveApi();
      final folderId = await _getOrCreateAppFolder();

      final query = "mimeType='${ApiConstants.googleDriveMimeTypeJson}' "
          "and '$folderId' in parents "
          "and name='${AppConstants.backupJsonFileName}' "
          "and trashed=false";

      final result = await api.files.list(q: query, spaces: 'drive');
      if (result.files != null) {
        for (final file in result.files!) {
          if (file.id != null) {
            await api.files.delete(file.id!);
          }
        }
      }
    } catch (e) {
      throw BackupException(
        message: 'Error al eliminar respaldos de Drive: $e',
      );
    }
  }

  // ───────────────────── Metadata ─────────────────────

  /// Obtiene la metadata del archivo de backup en Drive.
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

/// Client HTTP que inyecta los auth headers en cada petición.
///
/// Los auth headers contienen el access token de Google OAuth2,
/// que se obtiene de GoogleSignInAccount.authHeaders.
/// Este token es válido para los scopes configurados en GoogleSignIn
/// (email, profile, drive.file).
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
