import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'profile_service.dart';
import '../models/backup_data.dart';
import 'cloud_config.dart';

class CloudBackupState {
  final bool isSignedIn;
  final String? email;
  final String? displayName;
  final bool isLoading;
  final String? error;
  final DateTime? lastBackupDate;
  final bool hasBackup;

  const CloudBackupState({
    this.isSignedIn = false,
    this.email,
    this.displayName,
    this.isLoading = false,
    this.error,
    this.lastBackupDate,
    this.hasBackup = false,
  });

  CloudBackupState copyWith({
    bool? isSignedIn,
    String? email,
    String? displayName,
    bool? isLoading,
    String? error,
    DateTime? lastBackupDate,
    bool? hasBackup,
    bool clearError = false,
  }) =>
      CloudBackupState(
        isSignedIn: isSignedIn ?? this.isSignedIn,
        email: email ?? this.email,
        displayName: displayName ?? this.displayName,
        isLoading: isLoading ?? this.isLoading,
        error: clearError ? null : (error ?? this.error),
        lastBackupDate: lastBackupDate ?? this.lastBackupDate,
        hasBackup: hasBackup ?? this.hasBackup,
      );
}

final cloudBackupServiceProvider =
    NotifierProvider<CloudBackupService, CloudBackupState>(
  CloudBackupService.new,
);

class CloudBackupService extends Notifier<CloudBackupState> {
  GoogleSignIn? _googleSignIn;
  String? _accessToken;

  @override
  CloudBackupState build() {
    _googleSignIn = GoogleSignIn(
      scopes: [CloudConfig.driveAppdataScope],
    );
    _trySilentSignIn();
    return const CloudBackupState();
  }

  Future<void> _trySilentSignIn() async {
    try {
      final account = await _googleSignIn!.signInSilently();
      if (account != null) {
        final auth = await account.authentication;
        _accessToken = auth.accessToken;
        state = CloudBackupState(
          isSignedIn: true,
          email: account.email,
          displayName: account.displayName,
        );
        await _updateProfileName(account);
        await _refreshBackupStatus();
      }
    } catch (_) {}
  }

  Future<void> _refreshBackupStatus() async {
    try {
      final fileId = await _findBackupFileId();
      if (fileId != null) {
        final modified = await _getFileModifiedTime(fileId);
        state = state.copyWith(
          hasBackup: true,
          lastBackupDate: modified,
        );
      } else {
        state = state.copyWith(hasBackup: false, lastBackupDate: null);
      }
    } catch (_) {}
  }

  Future<GoogleSignInAccount?> _ensureSignedIn() async {
    if (_googleSignIn == null) return null;

    if (_accessToken != null) {
      final account = _googleSignIn!.currentUser;
      if (account != null) return account;
    }

    try {
      final account = await _googleSignIn!.signIn();
      if (account != null) {
        final auth = await account.authentication;
        _accessToken = auth.accessToken;
        state = CloudBackupState(
          isSignedIn: true,
          email: account.email,
          displayName: account.displayName,
        );
        await _updateProfileName(account);
        return account;
      }
      state = state.copyWith(error: 'Inicio de sesión cancelado');
      return null;
    } catch (e) {
      state = state.copyWith(error: _mapError(e));
      return null;
    }
  }

  Future<String?> _findBackupFileId() async {
    if (_accessToken == null) return null;

    final query = Uri.parse(
      'https://www.googleapis.com/drive/v3/files'
      '?q=name%3D%27${CloudConfig.backupFileName}%27%20and%20%27appDataFolder%27%20in%20parents'
      '&spaces=appDataFolder'
      '&fields=files(id%2CmodifiedTime)',
    );

    final response = await http.get(
      query,
      headers: {'Authorization': 'Bearer $_accessToken'},
    );

    if (response.statusCode != 200) return null;

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    final files = body['files'] as List<dynamic>?;
    if (files == null || files.isEmpty) return null;

    return (files.first as Map<String, dynamic>)['id'] as String?;
  }

  Future<DateTime?> _getFileModifiedTime(String fileId) async {
    if (_accessToken == null) return null;

    final url = Uri.parse(
      'https://www.googleapis.com/drive/v3/files/$fileId'
      '?fields=modifiedTime',
    );

    final response = await http.get(
      url,
      headers: {'Authorization': 'Bearer $_accessToken'},
    );

    if (response.statusCode != 200) return null;

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    final time = body['modifiedTime'] as String?;
    return time != null ? DateTime.tryParse(time) : null;
  }

  Future<bool> uploadBackup(BackupData data) async {
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final account = await _ensureSignedIn();
      if (account == null) return false;
      if (_accessToken == null) {
        state = state.copyWith(
          isLoading: false,
          error: 'Error de autenticación',
        );
        return false;
      }

      final existingFileId = await _findBackupFileId();
      final jsonData = jsonEncode(data.toJson());

      if (existingFileId != null) {
        await _updateFileContent(existingFileId, jsonData);
      } else {
        await _createFile(jsonData);
      }

      state = CloudBackupState(
        isSignedIn: true,
        email: account.email,
        displayName: account.displayName,
        hasBackup: true,
        lastBackupDate: data.lastBackup,
      );
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: _mapError(e));
      return false;
    }
  }

  Future<BackupData?> downloadBackup() async {
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final account = await _ensureSignedIn();
      if (account == null) return null;
      if (_accessToken == null) {
        state = state.copyWith(
          isLoading: false,
          error: 'Error de autenticación',
        );
        return null;
      }

      final fileId = await _findBackupFileId();
      if (fileId == null) {
        state = state.copyWith(
          isLoading: false,
          error: 'No hay ningún backup guardado',
          hasBackup: false,
        );
        return null;
      }

      final content = await _downloadFileContent(fileId);
      final data =
          BackupData.fromJson(jsonDecode(content) as Map<String, dynamic>);

      state = CloudBackupState(
        isSignedIn: true,
        email: account.email,
        displayName: account.displayName,
        hasBackup: true,
        lastBackupDate: data.lastBackup,
      );
      return data;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: _mapError(e));
      return null;
    }
  }

  Future<void> _createFile(String jsonData) async {
    final boundary =
        'tokalo_boundary_${DateTime.now().millisecondsSinceEpoch}';
    final metadata = jsonEncode({
      'name': CloudConfig.backupFileName,
      'parents': ['appDataFolder'],
    });

    final body = [
      '--$boundary',
      'Content-Type: application/json; charset=UTF-8',
      '',
      metadata,
      '--$boundary',
      'Content-Type: application/json; charset=UTF-8',
      '',
      jsonData,
      '--$boundary--',
    ].join('\r\n');

    final response = await http.post(
      Uri.parse(
        'https://www.googleapis.com/upload/drive/v3/files?uploadType=multipart',
      ),
      headers: {
        'Authorization': 'Bearer $_accessToken',
        'Content-Type': 'multipart/related; boundary=$boundary',
      },
      body: body,
    );

    if (response.statusCode != 200) {
      throw DriveApiException('Error al crear backup', response.statusCode);
    }
  }

  Future<void> _updateFileContent(String fileId, String jsonData) async {
    final boundary =
        'tokalo_boundary_${DateTime.now().millisecondsSinceEpoch}';
    final metadata = jsonEncode({});

    final body = [
      '--$boundary',
      'Content-Type: application/json; charset=UTF-8',
      '',
      metadata,
      '--$boundary',
      'Content-Type: application/json; charset=UTF-8',
      '',
      jsonData,
      '--$boundary--',
    ].join('\r\n');

    final response = await http.patch(
      Uri.parse(
        'https://www.googleapis.com/upload/drive/v3/files/$fileId?uploadType=multipart',
      ),
      headers: {
        'Authorization': 'Bearer $_accessToken',
        'Content-Type': 'multipart/related; boundary=$boundary',
      },
      body: body,
    );

    if (response.statusCode != 200) {
      throw DriveApiException('Error al actualizar backup', response.statusCode);
    }
  }

  Future<String> _downloadFileContent(String fileId) async {
    final url = Uri.parse(
      'https://www.googleapis.com/drive/v3/files/$fileId?alt=media',
    );

    final response = await http.get(
      url,
      headers: {'Authorization': 'Bearer $_accessToken'},
    );

    if (response.statusCode != 200) {
      throw DriveApiException(
        'Error al descargar backup',
        response.statusCode,
      );
    }

    return response.body;
  }

  Future<void> signOut() async {
    _accessToken = null;
    await _googleSignIn?.signOut();
    state = const CloudBackupState();
  }

  Future<void> _updateProfileName(GoogleSignInAccount account) async {
    try {
      final name = account.displayName;
      if (name != null && name.isNotEmpty) {
        await ref.read(profileServiceProvider.notifier).updateBusinessName(name);
      }
    } catch (_) {}
  }

  Future<void> refreshStatus() async {
    if (_accessToken != null) {
      await _refreshBackupStatus();
    }
  }

  String _mapError(Object e) {
    if (e is DriveApiException) {
      if (e.statusCode == 401 || e.statusCode == 403) {
        _accessToken = null;
        return 'Sesión expirada. Vuelve a iniciar sesión.';
      }
      if (e.statusCode == 404) return 'No hay backup disponible.';
      return 'Error del servidor (${e.statusCode}). Intenta de nuevo.';
    }
    final msg = e.toString();
    if (msg.contains('sign_in_required') || msg.contains('not_authenticated')) {
      return 'Debes iniciar sesión.';
    }
    if (msg.contains('network') || msg.contains('Connection')) {
      return 'Error de conexión. Verifica tu internet.';
    }
    if (msg.contains('canceled') || msg.contains('cancel')) {
      return 'Inicio de sesión cancelado.';
    }
    return 'Error inesperado. Intenta de nuevo.';
  }
}

class DriveApiException implements Exception {
  final String message;
  final int statusCode;

  const DriveApiException(this.message, this.statusCode);

  @override
  String toString() => '$message (HTTP $statusCode)';
}
