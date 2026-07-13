import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dartz/dartz.dart';
import 'package:prestando/core/errors/failures.dart';
import 'package:prestando/domain/entities/client.dart';
import 'package:prestando/domain/entities/loan.dart';
import 'package:prestando/domain/usecases/loan/get_all_loans.dart';
import 'package:prestando/domain/usecases/loan/get_active_loans.dart';
import 'package:prestando/domain/usecases/loan/get_loans_by_client.dart';
import 'package:prestando/domain/usecases/loan/create_loan.dart';
import 'package:prestando/domain/usecases/loan/update_loan_status.dart';
import 'package:prestando/domain/usecases/client/get_client.dart';
import 'package:prestando/data/repositories/loan_repository_impl.dart';
import 'package:prestando/data/repositories/client_repository_impl.dart';
import 'package:prestando/data/datasources/local/loan_local_datasource.dart';
import 'package:prestando/data/datasources/local/client_local_datasource.dart';

class LoanListNotifier extends ChangeNotifier {
  final GetAllLoans _getAllLoans;
  final GetActiveLoans _getActiveLoans;
  final GetLoansByClient _getLoansByClient;
  final CreateLoan _createLoan;
  final UpdateLoanStatus _updateLoanStatus;

  AsyncValue<List<Loan>> loansState = const AsyncValue.loading();

  LoanListNotifier()
      : _getAllLoans = GetAllLoans(
          LoanRepositoryImpl(localDataSource: LoanLocalDataSource()),
        ),
        _getActiveLoans = GetActiveLoans(
          LoanRepositoryImpl(localDataSource: LoanLocalDataSource()),
        ),
        _getLoansByClient = GetLoansByClient(
          LoanRepositoryImpl(localDataSource: LoanLocalDataSource()),
        ),
        _createLoan = CreateLoan(
          LoanRepositoryImpl(localDataSource: LoanLocalDataSource()),
        ),
        _updateLoanStatus = UpdateLoanStatus(
          LoanRepositoryImpl(localDataSource: LoanLocalDataSource()),
        );

  Future<void> loadLoans() async {
    loansState = const AsyncValue.loading();
    notifyListeners();
    final result = await _getAllLoans.call();
    result.fold(
      (failure) {
        loansState = AsyncValue.error(failure, StackTrace.current);
      },
      (loans) {
        loansState = AsyncValue.data(loans);
      },
    );
    notifyListeners();
  }

  Future<void> loadActiveLoans() async {
    loansState = const AsyncValue.loading();
    notifyListeners();
    final result = await _getActiveLoans.call();
    result.fold(
      (failure) {
        loansState = AsyncValue.error(failure, StackTrace.current);
      },
      (loans) {
        loansState = AsyncValue.data(loans);
      },
    );
    notifyListeners();
  }

  Future<void> loadLoansByClient(int clientId) async {
    loansState = const AsyncValue.loading();
    notifyListeners();
    final result = await _getLoansByClient.call(clientId);
    result.fold(
      (failure) {
        loansState = AsyncValue.error(failure, StackTrace.current);
      },
      (loans) {
        loansState = AsyncValue.data(loans);
      },
    );
    notifyListeners();
  }

  Future<Either<Failure, Loan>> createLoan(Loan loan) async {
    final result = await _createLoan.call(loan);
    result.fold(
      (failure) {},
      (_) => loadLoans(),
    );
    return result;
  }

  Future<Either<Failure, Loan>> updateLoan(Loan loan) async {
    final result = await _updateLoanStatus.call(loan);
    result.fold(
      (failure) {},
      (_) => loadLoans(),
    );
    return result;
  }
}

class LoanDetailNotifier extends ChangeNotifier {
  final GetClient _getClient;
  final GetAllLoans _getAllLoans;

  AsyncValue<({Loan loan, Client client})?> loanDetailState =
      const AsyncValue.data(null);
  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  LoanDetailNotifier()
      : _getClient = GetClient(
          ClientRepositoryImpl(localDataSource: ClientLocalDataSource()),
        ),
        _getAllLoans = GetAllLoans(
          LoanRepositoryImpl(localDataSource: LoanLocalDataSource()),
        );

  Future<void> loadLoanDetail(int loanId) async {
    loanDetailState = const AsyncValue.loading();
    if (!_disposed) notifyListeners();

    final loansResult = await _getAllLoans.call();
    await loansResult.fold(
      (failure) async {
        loanDetailState = AsyncValue.error(failure, StackTrace.current);
      },
      (loans) async {
        final loan = loans.where((l) => l.id == loanId).firstOrNull;
        if (loan == null) {
          loanDetailState = AsyncValue.error(
            NotFoundFailure(message: 'Préstamo no encontrado'),
            StackTrace.current,
          );
          if (!_disposed) notifyListeners();
          return;
        }

        final clientResult = await _getClient.call(loan.clientId);
        clientResult.fold(
          (failure) {
            loanDetailState = AsyncValue.error(failure, StackTrace.current);
          },
          (client) {
            loanDetailState = AsyncValue.data((loan: loan, client: client));
          },
        );
      },
    );
    if (!_disposed) notifyListeners();
  }
}

final loanListProvider = ChangeNotifierProvider<LoanListNotifier>((ref) {
  return LoanListNotifier();
});

final loanDetailProvider =
    ChangeNotifierProvider.autoDispose<LoanDetailNotifier>((ref) {
  return LoanDetailNotifier();
});
