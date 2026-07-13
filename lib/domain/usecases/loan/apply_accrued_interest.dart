import 'package:dartz/dartz.dart';
import '../../../core/errors/failures.dart';
import '../../repositories/loan_repository.dart';

class ApplyAccruedInterest {
  final LoanRepository repository;

  ApplyAccruedInterest(this.repository);

  Future<Either<Failure, void>> call() => repository.applyAccruedInterest();
}
