import 'package:dartz/dartz.dart';
import '../../../core/errors/failures.dart';
import '../../entities/receipt.dart';
import '../../repositories/payment_repository.dart';

class GetReceiptByPaymentId {
  final PaymentRepository repository;

  GetReceiptByPaymentId(this.repository);

  Future<Either<Failure, Receipt>> call(int paymentId) {
    return repository.getReceiptByPaymentId(paymentId);
  }
}
