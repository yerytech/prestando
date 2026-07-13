import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dartz/dartz.dart';
import 'package:prestando/core/errors/failures.dart';
import 'package:prestando/domain/entities/payment.dart';
import 'package:prestando/domain/entities/receipt.dart';
import 'package:prestando/domain/usecases/payment/get_payments_by_loan.dart';
import 'package:prestando/domain/usecases/payment/register_payment.dart';
import 'package:prestando/domain/usecases/payment/generate_receipt.dart';
import 'package:prestando/domain/usecases/payment/get_receipt_by_payment_id.dart';
import 'package:prestando/domain/usecases/payment/get_all_receipts.dart';
import 'package:prestando/data/repositories/payment_repository_impl.dart';
import 'package:prestando/data/datasources/local/payment_local_datasource.dart';
import 'package:prestando/data/datasources/local/loan_local_datasource.dart';

final _paymentRepository = PaymentRepositoryImpl(
  localDataSource: PaymentLocalDataSource(),
  loanLocalDataSource: LoanLocalDataSource(),
);

class PaymentListNotifier extends ChangeNotifier {
  final GetPaymentsByLoan _getPaymentsByLoan;
  final RegisterPayment _registerPayment;
  final GenerateReceipt _generateReceipt;
  final GetReceiptByPaymentId _getReceiptByPaymentId;
  final GetAllReceipts _getAllReceipts;

  AsyncValue<List<Payment>> paymentsState = const AsyncValue.loading();
  AsyncValue<Receipt?> lastReceipt = const AsyncValue.data(null);
  AsyncValue<List<Receipt>> allReceiptsState = const AsyncValue.loading();
  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  PaymentListNotifier()
      : _getPaymentsByLoan = GetPaymentsByLoan(_paymentRepository),
        _registerPayment = RegisterPayment(_paymentRepository),
        _generateReceipt = GenerateReceipt(_paymentRepository),
        _getReceiptByPaymentId = GetReceiptByPaymentId(_paymentRepository),
        _getAllReceipts = GetAllReceipts(_paymentRepository);

  Future<void> loadPayments(int loanId) async {
    paymentsState = const AsyncValue.loading();
    if (!_disposed) notifyListeners();
    final result = await _getPaymentsByLoan.call(loanId);
    result.fold(
      (failure) {
        paymentsState = AsyncValue.error(failure, StackTrace.current);
      },
      (payments) {
        paymentsState = AsyncValue.data(payments);
      },
    );
    if (!_disposed) notifyListeners();
  }

  Future<Either<Failure, Payment>> registerPayment(Payment payment) async {
    final result = await _registerPayment.call(payment);
    result.fold(
      (failure) {},
      (_) => loadPayments(payment.loanId),
    );
    return result;
  }

  Future<Either<Failure, void>> deletePayment(int id) async {
    try {
      await _paymentRepository.deletePayment(id);
      return const Right(null);
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }

  Future<Either<Failure, Receipt>> generateReceipt(Payment payment, {String paymentMethod = 'Efectivo'}) async {
    final result = await _generateReceipt.call(payment, paymentMethod: paymentMethod);
    result.fold(
      (failure) {
        lastReceipt = AsyncValue.error(failure, StackTrace.current);
      },
      (receipt) {
        lastReceipt = AsyncValue.data(receipt);
      },
    );
    if (!_disposed) notifyListeners();
    return result;
  }

  Future<Either<Failure, Receipt>> loadReceiptByPaymentId(int paymentId) async {
    return _getReceiptByPaymentId.call(paymentId);
  }

  Future<void> loadAllReceipts() async {
    allReceiptsState = const AsyncValue.loading();
    if (!_disposed) notifyListeners();
    final result = await _getAllReceipts.call();
    result.fold(
      (failure) {
        allReceiptsState = AsyncValue.error(failure, StackTrace.current);
      },
      (receipts) {
        allReceiptsState = AsyncValue.data(receipts);
      },
    );
    if (!_disposed) notifyListeners();
  }
}

final paymentListProvider =
    ChangeNotifierProvider.autoDispose<PaymentListNotifier>((ref) {
  return PaymentListNotifier();
});

final receiptByPaymentIdProvider = FutureProvider.family<Receipt?, int>((ref, paymentId) async {
  final notifier = ref.read(paymentListProvider);
  final result = await notifier.loadReceiptByPaymentId(paymentId);
  return result.fold(
    (failure) => null,
    (receipt) => receipt,
  );
});
