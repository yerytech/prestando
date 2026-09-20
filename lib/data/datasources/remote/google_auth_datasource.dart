import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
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
class GoogleAuthDataSource {
  final GoogleSignIn _googleSignIn;

  // Instancia separada para solicitar scope de Drive de forma incremental.
  // Se usa únicamente cuando el usuario necesita autorizar Drive después
  // de haber iniciado sesión sin el scope de Drive.
  GoogleSignIn? _driveSignIn;

  GoogleAuthDataSource()
      : _googleSignIn = GoogleSignIn(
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
      debugPrint('=== GoogleAuthDataSource.signIn() ===');
      debugPrint('Scopes: ${_googleSignIn.scopes}');
      
      final account = await _googleSignIn.signIn();
      if (account == null) {
        debugPrint('=== signIn returned null (user cancelled) ===');
        throw AuthException(message: 'Inicio de sesión cancelado');
      }
      
      debugPrint('=== SignIn successful ===');
      debugPrint('Account email: ${account.email}');
      debugPrint('Account displayName: ${account.displayName}');
      debugPrint('Account id: ${account.id}');
      
      return account;
    } on AuthException {
      rethrow;
    } on PlatformException catch (e, stack) {
      debugPrint('=== PlatformException in signIn ===');
      debugPrint('Code: ${e.code}');
      debugPrint('Message: ${e.message}');
      debugPrint('Details: ${e.details}');
      debugPrint('Stack trace: $stack');
      
      // Error 12500 = SIGN_IN_FAILED - causa más común:
      // SHA-1 no registrado en Google Cloud Console
      String errorMsg = 'Error de plataforma: ${e.code}';
      if (e.code == 'sign_in_failed') {
        errorMsg += '\n\nVerifica en Google Cloud Console:\n'
            'SHA-1 de debug: 54:88:B4:5D:D7:6A:19:CD:BE:E9:7C:0D:89:A7:BE:1A:CB:24:38:4F\n'
            'SHA-1 de release: 9F:89:37:A8:91:16:50:34:28:7B:AD:A5:71:39:40:02:5F:DD:EA:14\n'
            '1. Ambos SHA-1 en credenciales OAuth 2.0 tipo Android (package: com.yerytech.prestando)\n'
            '2. OAuth consent screen PUBLICADO con scopes email, profile, drive.file, drive.appdata';
      }
      throw AuthException(message: errorMsg);
    } catch (e, stack) {
      debugPrint('=== GoogleAuthDataSource.signIn ERROR ===');
      debugPrint('Exception type: ${e.runtimeType}');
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
