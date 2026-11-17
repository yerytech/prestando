import 'package:sqflite/sqflite.dart' hide DatabaseException;
import '../../database/app_database.dart';
import '../../models/payment_model.dart';
import '../../models/loan_model.dart';
import '../../models/receipt_model.dart';
import '../../../core/errors/exceptions.dart';
import '../../../core/constants/db_constants.dart';
import '../../../core/utils/number_utils.dart';
import '../../../domain/entities/loan.dart';

class PaymentLocalDataSource {
  Future<Database> get _db => AppDatabase.database;

  Future<PaymentModel> registerPayment(PaymentModel payment) async {
    try {
      final db = await _db;

      final existingMaps = await db.query(
        DbConstants.tableLoans,
        where: 'id = ?',
        whereArgs: [payment.loanId],
      );
      if (existingMaps.isEmpty) {
        throw NotFoundException(message: 'Préstamo no encontrado');
      }
      final existingLoan = LoanModel.fromMap(existingMaps.first);
      final pendingBalance = existingLoan.balance;
      final pendingLateFee = existingLoan.lateFee();
      final totalDue = pendingBalance + pendingLateFee;
      if (payment.amount > totalDue + 0.0001) {
        final formatted = NumberUtils.formatCurrency(
          totalDue < 0 ? 0 : totalDue,
        );
        throw ValidationException(
          message: 'El monto excede el saldo pendiente de $formatted',
        );
      }

      return await db.transaction((txn) async {
        final loanMaps = await txn.query(
          DbConstants.tableLoans,
          where: 'id = ?',
          whereArgs: [payment.loanId],
        );
        if (loanMaps.isEmpty) {
          throw NotFoundException(message: 'Préstamo no encontrado');
        }
        final loan = LoanModel.fromMap(loanMaps.first);

        double lateFeeAmount = 0;
        double capitalAmount = 0;
        double interestAmount = 0;
        double remaining = payment.amount;

        final pendingLateFee = loan.lateFee();
        if (pendingLateFee > 0 && remaining > 0) {
          lateFeeAmount = remaining >= pendingLateFee
              ? pendingLateFee
              : remaining;
          remaining -= lateFeeAmount;
        }

        final pendingInterest =
            (loan.capital * loan.interestRate / 100) - loan.interestPaid;
        if (pendingInterest > 0 && remaining > 0) {
          interestAmount = remaining >= pendingInterest
              ? pendingInterest
              : remaining;
          remaining -= interestAmount;
        }
        if (remaining > 0) {
          capitalAmount = remaining;
        }

        final paymentWithAllocation = PaymentModel(
          loanId: payment.loanId,
          amount: payment.amount,
          capitalAmount: capitalAmount,
          interestAmount: interestAmount,
          lateFeeAmount: lateFeeAmount,
          paymentDate: payment.paymentDate,
          receiptNumber: payment.receiptNumber,
          type: payment.type,
          notes: payment.notes,
        );

        final paymentId = await txn.insert(
          DbConstants.tablePayments,
          paymentWithAllocation.toMap(),
        );

        final newCapitalPaid = loan.capitalPaid + capitalAmount;
        final newInterestPaid = loan.interestPaid + interestAmount;

        String newStatus;
        if (newCapitalPaid >= loan.capital) {
          newStatus = 'paid';
        } else {
          newStatus = 'active';
        }

        final nextPayment = _calculateNextPayment(
          loan.loanDate,
          loan.typeString,
          loan.nextPaymentDate,
        );

        await txn.update(
          DbConstants.tableLoans,
          {
            'capital_paid': newCapitalPaid,
            'interest_paid': newInterestPaid,
            'status': newStatus,
            'next_payment_date': newStatus == 'paid'
                ? null
                : nextPayment?.toIso8601String(),
          },
          where: 'id = ?',
          whereArgs: [payment.loanId],
        );

        final saved = await txn.query(
          DbConstants.tablePayments,
          where: 'id = ?',
          whereArgs: [paymentId],
        );
        return PaymentModel.fromMap(saved.first);
      });
    } on DatabaseException {
      rethrow;
    } on NotFoundException {
      rethrow;
    } on ValidationException {
      rethrow;
    } catch (e) {
      throw DatabaseException(message: 'Error al registrar pago: $e');
    }
  }

  Future<List<PaymentModel>> getPaymentsByLoan(int loanId) async {
    try {
      final db = await _db;
      return await PaymentModel.getByLoan(db, loanId);
    } catch (e) {
      throw DatabaseException(message: 'Error al obtener pagos: $e');
    }
  }

  Future<List<PaymentModel>> getAllPayments() async {
    try {
      final db = await _db;
      return await PaymentModel.getAll(db);
    } catch (e) {
      throw DatabaseException(message: 'Error al obtener pagos: $e');
    }
  }

  Future<ReceiptModel> generateReceipt(ReceiptModel receipt) async {
    try {
      final db = await _db;
      final id = await ReceiptModel.insert(db, receipt);
      final maps = await db.query(
        DbConstants.tableReceipts,
        where: 'id = ?',
        whereArgs: [id],
      );
      if (maps.isEmpty) {
        throw DatabaseException(message: 'Error al generar recibo');
      }
      return ReceiptModel.fromMap(maps.first);
    } catch (e) {
      throw DatabaseException(message: 'Error al generar recibo: $e');
    }
  }

  Future<ReceiptModel?> getReceiptByPaymentId(int paymentId) async {
    try {
      final db = await _db;
      return await ReceiptModel.getByPaymentId(db, paymentId);
    } catch (e) {
      throw DatabaseException(message: 'Error al obtener recibo: $e');
    }
  }

  Future<List<ReceiptModel>> getAllReceipts() async {
    try {
      final db = await _db;
      return await ReceiptModel.getAll(db);
    } catch (e) {
      throw DatabaseException(message: 'Error al obtener recibos: $e');
    }
  }

  Future<void> deletePayment(int id) async {
    try {
      final db = await _db;
      await PaymentModel.delete(db, id);
    } catch (e) {
      throw DatabaseException(message: 'Error al eliminar pago: $e');
    }
  }

  Future<double> getTotalPaymentsByLoan(int loanId) async {
    try {
      final db = await _db;
      return await PaymentModel.getTotalByLoan(db, loanId);
    } catch (e) {
      throw DatabaseException(message: 'Error al calcular total de pagos: $e');
    }
  }

  DateTime? _calculateNextPayment(
    DateTime loanDate,
    String type,
    DateTime? currentNextPayment,
  ) {
    if (type == 'weekly') {
      return (currentNextPayment ?? loanDate).add(const Duration(days: 7));
    } else {
      final base = currentNextPayment ?? loanDate;
      return DateTime(base.year, base.month + 1, base.day);
    }
  }
}

extension _LoanModelString2 on LoanModel {
  String get typeString => type == LoanType.weekly ? 'weekly' : 'monthly';
}
