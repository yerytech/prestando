import 'package:dartz/dartz.dart';
import 'package:sqflite/sqflite.dart' as sqflite;
import '../../core/errors/failures.dart';
import '../../domain/entities/loan.dart';
import '../../domain/repositories/loan_repository.dart';
import '../database/app_database.dart';
import '../datasources/local/loan_local_datasource.dart';
import '../models/loan_model.dart';

class LoanRepositoryImpl implements LoanRepository {
  final LoanLocalDataSource localDataSource;

  LoanRepositoryImpl({required this.localDataSource});

  @override
  Future<Either<Failure, Loan>> createLoan(Loan loan) async {
    try {
      final model = LoanModel.fromEntity(loan);
      final saved = await localDataSource.createLoan(model);
      return Right(saved.toEntity());
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, Loan>> getLoanById(int id) async {
    try {
      final loan = await localDataSource.getLoanById(id);
      if (loan == null) return Left(NotFoundFailure());
      return Right(loan.toEntity());
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<Loan>>> getLoansByClient(int clientId) async {
    try {
      final loans = await localDataSource.getLoansByClient(clientId);
      return Right(loans.map((m) => m.toEntity()).toList());
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<Loan>>> getActiveLoans() async {
    try {
      final loans = await localDataSource.getActiveLoans();
      return Right(loans.map((m) => m.toEntity()).toList());
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<Loan>>> getOverdueLoans() async {
    try {
      final loans = await localDataSource.getOverdueLoans();
      return Right(loans.map((m) => m.toEntity()).toList());
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<Loan>>> getAllLoans() async {
    try {
      final loans = await localDataSource.getAllLoans();
      return Right(loans.map((m) => m.toEntity()).toList());
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, Loan>> updateLoan(Loan loan) async {
    try {
      final model = LoanModel.fromEntity(loan);
      final saved = await localDataSource.updateLoan(model);
      return Right(saved.toEntity());
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deleteLoan(int id) async {
    try {
      await localDataSource.deleteLoan(id);
      return const Right(null);
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, double>> getTotalLent() async {
    try {
      final total = await localDataSource.getTotalLent();
      return Right(total);
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, double>> getTotalRecovered() async {
    try {
      final db = await _getDb();
      final total = await LoanModel.getTotalRecovered(db);
      return Right(total);
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, double>> getTotalInterestEarned() async {
    try {
      final db = await _getDb();
      final total = await LoanModel.getTotalInterest(db);
      return Right(total);
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, int>> getActiveLoansCount() async {
    try {
      final db = await _getDb();
      final count = await LoanModel.getActiveCount(db);
      return Right(count);
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, int>> getOverdueLoansCount() async {
    try {
      final db = await _getDb();
      final count = await LoanModel.getOverdueCount(db);
      return Right(count);
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, double>> getPendingCapital() async {
    try {
      final db = await _getDb();
      final total = await LoanModel.getPendingCapital(db);
      return Right(total);
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, double>> getPendingInterest() async {
    try {
      final db = await _getDb();
      final total = await LoanModel.getPendingInterest(db);
      return Right(total);
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, double>> getTodayCollections() async {
    try {
      final db = await _getDb();
      final now = DateTime.now();
      final start = DateTime(now.year, now.month, now.day);
      final end = start.add(const Duration(days: 1));
      final total = await LoanModel.getCollectionsByDateRange(db, start, end);
      return Right(total);
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, double>> getWeekCollections() async {
    try {
      final db = await _getDb();
      final now = DateTime.now();
      final weekDay = now.weekday;
      final start = now.subtract(Duration(days: weekDay - 1));
      final end = start.add(const Duration(days: 7));
      final total = await LoanModel.getCollectionsByDateRange(db, start, end);
      return Right(total);
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, double>> getMonthCollections() async {
    try {
      final db = await _getDb();
      final now = DateTime.now();
      final start = DateTime(now.year, now.month, 1);
      final end = DateTime(now.year, now.month + 1, 1);
      final total = await LoanModel.getCollectionsByDateRange(db, start, end);
      return Right(total);
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> applyAccruedInterest() async {
    try {
      await localDataSource.applyAccruedInterest();
      return const Right(null);
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }

  Future<sqflite.Database> _getDb() async {
    final db = await AppDatabase.database;
    return db;
  }
}
