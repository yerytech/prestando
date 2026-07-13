import 'package:dartz/dartz.dart';
import '../../core/errors/failures.dart';
import '../entities/loan.dart';

abstract class LoanRepository {
  Future<Either<Failure, Loan>> createLoan(Loan loan);
  Future<Either<Failure, Loan>> getLoanById(int id);
  Future<Either<Failure, List<Loan>>> getLoansByClient(int clientId);
  Future<Either<Failure, List<Loan>>> getActiveLoans();
  Future<Either<Failure, List<Loan>>> getOverdueLoans();
  Future<Either<Failure, List<Loan>>> getAllLoans();
  Future<Either<Failure, Loan>> updateLoan(Loan loan);
  Future<Either<Failure, void>> deleteLoan(int id);
  Future<Either<Failure, double>> getTotalLent();
  Future<Either<Failure, double>> getTotalRecovered();
  Future<Either<Failure, double>> getTotalInterestEarned();
  Future<Either<Failure, int>> getActiveLoansCount();
  Future<Either<Failure, int>> getOverdueLoansCount();
  Future<Either<Failure, double>> getPendingCapital();
  Future<Either<Failure, double>> getPendingInterest();
  Future<Either<Failure, double>> getTodayCollections();
  Future<Either<Failure, double>> getWeekCollections();
  Future<Either<Failure, double>> getMonthCollections();
  Future<Either<Failure, void>> applyAccruedInterest();
}
