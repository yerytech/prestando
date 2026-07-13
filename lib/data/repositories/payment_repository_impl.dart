import 'package:dartz/dartz.dart';
import '../../core/errors/failures.dart';
import '../../core/constants/db_constants.dart';
import '../../domain/entities/payment.dart';
import '../../domain/entities/receipt.dart';
import '../../domain/repositories/payment_repository.dart';
import '../database/app_database.dart';
import '../models/client_model.dart';
import '../datasources/local/payment_local_datasource.dart';
import '../datasources/local/loan_local_datasource.dart';
import '../models/payment_model.dart';
import '../models/receipt_model.dart';
import '../../core/constants/app_constants.dart';

class PaymentRepositoryImpl implements PaymentRepository {
  final PaymentLocalDataSource localDataSource;
  final LoanLocalDataSource loanLocalDataSource;

  PaymentRepositoryImpl({
    required this.localDataSource,
    required this.loanLocalDataSource,
  });

  @override
  Future<Either<Failure, Payment>> registerPayment(Payment payment) async {
    try {
      final model = PaymentModel.fromEntity(payment);
      final saved = await localDataSource.registerPayment(model);
      return Right(saved.toEntity());
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<Payment>>> getPaymentsByLoan(int loanId) async {
    try {
      final payments = await localDataSource.getPaymentsByLoan(loanId);
      return Right(payments.map((m) => m.toEntity()).toList());
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<Payment>>> getAllPayments() async {
    try {
      final payments = await localDataSource.getAllPayments();
      return Right(payments.map((m) => m.toEntity()).toList());
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, Receipt>> generateReceipt(Payment payment, {String paymentMethod = 'Efectivo'}) async {
    try {
      final loanResult = await loanLocalDataSource.getLoanById(payment.loanId);
      if (loanResult == null) return Left(NotFoundFailure(message: 'Préstamo no encontrado'));
      final client = await _getClientById(loanResult.clientId);

      final prevCapitalPaid = loanResult.capitalPaid - payment.capitalAmount;
      final prevInterestPaid = loanResult.interestPaid - payment.interestAmount;
      final previousBalance = loanResult.totalAmount - prevCapitalPaid - prevInterestPaid;
      final newBalance = loanResult.totalAmount - loanResult.capitalPaid - loanResult.interestPaid;
      final isFullyPaid = newBalance <= 0;

      final receipt = ReceiptModel(
        receiptNumber: _generateReceiptNumber(),
        paymentId: payment.id!,
        loanId: payment.loanId,
        clientId: loanResult.clientId,
        businessName: AppConstants.companyName,
        clientName: '${client?.nombre ?? ''} ${client?.apellido ?? ''}'.trim(),
        clientIdNumber: client?.cedula ?? '',
        clientPhone: client?.telefono ?? '',
        paymentMethod: paymentMethod,
        amountPaid: payment.amount,
        previousBalance: previousBalance,
        currentBalance: newBalance < 0 ? 0 : newBalance,
        remainingCapital: loanResult.capital - loanResult.capitalPaid,
        interestAmount: payment.interestAmount,
        dateTime: DateTime.now(),
        nextPaymentDate: isFullyPaid ? null : loanResult.nextPaymentDate,
        isFullyPaid: isFullyPaid,
      );

      final saved = await localDataSource.generateReceipt(receipt);
      return Right(saved.toEntity());
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, Receipt>> getReceiptByPaymentId(int paymentId) async {
    try {
      final receipt = await localDataSource.getReceiptByPaymentId(paymentId);
      if (receipt == null) return Left(NotFoundFailure());
      return Right(receipt.toEntity());
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deletePayment(int id) async {
    try {
      await localDataSource.deletePayment(id);
      return const Right(null);
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, double>> getTotalPaymentsByLoan(int loanId) async {
    try {
      final total = await localDataSource.getTotalPaymentsByLoan(loanId);
      return Right(total);
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }

  String _generateReceiptNumber() {
    final now = DateTime.now();
    final timestamp = now.millisecondsSinceEpoch.toString().substring(5);
    return 'RCP-$timestamp';
  }

  Future<ClientModel?> _getClientById(int clientId) async {
    try {
      final db = await AppDatabase.database;
      final maps = await db.query(
        DbConstants.tableClients,
        where: 'id = ?',
        whereArgs: [clientId],
      );
      if (maps.isEmpty) return null;
      return ClientModel.fromMap(maps.first);
    } catch (_) {
      return null;
    }
  }
}
