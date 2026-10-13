import 'package:sqflite/sqflite.dart';
import '../../core/constants/db_constants.dart';
import '../../domain/entities/payment.dart';

class PaymentModel extends Payment {
  const PaymentModel({
    super.id,
    required super.loanId,
    required super.amount,
    super.capitalAmount,
    super.interestAmount,
    super.lateFeeAmount,
    required super.paymentDate,
    super.receiptNumber,
    super.type,
    super.notes,
  });

  factory PaymentModel.fromEntity(Payment payment) {
    return PaymentModel(
      id: payment.id,
      loanId: payment.loanId,
      amount: payment.amount,
      capitalAmount: payment.capitalAmount,
      interestAmount: payment.interestAmount,
      lateFeeAmount: payment.lateFeeAmount,
      paymentDate: payment.paymentDate,
      receiptNumber: payment.receiptNumber,
      type: payment.type,
      notes: payment.notes,
    );
  }

  factory PaymentModel.fromMap(Map<String, dynamic> map) {
    return PaymentModel(
      id: map['id'] as int?,
      loanId: map['loan_id'] as int,
      amount: (map['amount'] as num).toDouble(),
      capitalAmount: (map['capital_amount'] as num?)?.toDouble() ?? 0.0,
      interestAmount: (map['interest_amount'] as num?)?.toDouble() ?? 0.0,
      lateFeeAmount: (map['late_fee_amount'] as num?)?.toDouble() ?? 0.0,
      paymentDate: DateTime.parse(map['payment_date'] as String),
      receiptNumber: map['receipt_number'] as String?,
      type: _parseType(map['type'] as String? ?? 'partial'),
      notes: map['notes'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'loan_id': loanId,
      'amount': amount,
      'capital_amount': capitalAmount,
      'interest_amount': interestAmount,
      'late_fee_amount': lateFeeAmount,
      'payment_date': paymentDate.toIso8601String(),
      'receipt_number': receiptNumber,
      'type': _typeToString(type),
      'notes': notes,
    };
  }

  Payment toEntity() => Payment(
        id: id,
        loanId: loanId,
        amount: amount,
        capitalAmount: capitalAmount,
        interestAmount: interestAmount,
        lateFeeAmount: lateFeeAmount,
        paymentDate: paymentDate,
        receiptNumber: receiptNumber,
        type: type,
        notes: notes,
      );

  static PaymentType _parseType(String type) {
    switch (type) {
      case 'capital':
        return PaymentType.capital;
      case 'interest':
        return PaymentType.interest;
      default:
        return PaymentType.partial;
    }
  }

  static String _typeToString(PaymentType type) {
    switch (type) {
      case PaymentType.capital:
        return 'capital';
      case PaymentType.interest:
        return 'interest';
      case PaymentType.partial:
        return 'partial';
    }
  }

  static Future<List<PaymentModel>> getByLoan(Database db, int loanId) async {
    final maps = await db.query(
      DbConstants.tablePayments,
      where: 'loan_id = ?',
      whereArgs: [loanId],
      orderBy: 'payment_date DESC',
    );
    return maps.map((m) => PaymentModel.fromMap(m)).toList();
  }

  static Future<List<PaymentModel>> getAll(Database db) async {
    final maps = await db.query(
      DbConstants.tablePayments,
      orderBy: 'payment_date DESC',
    );
    return maps.map((m) => PaymentModel.fromMap(m)).toList();
  }

  static Future<int> insert(Database db, PaymentModel payment) async {
    return db.insert(DbConstants.tablePayments, payment.toMap());
  }

  static Future<int> delete(Database db, int id) async {
    return db.delete(DbConstants.tablePayments, where: 'id = ?', whereArgs: [id]);
  }

  static Future<double> getTotalByLoan(Database db, int loanId) async {
    final result = await db.rawQuery(
      'SELECT COALESCE(SUM(amount), 0) as total FROM ${DbConstants.tablePayments} WHERE loan_id = ?',
      [loanId],
    );
    return (result.first['total'] as num?)?.toDouble() ?? 0.0;
  }
}
