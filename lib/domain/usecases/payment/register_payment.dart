import 'package:dartz/dartz.dart';
import '../../../core/errors/failures.dart';
import '../../entities/payment.dart';
import '../../repositories/payment_repository.dart';

class RegisterPayment {
  final PaymentRepository repository;

  RegisterPayment(this.repository);

  Future<Either<Failure, Payment>> call(Payment payment) async {
    if (payment.amount <= 0) {
      return Left(ValidationFailure(message: 'El monto del pago debe ser mayor a 0'));
    }
    if (payment.loanId <= 0) {
      return Left(ValidationFailure(message: 'Seleccione un préstamo válido'));
    }
    return repository.registerPayment(payment);
  }
}
