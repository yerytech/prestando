import 'package:google_sign_in/google_sign_in.dart';
import '../../../core/errors/exceptions.dart';

class GoogleAuthDataSource {
  final GoogleSignIn _googleSignIn;

  GoogleAuthDataSource()
      : _googleSignIn = GoogleSignIn(
          scopes: ['email', 'profile', 'https://www.googleapis.com/auth/drive.file'],
        );

  Future<GoogleSignInAccount> signIn() async {
    try {
      final account = await _googleSignIn.signIn();
      if (account == null) {
        throw AuthException(message: 'Inicio de sesión cancelado');
      }
      return account;
    } on AuthException {
      rethrow;
    } catch (e) {
      throw AuthException(message: 'Error al iniciar sesión: $e');
    }
  }

  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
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
      final user = _googleSignIn.currentUser;
      return user?.id;
    } catch (e) {
      return null;
    }
  }

  Future<String?> getCurrentUserEmail() async {
    try {
      final user = _googleSignIn.currentUser;
      return user?.email;
    } catch (e) {
      return null;
    }
  }

  Future<String?> getCurrentUserName() async {
    try {
      final user = _googleSignIn.currentUser;
      return user?.displayName;
    } catch (e) {
      return null;
    }
  }
}
