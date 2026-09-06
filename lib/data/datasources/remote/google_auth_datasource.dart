import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../../../core/errors/exceptions.dart';
import '../../../core/constants/api_constants.dart';

/// GoogleAuthDataSource maneja únicamente la autenticación con Google.
///
/// El scope drive.file se incluye en el GoogleSignIn principal para que
/// el access token tenga permisos de Drive desde el inicio.
///
/// La API de Google Drive se consume desde GoogleDriveDataSource, que obtiene
/// los auth headers (con el access token) a través de [getAuthHeaders].
///
/// El `serverClientId` (Web Client ID) es necesario en google_sign_in 6.x
/// para el intercambio de tokens. No es el Android Client ID.
class GoogleAuthDataSource {
  final GoogleSignIn _googleSignIn;

  // Instancia separada para solicitar scope de Drive de forma incremental.
  // Se usa únicamente cuando el usuario necesita autorizar Drive después
  // de haber iniciado sesión sin el scope de Drive.
  GoogleSignIn? _driveSignIn;

  /// Web Client ID de Google Cloud Console (OAuth 2.0).
  /// NO es el Android Client ID. Se usa para el intercambio de tokens.
  static const String _webClientId =
      '901381021784-9n5cto4k8l0i7fu709192rtaaghf1gon.apps.googleusercontent.com';

  GoogleAuthDataSource()
      : _googleSignIn = GoogleSignIn(
          serverClientId: _webClientId,
          scopes: [
            'email',
            'profile',
            ApiConstants.googleDriveScope,
          ],
        );

  // ───────────────────── Autenticación básica ─────────────────────

  /// Inicia sesión con Google.
  /// Retorna la cuenta del usuario o lanza [AuthException] si se cancela.
  Future<GoogleSignInAccount> signIn() async {
    try {
      final account = await _googleSignIn.signIn();
      if (account == null) {
        throw AuthException(message: 'Inicio de sesión cancelado');
      }
      return account;
    } on AuthException {
      rethrow;
    } catch (e, stack) {
      debugPrint('=== GoogleAuthDataSource.signIn ERROR ===');
      debugPrint('Exception: $e');
      debugPrint('Stack trace: $stack');
      throw AuthException(message: 'Error al iniciar sesión: $e');
    }
  }

  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
      // También cerrar sesión de la instancia de Drive si existe.
      await _driveSignIn?.signOut();
      _driveSignIn = null;
    } catch (e) {
      throw AuthException(message: 'Error al cerrar sesión: $e');
    }
  }

  Future<bool> isSignedIn() async {
    try {
      return await _googleSignIn.isSignedIn();
    } catch (e) {
      return false;
    }
  }

  Future<GoogleSignInAccount?> getCurrentUser() async {
    try {
      return _googleSignIn.currentUser;
    } catch (e) {
      return null;
    }
  }

  Future<String?> getCurrentUserId() async {
    try {
      return _googleSignIn.currentUser?.id;
    } catch (e) {
      return null;
    }
  }

  Future<String?> getCurrentUserEmail() async {
    try {
      return _googleSignIn.currentUser?.email;
    } catch (e) {
      return null;
    }
  }

  Future<String?> getCurrentUserName() async {
    try {
      return _googleSignIn.currentUser?.displayName;
    } catch (e) {
      return null;
    }
  }

  Future<String?> getCurrentUserPhotoUrl() async {
    try {
      return _googleSignIn.currentUser?.photoUrl;
    } catch (e) {
      return null;
    }
  }

  // ───────────────────── Google Drive Auth ─────────────────────

  /// Obtiene los auth headers necesarios para la API de Google Drive.
  ///
  /// Retorna un Map con 'Authorization: Bearer access_token' y demás headers.
  /// El access token es válido para los scopes configurados en GoogleSignIn
  /// (incluye drive.file).
  ///
  /// Retorna null si no hay sesión activa.
  Future<Map<String, String>?> getAuthHeaders() async {
    try {
      final account = _googleSignIn.currentUser;
      if (account == null) return null;
      return await account.authHeaders;
    } catch (e) {
      debugPrint('=== GoogleAuthDataSource.getAuthHeaders ERROR ===');
      debugPrint('Exception: $e');
      return null;
    }
  }

  /// Verifica si el scope de Drive está disponible.
  ///
  /// Intenta obtener auth headers y verifica que no sean null.
  Future<bool> hasDriveScope() async {
    try {
      final headers = await getAuthHeaders();
      return headers != null && headers.containsKey('Authorization');
    } catch (e) {
      return false;
    }
  }

  /// Solicita el scope de Drive de forma incremental.
  ///
  /// Si el usuario ya tiene el scope de Drive, retorna la cuenta actual.
  /// Si no, crea un nuevo GoogleSignIn con el scope de Drive y solicita
  /// autorización incremental (sin cerrar la sesión actual).
  ///
  /// En Android, esto muestra un diálogo de consentimiento solo para el
  /// scope adicional (drive.file).
  Future<GoogleSignInAccount?> requestDriveScope() async {
    try {
      // Si ya hay un usuario con Drive scope, retornarlo.
      if (_driveSignIn?.currentUser != null) {
        return _driveSignIn!.currentUser;
      }

      // Crear instancia con scopes de Drive para autorización incremental.
      _driveSignIn = GoogleSignIn(
        serverClientId: _webClientId,
        scopes: [
          'email',
          'profile',
          ApiConstants.googleDriveScope,
        ],
      );

      final account = await _driveSignIn!.signIn();
      if (account == null) {
        throw AuthException(
          message: 'Autorización de Drive cancelada',
        );
      }
      return account;
    } on AuthException {
      rethrow;
    } catch (e) {
      debugPrint('=== GoogleAuthDataSource.requestDriveScope ERROR ===');
      debugPrint('Exception: $e');
      throw AuthException(
        message: 'Error al solicitar acceso a Drive: $e',
      );
    }
  }
}
