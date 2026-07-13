import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dartz/dartz.dart';
import 'package:prestando/core/errors/failures.dart';
import 'package:prestando/domain/entities/payment.dart';
import 'package:prestando/domain/entities/receipt.dart';
import 'package:prestando/domain/usecases/payment/get_payments_by_loan.dart';
import 'package:prestando/domain/usecases/payment/register_payment.dart';
import 'package:prestando/domain/usecases/payment/generate_receipt.dart';
import 'package:prestando/data/repositories/payment_repository_impl.dart';
import 'package:prestando/data/datasources/local/payment_local_datasource.dart';
import 'package:prestando/data/datasources/local/loan_local_datasource.dart';

class PaymentListNotifier extends ChangeNotifier {
  final GetPaymentsByLoan _getPaymentsByLoan;
  final RegisterPayment _registerPayment;
  final GenerateReceipt _generateReceipt;

  AsyncValue<List<Payment>> paymentsState = const AsyncValue.loading();
  AsyncValue<Receipt?> lastReceipt = const AsyncValue.data(null);

  PaymentListNotifier()
      : _getPaymentsByLoan = GetPaymentsByLoan(
          PaymentRepositoryImpl(
            localDataSource: PaymentLocalDataSource(),
            loanLocalDataSource: LoanLocalDataSource(),
          ),
        ),
        _registerPayment = RegisterPayment(
          PaymentRepositoryImpl(
            localDataSource: PaymentLocalDataSource(),
            loanLocalDataSource: LoanLocalDataSource(),
          ),
        ),
        _generateReceipt = GenerateReceipt(
          PaymentRepositoryImpl(
            localDataSource: PaymentLocalDataSource(),
            loanLocalDataSource: LoanLocalDataSource(),
          ),
        );

  Future<void> loadPayments(int loanId) async {
    paymentsState = const AsyncValue.loading();
    notifyListeners();
    final result = await _getPaymentsByLoan.call(loanId);
    result.fold(
      (failure) {
        paymentsState = AsyncValue.error(failure, StackTrace.current);
      },
      (payments) {
        paymentsState = AsyncValue.data(payments);
      },
    );
    notifyListeners();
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
    final repository = PaymentRepositoryImpl(
      localDataSource: PaymentLocalDataSource(),
      loanLocalDataSource: LoanLocalDataSource(),
    );
    try {
      await repository.deletePayment(id);
      return const Right(null);
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }

  Future<Either<Failure, Receipt>> generateReceipt(Payment payment) async {
    final result = await _generateReceipt.call(payment);
    result.fold(
      (failure) {
        lastReceipt = AsyncValue.error(failure, StackTrace.current);
      },
      (receipt) {
        lastReceipt = AsyncValue.data(receipt);
      },
    );
    notifyListeners();
    return result;
  }
}

final paymentListProvider =
    ChangeNotifierProvider.autoDispose<PaymentListNotifier>((ref) {
  return PaymentListNotifier();
});
