import 'package:flutter/foundation.dart';
import 'package:dartz/dartz.dart';
import '../../core/errors/failures.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/remote/google_auth_datasource.dart';

class AuthRepositoryImpl implements AuthRepository {
  final GoogleAuthDataSource authDataSource;

  AuthRepositoryImpl({required this.authDataSource});

  @override
  Future<Either<Failure, String>> signInWithGoogle() async {
    try {
      final account = await authDataSource.signIn();
      return Right(account.id);
    } catch (e, stack) {
      debugPrint('=== AuthRepositoryImpl.signInWithGoogle ERROR ===');
      debugPrint('Exception: $e');
      debugPrint('Stack trace: $stack');
      return Left(AuthFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> signOut() async {
    try {
      await authDataSource.signOut();
      return const Right(null);
    } catch (e) {
      return Left(AuthFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, bool>> isSignedIn() async {
    try {
      final signedIn = await authDataSource.isSignedIn();
      return Right(signedIn);
    } catch (e) {
      return Right(false);
    }
  }

  @override
  Future<Either<Failure, String?>> getCurrentUserId() async {
    try {
      final id = await authDataSource.getCurrentUserId();
      return Right(id);
    } catch (e) {
      return Right(null);
    }
  }

  @override
  Future<Either<Failure, String?>> getCurrentUserEmail() async {
    try {
      final email = await authDataSource.getCurrentUserEmail();
      return Right(email);
    } catch (e) {
      return Right(null);
    }
  }

  @override
  Future<Either<Failure, String?>> getCurrentUserName() async {
    try {
      final name = await authDataSource.getCurrentUserName();
      return Right(name);
    } catch (e) {
      return Right(null);
    }
  }
}
