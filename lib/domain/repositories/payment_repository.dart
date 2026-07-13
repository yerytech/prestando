import 'package:dartz/dartz.dart';
import '../../core/errors/failures.dart';
import '../entities/payment.dart';
import '../entities/receipt.dart';

abstract class PaymentRepository {
  Future<Either<Failure, Payment>> registerPayment(Payment payment);
  Future<Either<Failure, List<Payment>>> getPaymentsByLoan(int loanId);
  Future<Either<Failure, List<Payment>>> getAllPayments();
  Future<Either<Failure, Receipt>> generateReceipt(Payment payment, {String paymentMethod = 'Efectivo'});
  Future<Either<Failure, Receipt>> getReceiptByPaymentId(int paymentId);
  Future<Either<Failure, List<Receipt>>> getAllReceipts();
  Future<Either<Failure, void>> deletePayment(int id);
  Future<Either<Failure, double>> getTotalPaymentsByLoan(int loanId);
}
