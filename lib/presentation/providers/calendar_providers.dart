import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prestando/core/utils/date_utils.dart' as app_date_utils;
import 'package:prestando/domain/entities/payment.dart';
import 'package:prestando/data/datasources/local/payment_local_datasource.dart';
import 'package:prestando/data/datasources/local/loan_local_datasource.dart';
import 'package:prestando/data/repositories/payment_repository_impl.dart';
import 'package:prestando/domain/usecases/payment/get_payments_by_loan.dart';
import 'package:prestando/domain/usecases/loan/get_all_loans.dart';
import 'package:prestando/data/repositories/loan_repository_impl.dart';

class CalendarNotifier extends ChangeNotifier {
  final GetAllLoans _getAllLoans;
  final Map<int, GetPaymentsByLoan> _paymentUseCases = {};

  AsyncValue<List<Payment>> dayEvents = const AsyncValue.data([]);
  AsyncValue<Map<DateTime, List<Payment>>> monthEvents =
      const AsyncValue.data({});

  CalendarNotifier()
      : _getAllLoans = GetAllLoans(
          LoanRepositoryImpl(localDataSource: LoanLocalDataSource()),
        );

  GetPaymentsByLoan _getPaymentUseCase(int loanId) {
    if (!_paymentUseCases.containsKey(loanId)) {
      _paymentUseCases[loanId] = GetPaymentsByLoan(
        PaymentRepositoryImpl(
          localDataSource: PaymentLocalDataSource(),
          loanLocalDataSource: LoanLocalDataSource(),
        ),
      );
    }
    return _paymentUseCases[loanId]!;
  }

  Future<void> loadEventsForDate(DateTime date) async {
    dayEvents = const AsyncValue.loading();
    notifyListeners();

    try {
      final startOfDay = app_date_utils.AppDateUtils.getStartOfDay(date);
      final endOfDay = app_date_utils.AppDateUtils.getEndOfDay(date);

      final loansResult = await _getAllLoans.call();
      final payments = <Payment>[];

      await loansResult.fold(
        (failure) async {
          dayEvents = AsyncValue.error(failure, StackTrace.current);
        },
        (loans) async {
          for (final loan in loans) {
            final result = await _getPaymentUseCase(loan.clientId).call(loan.id!);
            result.fold(
              (_) {},
              (loanPayments) {
                payments.addAll(
                  loanPayments.where((p) =>
                      p.paymentDate.isAfter(startOfDay) &&
                      p.paymentDate.isBefore(endOfDay)),
                );
              },
            );
          }
          dayEvents = AsyncValue.data(payments);
        },
      );
    } catch (e) {
      dayEvents = AsyncValue.error(e, StackTrace.current);
    }

    notifyListeners();
  }

  Future<void> loadWeekEvents() async {
    final now = DateTime.now();
    final startOfWeek = app_date_utils.AppDateUtils.getStartOfWeek(now);
    final endOfWeek = app_date_utils.AppDateUtils.getEndOfWeek(now);

    dayEvents = const AsyncValue.loading();
    notifyListeners();

    try {
      final loansResult = await _getAllLoans.call();
      final payments = <Payment>[];

      await loansResult.fold(
        (failure) async {
          dayEvents = AsyncValue.error(failure, StackTrace.current);
        },
        (loans) async {
          for (final loan in loans) {
            final result = await _getPaymentUseCase(loan.clientId).call(loan.id!);
            result.fold(
              (_) {},
              (loanPayments) {
                payments.addAll(
                  loanPayments.where((p) =>
                      p.paymentDate.isAfter(startOfWeek) &&
                      p.paymentDate.isBefore(endOfWeek)),
                );
              },
            );
          }
          dayEvents = AsyncValue.data(payments);
        },
      );
    } catch (e) {
      dayEvents = AsyncValue.error(e, StackTrace.current);
    }

    notifyListeners();
  }

  Future<void> loadMonthEvents(DateTime month) async {
    final startOfMonth = app_date_utils.AppDateUtils.getStartOfMonth(month);
    final endOfMonth = app_date_utils.AppDateUtils.getEndOfMonth(month);

    monthEvents = const AsyncValue.loading();
    notifyListeners();

    try {
      final loansResult = await _getAllLoans.call();
      final eventsMap = <DateTime, List<Payment>>{};

      await loansResult.fold(
        (failure) async {
          monthEvents = AsyncValue.error(failure, StackTrace.current);
        },
        (loans) async {
          for (final loan in loans) {
            final result = await _getPaymentUseCase(loan.clientId).call(loan.id!);
            result.fold(
              (_) {},
              (loanPayments) {
                for (final payment in loanPayments) {
                  if (payment.paymentDate.isAfter(startOfMonth) &&
                      payment.paymentDate.isBefore(endOfMonth)) {
                    final dayKey = app_date_utils.AppDateUtils.getStartOfDay(payment.paymentDate);
                    eventsMap.putIfAbsent(dayKey, () => []);
                    eventsMap[dayKey]!.add(payment);
                  }
                }
              },
            );
          }
          monthEvents = AsyncValue.data(eventsMap);
        },
      );
    } catch (e) {
      monthEvents = AsyncValue.error(e, StackTrace.current);
    }

    notifyListeners();
  }
}

final calendarProvider = ChangeNotifierProvider<CalendarNotifier>((ref) {
  return CalendarNotifier();
});
