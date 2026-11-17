import 'package:sqflite/sqflite.dart' hide DatabaseException;
import '../../database/app_database.dart';
import '../../models/loan_model.dart';
import '../../../core/errors/exceptions.dart';
import '../../../core/constants/db_constants.dart';
import '../../../domain/entities/loan.dart';

class LoanLocalDataSource {
  Future<Database> get _db => AppDatabase.database;

  Future<LoanModel> createLoan(LoanModel loan) async {
    try {
      final db = await _db;
      final id = await db.transaction((txn) async {
        final loanId = await txn.insert(DbConstants.tableLoans, loan.toMap());
        final nextPaymentDate = _calculateNextPaymentDate(
          loan.loanDate,
          loan.typeString,
        );
        await txn.update(
          DbConstants.tableLoans,
          {'next_payment_date': nextPaymentDate.toIso8601String()},
          where: 'id = ?',
          whereArgs: [loanId],
        );
        return loanId;
      });
      final saved = await LoanModel.getById(db, id);
      if (saved == null) {
        throw DatabaseException(message: 'Error al crear préstamo');
      }
      return saved;
    } on DatabaseException {
      rethrow;
    } catch (e) {
      throw DatabaseException(message: 'Error al crear préstamo: $e');
    }
  }

  Future<LoanModel?> getLoanById(int id) async {
    try {
      final db = await _db;
      return await LoanModel.getById(db, id);
    } catch (e) {
      throw DatabaseException(message: 'Error al obtener préstamo: $e');
    }
  }

  Future<List<LoanModel>> getLoansByClient(int clientId) async {
    try {
      final db = await _db;
      return await LoanModel.getByClient(db, clientId);
    } catch (e) {
      throw DatabaseException(
        message: 'Error al obtener préstamos del cliente: $e',
      );
    }
  }

  Future<List<LoanModel>> getActiveLoans() async {
    try {
      final db = await _db;
      return await LoanModel.getActive(db);
    } catch (e) {
      throw DatabaseException(
        message: 'Error al obtener préstamos activos: $e',
      );
    }
  }

  Future<List<LoanModel>> getOverdueLoans() async {
    try {
      final db = await _db;
      return await LoanModel.getOverdue(db);
    } catch (e) {
      throw DatabaseException(
        message: 'Error al obtener préstamos vencidos: $e',
      );
    }
  }

  Future<List<LoanModel>> getAllLoans() async {
    try {
      final db = await _db;
      return await LoanModel.getAll(db);
    } catch (e) {
      throw DatabaseException(message: 'Error al obtener préstamos: $e');
    }
  }

  Future<LoanModel> updateLoan(LoanModel loan) async {
    try {
      final db = await _db;
      await LoanModel.update(db, loan);
      final saved = await LoanModel.getById(db, loan.id!);
      if (saved == null) {
        throw NotFoundException(message: 'Préstamo no encontrado');
      }
      return saved;
    } on DatabaseException {
      rethrow;
    } on NotFoundException {
      rethrow;
    } catch (e) {
      throw DatabaseException(message: 'Error al actualizar préstamo: $e');
    }
  }

  Future<void> deleteLoan(int id) async {
    try {
      final db = await _db;
      await LoanModel.delete(db, id);
    } catch (e) {
      throw DatabaseException(message: 'Error al eliminar préstamo: $e');
    }
  }

  Future<double> getTotalLent() async {
    try {
      final db = await _db;
      return await LoanModel.getTotalLent(db);
    } catch (e) {
      throw DatabaseException(message: 'Error al calcular total prestado: $e');
    }
  }

  Future<void> applyAccruedInterest() async {
    try {
      final db = await _db;
      final activeLoans = await LoanModel.getActive(db);
      for (final loan in activeLoans) {
        if (!loan.cumulativeInterest) continue;
        final loanWithInterest = loan.toEntity().copyWith();
        final accrued = loanWithInterest.accruedInterest;
        if (accrued > 0) {
          await db.update(
            DbConstants.tableLoans,
            {
              'interest_paid': loan.interestPaid,
              'status': accrued > loan.capital * 0.5
                  ? 'overdue'
                  : loan.statusString,
            },
            where: 'id = ?',
            whereArgs: [loan.id],
          );
        }
      }
    } catch (e) {
      throw DatabaseException(
        message: 'Error al aplicar interés acumulado: $e',
      );
    }
  }

  DateTime _calculateNextPaymentDate(DateTime loanDate, String type) {
    if (type == 'weekly') {
      return loanDate.add(const Duration(days: 7));
    } else {
      return DateTime(loanDate.year, loanDate.month + 1, loanDate.day);
    }
  }
}

extension _LoanModelString on LoanModel {
  String get typeString => type == LoanType.weekly ? 'weekly' : 'monthly';
  String get statusString {
    switch (status) {
      case LoanStatus.active:
        return 'active';
      case LoanStatus.paid:
        return 'paid';
      case LoanStatus.overdue:
        return 'overdue';
      case LoanStatus.defaulted:
        return 'defaulted';
      case LoanStatus.cancelled:
        return 'cancelled';
    }
  }
}
