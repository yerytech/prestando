import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dartz/dartz.dart';
import 'package:prestando/data/datasources/local/client_local_datasource.dart';
import 'package:prestando/data/datasources/local/loan_local_datasource.dart';
import 'package:prestando/data/repositories/client_repository_impl.dart';
import 'package:prestando/data/repositories/loan_repository_impl.dart';
import 'package:prestando/domain/repositories/loan_repository.dart';
import 'package:prestando/domain/repositories/client_repository.dart';
import 'package:prestando/core/errors/failures.dart';

class DashboardData {
  final double totalLent;
  final double totalRecovered;
  final double totalInterest;
  final int activeClients;
  final int activeLoans;
  final int overdueLoans;
  final double todayCollections;
  final double weekCollections;
  final double monthCollections;
  final double pendingCapital;
  final double pendingInterest;

  const DashboardData({
    this.totalLent = 0.0,
    this.totalRecovered = 0.0,
    this.totalInterest = 0.0,
    this.activeClients = 0,
    this.activeLoans = 0,
    this.overdueLoans = 0,
    this.todayCollections = 0.0,
    this.weekCollections = 0.0,
    this.monthCollections = 0.0,
    this.pendingCapital = 0.0,
    this.pendingInterest = 0.0,
  });

  DashboardData copyWith({
    double? totalLent,
    double? totalRecovered,
    double? totalInterest,
    int? activeClients,
    int? activeLoans,
    int? overdueLoans,
    double? todayCollections,
    double? weekCollections,
    double? monthCollections,
    double? pendingCapital,
    double? pendingInterest,
  }) {
    return DashboardData(
      totalLent: totalLent ?? this.totalLent,
      totalRecovered: totalRecovered ?? this.totalRecovered,
      totalInterest: totalInterest ?? this.totalInterest,
      activeClients: activeClients ?? this.activeClients,
      activeLoans: activeLoans ?? this.activeLoans,
      overdueLoans: overdueLoans ?? this.overdueLoans,
      todayCollections: todayCollections ?? this.todayCollections,
      weekCollections: weekCollections ?? this.weekCollections,
      monthCollections: monthCollections ?? this.monthCollections,
      pendingCapital: pendingCapital ?? this.pendingCapital,
      pendingInterest: pendingInterest ?? this.pendingInterest,
    );
  }
}

class DashboardNotifier extends ChangeNotifier {
  final LoanRepository _loanRepository;
  final ClientRepository _clientRepository;

  AsyncValue<DashboardData> dashboardState = const AsyncValue.loading();

  DashboardNotifier()
      : _loanRepository = LoanRepositoryImpl(
          localDataSource: LoanLocalDataSource(),
        ),
        _clientRepository = ClientRepositoryImpl(
          localDataSource: ClientLocalDataSource(),
        );

  Future<void> loadDashboard() async {
    dashboardState = const AsyncValue.loading();
    notifyListeners();

    try {
      final results = await Future.wait([
        _loanRepository.getTotalLent(),
        _loanRepository.getTotalRecovered(),
        _loanRepository.getTotalInterestEarned(),
        _clientRepository.getTotalClients(),
        _loanRepository.getActiveLoansCount(),
        _loanRepository.getOverdueLoansCount(),
        _loanRepository.getTodayCollections(),
        _loanRepository.getWeekCollections(),
        _loanRepository.getMonthCollections(),
        _loanRepository.getPendingCapital(),
        _loanRepository.getPendingInterest(),
      ]);

      double extractValue(Either<Failure, dynamic> result, double defaultValue) {
        return result.fold((_) => defaultValue, (value) {
          if (value is double) return value;
          if (value is int) return value.toDouble();
          return defaultValue;
        });
      }

      int extractInt(Either<Failure, dynamic> result, int defaultValue) {
        return result.fold((_) => defaultValue, (value) {
          if (value is int) return value;
          if (value is double) return value.toInt();
          return defaultValue;
        });
      }

      final data = DashboardData(
        totalLent: extractValue(results[0], 0.0),
        totalRecovered: extractValue(results[1], 0.0),
        totalInterest: extractValue(results[2], 0.0),
        activeClients: extractInt(results[3], 0),
        activeLoans: extractInt(results[4], 0),
        overdueLoans: extractInt(results[5], 0),
        todayCollections: extractValue(results[6], 0.0),
        weekCollections: extractValue(results[7], 0.0),
        monthCollections: extractValue(results[8], 0.0),
        pendingCapital: extractValue(results[9], 0.0),
        pendingInterest: extractValue(results[10], 0.0),
      );

      dashboardState = AsyncValue.data(data);
    } catch (e) {
      dashboardState = AsyncValue.error(e, StackTrace.current);
    }

    notifyListeners();
  }
}

final dashboardProvider = ChangeNotifierProvider<DashboardNotifier>((ref) {
  return DashboardNotifier();
});
