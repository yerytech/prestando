import 'package:dartz/dartz.dart';
import 'package:uuid/uuid.dart';

import '../../core/errors/exceptions.dart';
import '../../core/errors/failures.dart';
import '../../core/constants/db_constants.dart';
import '../../core/utils/qr_utils.dart';
import '../../domain/entities/payment.dart';
import '../../domain/entities/receipt.dart';
import '../../domain/repositories/business_repository.dart';
import '../../domain/repositories/payment_repository.dart';
import '../database/app_database.dart';
import '../models/client_model.dart';
import '../datasources/local/payment_local_datasource.dart';
import '../datasources/local/loan_local_datasource.dart';
import '../models/payment_model.dart';
import '../models/receipt_model.dart';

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
    } on ValidationException catch (e) {
      return Left(ValidationFailure(message: e.message));
    } on NotFoundException catch (e) {
      return Left(NotFoundFailure(message: e.message));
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
      final business = await _getBusinessSettings();

      final prevCapitalPaid = loanResult.capitalPaid - payment.capitalAmount;
      final prevInterestPaid = loanResult.interestPaid - payment.interestAmount;
      final previousBalance = loanResult.totalAmount - prevCapitalPaid - prevInterestPaid;
      final newBalance = loanResult.totalAmount - loanResult.capitalPaid - loanResult.interestPaid;
      final isFullyPaid = newBalance <= 0;
      final receiptNumber = _generateReceiptNumber();

      final qrData = QrUtils.generateReceiptQrData(
        receiptNumber: receiptNumber,
        clientName: '${client?.nombre ?? ''} ${client?.apellido ?? ''}'.trim(),
        clientId: client?.cedula ?? '',
        amount: payment.amount,
        date: DateTime.now(),
        businessName: business.businessName,
      );

      final receipt = ReceiptModel(
        receiptNumber: receiptNumber,
        paymentId: payment.id!,
        loanId: payment.loanId,
        clientId: loanResult.clientId,
        businessName: business.businessName,
        clientName: '${client?.nombre ?? ''} ${client?.apellido ?? ''}'.trim(),
        clientIdNumber: client?.cedula ?? '',
        clientPhone: client?.telefono ?? '',
        paymentMethod: paymentMethod,
        amountPaid: payment.amount,
        previousBalance: previousBalance,
        currentBalance: newBalance < 0 ? 0 : newBalance,
        remainingCapital: loanResult.capital - loanResult.capitalPaid,
        interestAmount: payment.interestAmount,
        lateFeeAmount: payment.lateFeeAmount,
        dateTime: DateTime.now(),
        nextPaymentDate: isFullyPaid ? null : loanResult.nextPaymentDate,
        isFullyPaid: isFullyPaid,
        qrData: qrData,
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
  Future<Either<Failure, List<Receipt>>> getAllReceipts() async {
    try {
      final receipts = await localDataSource.getAllReceipts();
      return Right(receipts.map((m) => m.toEntity()).toList());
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
    const uuid = Uuid();
    return 'RCP-${uuid.v4().substring(0, 8).toUpperCase()}';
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

  Future<BusinessSettings> _getBusinessSettings() async {
    try {
      final db = await AppDatabase.database;
      final maps = await db.query(
        DbConstants.tableBusinessSettings,
        where: 'id = ?',
        whereArgs: [1],
      );
      if (maps.isEmpty) return const BusinessSettings();
      final map = maps.first;
      return BusinessSettings(
        businessName: map['business_name'] as String? ?? 'Mi Negocio',
        address: map['address'] as String?,
        phone: map['phone'] as String?,
        email: map['email'] as String?,
        rnc: map['rnc'] as String?,
      );
    } catch (_) {
      return const BusinessSettings();
    }
  }
}
