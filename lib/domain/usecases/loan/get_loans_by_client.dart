import 'package:dartz/dartz.dart';
import '../../../core/errors/failures.dart';
import '../../entities/loan.dart';
import '../../repositories/loan_repository.dart';

class GetLoansByClient {
  final LoanRepository repository;

  GetLoansByClient(this.repository);

  Future<Either<Failure, List<Loan>>> call(int clientId) {
    return repository.getLoansByClient(clientId);
  }
}
