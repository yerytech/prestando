import 'package:dartz/dartz.dart';
import '../../../core/errors/failures.dart';
import '../../entities/payment.dart';
import '../../repositories/payment_repository.dart';

class GetPaymentsByLoan {
  final PaymentRepository repository;

  GetPaymentsByLoan(this.repository);

  Future<Either<Failure, List<Payment>>> call(int loanId) {
    return repository.getPaymentsByLoan(loanId);
  }
}
