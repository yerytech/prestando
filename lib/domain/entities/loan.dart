enum LoanType { weekly, monthly }

enum LoanStatus { active, paid, overdue, defaulted, cancelled }

class Loan {
  final int? id;
  final int clientId;
  final double capital;
  final double interestRate;
  final DateTime loanDate;
  final LoanType type;
  final LoanStatus status;
  final double capitalPaid;
  final double interestPaid;
  final bool cumulativeInterest;
  final double lateFeeRate;
  final int lateFeeGraceDays;
  final DateTime? nextPaymentDate;
  final String? notes;

  const Loan({
    this.id,
    required this.clientId,
    required this.capital,
    required this.interestRate,
    required this.loanDate,
    required this.type,
    this.status = LoanStatus.active,
    this.capitalPaid = 0.0,
    this.interestPaid = 0.0,
    this.cumulativeInterest = true,
    this.lateFeeRate = 0.0,
    this.lateFeeGraceDays = 0,
    this.nextPaymentDate,
    this.notes,
  });

  double get calculatedInterest => capital * (interestRate / 100);
  double get totalAmount => capital + calculatedInterest;
  double get balance => totalAmount - capitalPaid - interestPaid;
  double get pendingCapital => capital - capitalPaid;
  double get pendingInterest => calculatedInterest - interestPaid;

  bool get isFullyPaid => balance <= 0;

  int get periodDays => type == LoanType.weekly ? 7 : 30;

  bool get hasLateFee => lateFeeRate > 0;

  int daysOverdue({DateTime? now}) {
    if (nextPaymentDate == null || isFullyPaid) return 0;
    final current = now ?? DateTime.now();
    final diff = current.difference(nextPaymentDate!).inDays - lateFeeGraceDays;
    return diff > 0 ? diff : 0;
  }

  int periodsLate({DateTime? now}) {
    final days = daysOverdue(now: now);
    if (days <= 0) return 0;
    return (days / periodDays).ceil();
  }

  double lateFee({DateTime? now}) {
    if (!hasLateFee || isFullyPaid) return 0;
    final periods = periodsLate(now: now);
    if (periods <= 0) return 0;
    final base = pendingCapital > 0 ? pendingCapital : 0.0;
    return base * (lateFeeRate / 100) * periods;
  }

  double get balanceWithLateFee => balance + lateFee();

  int get elapsedPeriods {
    final now = DateTime.now();
    final diff = now.difference(loanDate);
    if (type == LoanType.weekly) {
      return (diff.inDays / 7).floor();
    } else {
      final months = (now.year - loanDate.year) * 12 + (now.month - loanDate.month);
      return months < 0 ? 0 : months;
    }
  }

  double get accruedInterest {
    if (!cumulativeInterest || isFullyPaid) return 0;
    final periods = elapsedPeriods;
    if (periods <= 1) return calculatedInterest;
    double accrued = calculatedInterest;
    double base = capital;
    for (int i = 1; i < periods; i++) {
      accrued += base * (interestRate / 100);
    }
    return accrued - interestPaid;
  }

  double get totalWithAccrued => totalAmount + accruedInterest;

  Loan copyWith({
    int? id,
    int? clientId,
    double? capital,
    double? interestRate,
    DateTime? loanDate,
    LoanType? type,
    LoanStatus? status,
    double? capitalPaid,
    double? interestPaid,
    bool? cumulativeInterest,
    double? lateFeeRate,
    int? lateFeeGraceDays,
    DateTime? nextPaymentDate,
    String? notes,
  }) {
    return Loan(
      id: id ?? this.id,
      clientId: clientId ?? this.clientId,
      capital: capital ?? this.capital,
      interestRate: interestRate ?? this.interestRate,
      loanDate: loanDate ?? this.loanDate,
      type: type ?? this.type,
      status: status ?? this.status,
      capitalPaid: capitalPaid ?? this.capitalPaid,
      interestPaid: interestPaid ?? this.interestPaid,
      cumulativeInterest: cumulativeInterest ?? this.cumulativeInterest,
      lateFeeRate: lateFeeRate ?? this.lateFeeRate,
      lateFeeGraceDays: lateFeeGraceDays ?? this.lateFeeGraceDays,
      nextPaymentDate: nextPaymentDate ?? this.nextPaymentDate,
      notes: notes ?? this.notes,
    );
  }
}
