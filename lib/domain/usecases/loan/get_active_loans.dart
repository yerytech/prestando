import 'package:dartz/dartz.dart';
import '../../../core/errors/failures.dart';
import '../../entities/loan.dart';
import '../../repositories/loan_repository.dart';

class GetActiveLoans {
  final LoanRepository repository;

  GetActiveLoans(this.repository);

  Future<Either<Failure, List<Loan>>> call() => repository.getActiveLoans();
}
