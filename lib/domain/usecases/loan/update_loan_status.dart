import 'package:dartz/dartz.dart';
import '../../../core/errors/failures.dart';
import '../../entities/loan.dart';
import '../../repositories/loan_repository.dart';

class UpdateLoanStatus {
  final LoanRepository repository;

  UpdateLoanStatus(this.repository);

  Future<Either<Failure, Loan>> call(Loan loan) async {
    if (loan.id == null) {
      return Left(ValidationFailure(message: 'ID de préstamo requerido'));
    }
    return repository.updateLoan(loan);
  }
}
