class Receipt {
  final int? id;
  final String receiptNumber;
  final int paymentId;
  final int loanId;
  final int clientId;
  final String businessName;
  final String clientName;
  final String clientIdNumber;
  final String clientPhone;
  final String paymentMethod;
  final double amountPaid;
  final double previousBalance;
  final double currentBalance;
  final double remainingCapital;
  final double interestAmount;
  final double lateFeeAmount;
  final DateTime dateTime;
  final DateTime? nextPaymentDate;
  final bool isFullyPaid;
  final String? signature;
  final String? qrData;

  const Receipt({
    this.id,
    required this.receiptNumber,
    required this.paymentId,
    required this.loanId,
    required this.clientId,
    required this.businessName,
    required this.clientName,
    required this.clientIdNumber,
    this.clientPhone = '',
    this.paymentMethod = 'Efectivo',
    required this.amountPaid,
    required this.previousBalance,
    required this.currentBalance,
    required this.remainingCapital,
    required this.interestAmount,
    this.lateFeeAmount = 0,
    required this.dateTime,
    this.nextPaymentDate,
    this.isFullyPaid = false,
    this.signature,
    this.qrData,
  });

  Receipt copyWith({
    int? id,
    String? receiptNumber,
    int? paymentId,
    int? loanId,
    int? clientId,
    String? businessName,
    String? clientName,
    String? clientIdNumber,
    String? clientPhone,
    String? paymentMethod,
    double? amountPaid,
    double? previousBalance,
    double? currentBalance,
    double? remainingCapital,
    double? interestAmount,
    double? lateFeeAmount,
    DateTime? dateTime,
    DateTime? nextPaymentDate,
    bool? isFullyPaid,
    String? signature,
    String? qrData,
  }) {
    return Receipt(
      id: id ?? this.id,
      receiptNumber: receiptNumber ?? this.receiptNumber,
      paymentId: paymentId ?? this.paymentId,
      loanId: loanId ?? this.loanId,
      clientId: clientId ?? this.clientId,
      businessName: businessName ?? this.businessName,
      clientName: clientName ?? this.clientName,
      clientIdNumber: clientIdNumber ?? this.clientIdNumber,
      clientPhone: clientPhone ?? this.clientPhone,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      amountPaid: amountPaid ?? this.amountPaid,
      previousBalance: previousBalance ?? this.previousBalance,
      currentBalance: currentBalance ?? this.currentBalance,
      remainingCapital: remainingCapital ?? this.remainingCapital,
      interestAmount: interestAmount ?? this.interestAmount,
      lateFeeAmount: lateFeeAmount ?? this.lateFeeAmount,
      dateTime: dateTime ?? this.dateTime,
      nextPaymentDate: nextPaymentDate ?? this.nextPaymentDate,
      isFullyPaid: isFullyPaid ?? this.isFullyPaid,
      signature: signature ?? this.signature,
      qrData: qrData ?? this.qrData,
    );
  }
}
