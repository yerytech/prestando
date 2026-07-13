import 'dart:convert';

class QrUtils {
  QrUtils._();

  static String generateReceiptQrData({
    required String receiptNumber,
    required String clientName,
    required String clientId,
    required double amount,
    required DateTime date,
    String? businessName,
  }) {
    final data = {
      'type': 'receipt',
      'receipt': receiptNumber,
      'client': clientName,
      'id': clientId,
      'amount': amount.toStringAsFixed(2),
      'date': date.toIso8601String(),
      if (businessName != null) 'business': businessName,
    };
    return jsonEncode(data);
  }

  static String generateLoanQrData({
    required String loanId,
    required double amount,
    required DateTime date,
  }) {
    final data = {
      'type': 'loan',
      'id': loanId,
      'amount': amount.toStringAsFixed(2),
      'date': date.toIso8601String(),
    };
    return jsonEncode(data);
  }
}
