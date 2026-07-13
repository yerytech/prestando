import 'dart:convert';

import '../../domain/entities/client.dart';
import '../../domain/entities/loan.dart';
import '../../domain/entities/payment.dart';
import '../../domain/entities/receipt.dart';
import '../constants/app_constants.dart';

class ReceiptGeneratorService {
  Receipt buildReceipt({
    required Payment payment,
    required Loan loan,
    required Client client,
    required String paymentMethod,
  }) {
    final prevCapitalPaid = loan.capitalPaid - payment.capitalAmount;
    final prevInterestPaid = loan.interestPaid - payment.interestAmount;
    final previousBalance = loan.totalAmount - prevCapitalPaid - prevInterestPaid;
    final newBalance = loan.totalAmount - loan.capitalPaid - loan.interestPaid;
    final isFullyPaid = newBalance <= 0;

    return Receipt(
      receiptNumber: _generateReceiptNumber(),
      paymentId: payment.id!,
      loanId: payment.loanId,
      clientId: client.id!,
      businessName: AppConstants.companyName,
      clientName: client.nombreCompleto,
      clientIdNumber: client.cedula,
      clientPhone: client.telefono,
      paymentMethod: paymentMethod,
      amountPaid: payment.amount,
      previousBalance: previousBalance,
      currentBalance: newBalance < 0 ? 0 : newBalance,
      remainingCapital: loan.capital - loan.capitalPaid,
      interestAmount: payment.interestAmount,
      dateTime: DateTime.now(),
      nextPaymentDate: isFullyPaid ? null : loan.nextPaymentDate,
      isFullyPaid: isFullyPaid,
      qrData: _generateQrData(
        receiptNumber: _generateReceiptNumber(),
        clientName: client.nombreCompleto,
        clientId: client.cedula,
        amount: payment.amount,
        date: DateTime.now(),
      ),
    );
  }

  String _generateReceiptNumber() {
    final now = DateTime.now();
    final timestamp = now.millisecondsSinceEpoch.toString().substring(5);
    return 'RCP-$timestamp';
  }

  String _generateQrData({
    required String receiptNumber,
    required String clientName,
    required String clientId,
    required double amount,
    required DateTime date,
  }) {
    final data = {
      'type': 'receipt',
      'receipt': receiptNumber,
      'client': clientName,
      'id': clientId,
      'amount': amount.toStringAsFixed(2),
      'date': date.toIso8601String(),
      'business': AppConstants.companyName,
    };
    return jsonEncode(data);
  }
}
