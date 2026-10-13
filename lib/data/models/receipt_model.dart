import 'package:sqflite/sqflite.dart';
import '../../core/constants/db_constants.dart';
import '../../domain/entities/receipt.dart';

class ReceiptModel extends Receipt {
  const ReceiptModel({
    super.id,
    required super.receiptNumber,
    required super.paymentId,
    required super.loanId,
    required super.clientId,
    required super.businessName,
    required super.clientName,
    required super.clientIdNumber,
    super.clientPhone,
    super.paymentMethod,
    required super.amountPaid,
    required super.previousBalance,
    required super.currentBalance,
    required super.remainingCapital,
    required super.interestAmount,
    super.lateFeeAmount,
    required super.dateTime,
    super.nextPaymentDate,
    super.isFullyPaid,
    super.signature,
    super.qrData,
  });

  factory ReceiptModel.fromEntity(Receipt receipt) {
    return ReceiptModel(
      id: receipt.id,
      receiptNumber: receipt.receiptNumber,
      paymentId: receipt.paymentId,
      loanId: receipt.loanId,
      clientId: receipt.clientId,
      businessName: receipt.businessName,
      clientName: receipt.clientName,
      clientIdNumber: receipt.clientIdNumber,
      clientPhone: receipt.clientPhone,
      paymentMethod: receipt.paymentMethod,
      amountPaid: receipt.amountPaid,
      previousBalance: receipt.previousBalance,
      currentBalance: receipt.currentBalance,
      remainingCapital: receipt.remainingCapital,
      interestAmount: receipt.interestAmount,
      lateFeeAmount: receipt.lateFeeAmount,
      dateTime: receipt.dateTime,
      nextPaymentDate: receipt.nextPaymentDate,
      isFullyPaid: receipt.isFullyPaid,
      signature: receipt.signature,
      qrData: receipt.qrData,
    );
  }

  factory ReceiptModel.fromMap(Map<String, dynamic> map) {
    return ReceiptModel(
      id: map['id'] as int?,
      receiptNumber: map['receipt_number'] as String,
      paymentId: map['payment_id'] as int,
      loanId: map['loan_id'] as int,
      clientId: map['client_id'] as int,
      businessName: map['business_name'] as String,
      clientName: map['client_name'] as String,
      clientIdNumber: map['client_id_number'] as String,
      clientPhone: (map['client_phone'] as String?) ?? '',
      paymentMethod: (map['payment_method'] as String?) ?? 'Efectivo',
      amountPaid: (map['amount_paid'] as num).toDouble(),
      previousBalance: (map['previous_balance'] as num).toDouble(),
      currentBalance: (map['current_balance'] as num).toDouble(),
      remainingCapital: (map['remaining_capital'] as num).toDouble(),
      interestAmount: (map['interest_amount'] as num).toDouble(),
      lateFeeAmount: (map['late_fee_amount'] as num?)?.toDouble() ?? 0.0,
      dateTime: DateTime.parse(map['date_time'] as String),
      nextPaymentDate: map['next_payment_date'] != null
          ? DateTime.parse(map['next_payment_date'] as String)
          : null,
      isFullyPaid: (map['is_fully_paid'] as int?) == 1,
      signature: map['signature'] as String?,
      qrData: map['qr_data'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'receipt_number': receiptNumber,
      'payment_id': paymentId,
      'loan_id': loanId,
      'client_id': clientId,
      'business_name': businessName,
      'client_name': clientName,
      'client_id_number': clientIdNumber,
      'client_phone': clientPhone,
      'payment_method': paymentMethod,
      'amount_paid': amountPaid,
      'previous_balance': previousBalance,
      'current_balance': currentBalance,
      'remaining_capital': remainingCapital,
      'interest_amount': interestAmount,
      'late_fee_amount': lateFeeAmount,
      'date_time': dateTime.toIso8601String(),
      'next_payment_date': nextPaymentDate?.toIso8601String(),
      'is_fully_paid': isFullyPaid ? 1 : 0,
      'signature': signature,
      'qr_data': qrData,
    };
  }

  Receipt toEntity() => Receipt(
        id: id,
        receiptNumber: receiptNumber,
        paymentId: paymentId,
        loanId: loanId,
        clientId: clientId,
        businessName: businessName,
        clientName: clientName,
        clientIdNumber: clientIdNumber,
        clientPhone: clientPhone,
        paymentMethod: paymentMethod,
        amountPaid: amountPaid,
        previousBalance: previousBalance,
        currentBalance: currentBalance,
        remainingCapital: remainingCapital,
        interestAmount: interestAmount,
        lateFeeAmount: lateFeeAmount,
        dateTime: dateTime,
        nextPaymentDate: nextPaymentDate,
        isFullyPaid: isFullyPaid,
        signature: signature,
        qrData: qrData,
      );

  static Future<ReceiptModel?> getByPaymentId(Database db, int paymentId) async {
    final maps = await db.query(
      DbConstants.tableReceipts,
      where: 'payment_id = ?',
      whereArgs: [paymentId],
    );
    if (maps.isEmpty) return null;
    return ReceiptModel.fromMap(maps.first);
  }

  static Future<List<ReceiptModel>> getAll(Database db) async {
    final maps = await db.query(
      DbConstants.tableReceipts,
      orderBy: 'date_time DESC',
    );
    return maps.map((m) => ReceiptModel.fromMap(m)).toList();
  }

  static Future<int> insert(Database db, ReceiptModel receipt) async {
    return db.insert(DbConstants.tableReceipts, receipt.toMap());
  }
}
