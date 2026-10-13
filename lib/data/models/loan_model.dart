import 'package:sqflite/sqflite.dart';
import '../../core/constants/db_constants.dart';
import '../../domain/entities/loan.dart';

class LoanModel extends Loan {
  const LoanModel({
    super.id,
    required super.clientId,
    required super.capital,
    required super.interestRate,
    required super.loanDate,
    required super.type,
    super.status,
    super.capitalPaid,
    super.interestPaid,
    super.cumulativeInterest,
    super.lateFeeRate,
    super.lateFeeGraceDays,
    super.nextPaymentDate,
    super.notes,
  });

  factory LoanModel.fromEntity(Loan loan) {
    return LoanModel(
      id: loan.id,
      clientId: loan.clientId,
      capital: loan.capital,
      interestRate: loan.interestRate,
      loanDate: loan.loanDate,
      type: loan.type,
      status: loan.status,
      capitalPaid: loan.capitalPaid,
      interestPaid: loan.interestPaid,
      cumulativeInterest: loan.cumulativeInterest,
      lateFeeRate: loan.lateFeeRate,
      lateFeeGraceDays: loan.lateFeeGraceDays,
      nextPaymentDate: loan.nextPaymentDate,
      notes: loan.notes,
    );
  }

  factory LoanModel.fromMap(Map<String, dynamic> map) {
    return LoanModel(
      id: map['id'] as int?,
      clientId: map['client_id'] as int,
      capital: (map['capital'] as num).toDouble(),
      interestRate: (map['interest_rate'] as num).toDouble(),
      loanDate: DateTime.parse(map['loan_date'] as String),
      type: map['type'] == 'weekly' ? LoanType.weekly : LoanType.monthly,
      status: _parseStatus(map['status'] as String),
      capitalPaid: (map['capital_paid'] as num?)?.toDouble() ?? 0.0,
      interestPaid: (map['interest_paid'] as num?)?.toDouble() ?? 0.0,
      cumulativeInterest: (map['cumulative_interest'] as int?) == 1,
      lateFeeRate: (map['late_fee_rate'] as num?)?.toDouble() ?? 0.0,
      lateFeeGraceDays: (map['late_fee_grace_days'] as int?) ?? 0,
      nextPaymentDate: map['next_payment_date'] != null ? DateTime.parse(map['next_payment_date'] as String) : null,
      notes: map['notes'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'client_id': clientId,
      'capital': capital,
      'interest_rate': interestRate,
      'loan_date': loanDate.toIso8601String(),
      'type': type == LoanType.weekly ? 'weekly' : 'monthly',
      'status': _statusToString(status),
      'capital_paid': capitalPaid,
      'interest_paid': interestPaid,
      'cumulative_interest': cumulativeInterest ? 1 : 0,
      'late_fee_rate': lateFeeRate,
      'late_fee_grace_days': lateFeeGraceDays,
      'next_payment_date': nextPaymentDate?.toIso8601String(),
      'notes': notes,
    };
  }

  Loan toEntity() => Loan(
        id: id,
        clientId: clientId,
        capital: capital,
        interestRate: interestRate,
        loanDate: loanDate,
        type: type,
        status: status,
        capitalPaid: capitalPaid,
        interestPaid: interestPaid,
        cumulativeInterest: cumulativeInterest,
        lateFeeRate: lateFeeRate,
        lateFeeGraceDays: lateFeeGraceDays,
        nextPaymentDate: nextPaymentDate,
        notes: notes,
      );

  static LoanStatus _parseStatus(String status) {
    switch (status) {
      case 'active':
        return LoanStatus.active;
      case 'paid':
        return LoanStatus.paid;
      case 'overdue':
        return LoanStatus.overdue;
      case 'defaulted':
        return LoanStatus.defaulted;
      case 'cancelled':
        return LoanStatus.cancelled;
      default:
        return LoanStatus.active;
    }
  }

  static String _statusToString(LoanStatus status) {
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

  static Future<List<LoanModel>> getAll(Database db) async {
    final maps = await db.query(DbConstants.tableLoans, orderBy: 'loan_date DESC');
    return maps.map((m) => LoanModel.fromMap(m)).toList();
  }

  static Future<LoanModel?> getById(Database db, int id) async {
    final maps = await db.query(DbConstants.tableLoans, where: 'id = ?', whereArgs: [id]);
    if (maps.isEmpty) return null;
    return LoanModel.fromMap(maps.first);
  }

  static Future<List<LoanModel>> getByClient(Database db, int clientId) async {
    final maps = await db.query(
      DbConstants.tableLoans,
      where: 'client_id = ?',
      whereArgs: [clientId],
      orderBy: 'loan_date DESC',
    );
    return maps.map((m) => LoanModel.fromMap(m)).toList();
  }

  static Future<List<LoanModel>> getActive(Database db) async {
    final maps = await db.query(
      DbConstants.tableLoans,
      where: 'status = ?',
      whereArgs: ['active'],
      orderBy: 'loan_date DESC',
    );
    return maps.map((m) => LoanModel.fromMap(m)).toList();
  }

  static Future<List<LoanModel>> getOverdue(Database db) async {
    final maps = await db.query(
      DbConstants.tableLoans,
      where: 'status IN (?, ?)',
      whereArgs: ['overdue', 'active'],
      orderBy: 'loan_date DESC',
    );
    return maps.map((m) => LoanModel.fromMap(m)).toList();
  }

  static Future<int> insert(Database db, LoanModel loan) async {
    return db.insert(DbConstants.tableLoans, loan.toMap());
  }

  static Future<int> update(Database db, LoanModel loan) async {
    return db.update(
      DbConstants.tableLoans,
      loan.toMap(),
      where: 'id = ?',
      whereArgs: [loan.id],
    );
  }

  static Future<int> delete(Database db, int id) async {
    return db.delete(DbConstants.tableLoans, where: 'id = ?', whereArgs: [id]);
  }

  static Future<double> getTotalLent(Database db) async {
    final result = await db.rawQuery('SELECT COALESCE(SUM(capital), 0) as total FROM ${DbConstants.tableLoans}');
    return (result.first['total'] as num?)?.toDouble() ?? 0.0;
  }

  static Future<double> getTotalRecovered(Database db) async {
    final result = await db.rawQuery(
        'SELECT COALESCE(SUM(capital_paid), 0) as total FROM ${DbConstants.tableLoans}');
    return (result.first['total'] as num?)?.toDouble() ?? 0.0;
  }

  static Future<double> getTotalInterest(Database db) async {
    final result = await db.rawQuery(
        'SELECT COALESCE(SUM(interest_paid), 0) as total FROM ${DbConstants.tableLoans}');
    return (result.first['total'] as num?)?.toDouble() ?? 0.0;
  }

  static Future<int> getActiveCount(Database db) async {
    final result = await db.rawQuery(
        'SELECT COUNT(*) as count FROM ${DbConstants.tableLoans} WHERE status = ?', ['active']);
    return (result.first['count'] as int?) ?? 0;
  }

  static Future<int> getOverdueCount(Database db) async {
    final result = await db.rawQuery(
        'SELECT COUNT(*) as count FROM ${DbConstants.tableLoans} WHERE status IN (?, ?)',
        ['overdue', 'active']);
    return (result.first['count'] as int?) ?? 0;
  }

  static Future<double> getPendingCapital(Database db) async {
    final result = await db.rawQuery('''
      SELECT COALESCE(SUM(capital - capital_paid), 0) as total 
      FROM ${DbConstants.tableLoans} 
      WHERE status = ?
    ''', ['active']);
    return (result.first['total'] as num?)?.toDouble() ?? 0.0;
  }

  static Future<double> getPendingInterest(Database db) async {
    final result = await db.rawQuery('''
      SELECT COALESCE(SUM((capital * interest_rate / 100) - interest_paid), 0) as total 
      FROM ${DbConstants.tableLoans} 
      WHERE status = ?
    ''', ['active']);
    return (result.first['total'] as num?)?.toDouble() ?? 0.0;
  }

  static Future<double> getCollectionsByDateRange(Database db, DateTime start, DateTime end) async {
    final result = await db.rawQuery('''
      SELECT COALESCE(SUM(p.amount), 0) as total 
      FROM ${DbConstants.tablePayments} p
      INNER JOIN ${DbConstants.tableLoans} l ON p.loan_id = l.id
      WHERE p.payment_date >= ? AND p.payment_date <= ?
    ''', [start.toIso8601String(), end.toIso8601String()]);
    return (result.first['total'] as num?)?.toDouble() ?? 0.0;
  }
}
