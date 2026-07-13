import 'package:dartz/dartz.dart';
import '../../../core/errors/failures.dart';
import '../../entities/payment.dart';
import '../../entities/receipt.dart';
import '../../repositories/payment_repository.dart';

class GenerateReceipt {
  final PaymentRepository repository;

  GenerateReceipt(this.repository);

  Future<Either<Failure, Receipt>> call(Payment payment, {String paymentMethod = 'Efectivo'}) {
    return repository.generateReceipt(payment, paymentMethod: paymentMethod);
  }
}
