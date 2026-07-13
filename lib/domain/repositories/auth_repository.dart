import 'package:dartz/dartz.dart';
import '../../core/errors/failures.dart';

abstract class AuthRepository {
  Future<Either<Failure, String>> signInWithGoogle();
  Future<Either<Failure, void>> signOut();
  Future<Either<Failure, bool>> isSignedIn();
  Future<Either<Failure, String?>> getCurrentUserId();
  Future<Either<Failure, String?>> getCurrentUserEmail();
  Future<Either<Failure, String?>> getCurrentUserName();
}
