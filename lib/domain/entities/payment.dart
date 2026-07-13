enum PaymentType { capital, interest, partial }

class Payment {
  final int? id;
  final int loanId;
  final double amount;
  final double capitalAmount;
  final double interestAmount;
  final DateTime paymentDate;
  final String? receiptNumber;
  final PaymentType type;
  final String? notes;

  const Payment({
    this.id,
    required this.loanId,
    required this.amount,
    this.capitalAmount = 0.0,
    this.interestAmount = 0.0,
    required this.paymentDate,
    this.receiptNumber,
    this.type = PaymentType.partial,
    this.notes,
  });

  Payment copyWith({
    int? id,
    int? loanId,
    double? amount,
    double? capitalAmount,
    double? interestAmount,
    DateTime? paymentDate,
    String? receiptNumber,
    PaymentType? type,
    String? notes,
  }) {
    return Payment(
      id: id ?? this.id,
      loanId: loanId ?? this.loanId,
      amount: amount ?? this.amount,
      capitalAmount: capitalAmount ?? this.capitalAmount,
      interestAmount: interestAmount ?? this.interestAmount,
      paymentDate: paymentDate ?? this.paymentDate,
      receiptNumber: receiptNumber ?? this.receiptNumber,
      type: type ?? this.type,
      notes: notes ?? this.notes,
    );
  }
}
