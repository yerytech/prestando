import 'package:dartz/dartz.dart';
import '../../../core/errors/failures.dart';
import '../../entities/loan.dart';
import '../../repositories/loan_repository.dart';

class CreateLoan {
  final LoanRepository repository;

  CreateLoan(this.repository);

  Future<Either<Failure, Loan>> call(Loan loan) async {
    if (loan.capital <= 0) {
      return Left(ValidationFailure(message: 'El capital debe ser mayor a 0'));
    }
    if (loan.interestRate < 0) {
      return Left(ValidationFailure(message: 'La tasa de interés no puede ser negativa'));
    }
    if (loan.clientId <= 0) {
      return Left(ValidationFailure(message: 'Seleccione un cliente válido'));
    }
    return repository.createLoan(loan);
  }
}
