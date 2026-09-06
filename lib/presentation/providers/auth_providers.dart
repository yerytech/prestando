import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dartz/dartz.dart';
import 'package:prestando/core/errors/failures.dart';
import 'package:prestando/data/repositories/auth_repository_impl.dart';
import 'package:prestando/data/datasources/remote/google_auth_datasource.dart';

class AuthNotifier extends ChangeNotifier {
  final AuthRepositoryImpl _authRepository;

  AsyncValue<bool> isSignedInState = const AsyncValue.data(false);
  AsyncValue<String?> userId = const AsyncValue.data(null);
  AsyncValue<String?> userEmail = const AsyncValue.data(null);
  AsyncValue<String?> userName = const AsyncValue.data(null);

  AuthNotifier()
      : _authRepository = AuthRepositoryImpl(
          authDataSource: GoogleAuthDataSource(),
        );

  Future<void> checkAuthStatus() async {
    final result = await _authRepository.isSignedIn();
    result.fold(
      (_) {
        isSignedInState = const AsyncValue.data(false);
      },
      (signedIn) {
        isSignedInState = AsyncValue.data(signedIn);
        if (signedIn) {
          _loadUserInfo();
        }
      },
    );
    notifyListeners();
  }

  Future<void> _loadUserInfo() async {
    final idResult = await _authRepository.getCurrentUserId();
    idResult.fold(
      (_) {},
      (id) => userId = AsyncValue.data(id),
    );

    final emailResult = await _authRepository.getCurrentUserEmail();
    emailResult.fold(
      (_) {},
      (email) => userEmail = AsyncValue.data(email),
    );

    final nameResult = await _authRepository.getCurrentUserName();
    nameResult.fold(
      (_) {},
      (name) => userName = AsyncValue.data(name),
    );

    notifyListeners();
  }

  Future<Either<Failure, String>> signIn() async {
    debugPrint('=== AuthNotifier.signIn() ===');
    final result = await _authRepository.signInWithGoogle();
    result.fold(
      (failure) {
        debugPrint('=== AuthNotifier: Error al iniciar sesión ===');
        debugPrint('Failure type: ${failure.runtimeType}');
        debugPrint('Message: ${failure.message}');
        isSignedInState = AsyncValue.error(failure, StackTrace.current);
      },
      (id) {
        isSignedInState = const AsyncValue.data(true);
        userId = AsyncValue.data(id);
        _loadUserInfo();
      },
    );
    notifyListeners();
    return result;
  }

  Future<Either<Failure, void>> signOut() async {
    final result = await _authRepository.signOut();
    result.fold(
      (failure) {},
      (_) {
        isSignedInState = const AsyncValue.data(false);
        userId = const AsyncValue.data(null);
        userEmail = const AsyncValue.data(null);
        userName = const AsyncValue.data(null);
      },
    );
    notifyListeners();
    return result;
  }

  Future<bool> isSignedIn() async {
    final result = await _authRepository.isSignedIn();
    return result.fold((_) => false, (signedIn) => signedIn);
  }
}

final authProvider = ChangeNotifierProvider<AuthNotifier>((ref) {
  return AuthNotifier();
});
