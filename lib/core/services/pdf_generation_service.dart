import 'dart:io';
import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../domain/entities/receipt.dart';
import '../utils/date_utils.dart';
import '../utils/number_utils.dart';

class PdfGenerationService {
  Future<Uint8List> generateReceiptPdf(
    Receipt receipt, {
    String? logoPath,
    String? address,
    String? phone,
    String? email,
    String? rnc,
  }) async {
    final pdf = pw.Document();
    final r = receipt;

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.roll80,
        margin: const pw.EdgeInsets.all(8),
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            _buildHeader(r, logoPath: logoPath, address: address, phone: phone, rnc: rnc),
            _buildDivider(),
            _buildClientInfo(r),
            _buildDivider(),
            _buildPaymentInfo(r),
            _buildDivider(),
            _buildBreakdown(r),
            _buildDivider(),
            _buildBalances(r),
            if (r.isFullyPaid) ...[
              _buildDivider(),
              _buildPaidBadge(),
            ] else if (r.nextPaymentDate != null) ...[
              _buildDivider(),
              _buildNextPayment(r),
            ],
            _buildDivider(),
            _buildSignatureArea(),
            _buildDivider(),
            _buildFooter(),
          ],
        ),
      ),
    );

    return pdf.save();
  }

  pw.Widget _buildHeader(Receipt r, {String? logoPath, String? address, String? phone, String? rnc}) {
    return pw.Column(
      children: [
        pw.SizedBox(height: 4),
        if (logoPath != null) ...[
          _buildLogo(logoPath),
          pw.SizedBox(height: 4),
        ],
        pw.Text(
          r.businessName,
          style: const pw.TextStyle(
            fontSize: 16,
            fontWeight: pw.FontWeight.bold,
          ),
          textAlign: pw.TextAlign.center,
        ),
        if (address != null && address.isNotEmpty) ...[
          pw.SizedBox(height: 1),
          pw.Text(
            address,
            style: pw.TextStyle(fontSize: 7, color: PdfColors.grey600),
            textAlign: pw.TextAlign.center,
          ),
        ],
        if (phone != null && phone.isNotEmpty) ...[
          pw.SizedBox(height: 1),
          pw.Text(
            phone,
            style: pw.TextStyle(fontSize: 7, color: PdfColors.grey600),
            textAlign: pw.TextAlign.center,
          ),
        ],
        if (rnc != null && rnc.isNotEmpty) ...[
          pw.SizedBox(height: 1),
          pw.Text(
            'RNC: $rnc',
            style: pw.TextStyle(fontSize: 7, color: PdfColors.grey600),
            textAlign: pw.TextAlign.center,
          ),
        ],
        pw.SizedBox(height: 2),
        pw.Text(
          'RECIBO DE PAGO',
          style: pw.TextStyle(
            fontSize: 12,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.blue700,
          ),
          textAlign: pw.TextAlign.center,
        ),
        pw.SizedBox(height: 4),
        pw.Text(
          'No. ${r.receiptNumber}',
          style: const pw.TextStyle(fontSize: 9),
          textAlign: pw.TextAlign.center,
        ),
        pw.SizedBox(height: 2),
        pw.Text(
          AppDateUtils.formatDateTime(r.dateTime),
          style: pw.TextStyle(
            fontSize: 8,
            color: PdfColors.grey600,
          ),
          textAlign: pw.TextAlign.center,
        ),
        pw.SizedBox(height: 2),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.center,
          children: [
            pw.Text(
              'Préstamo #${r.loanId}',
              style: const pw.TextStyle(fontSize: 9),
            ),
          ],
        ),
      ],
    );
  }

  pw.Widget _buildLogo(String logoPath) {
    try {
      final file = File(logoPath);
      if (!file.existsSync()) return pw.SizedBox.shrink();

      final bytes = file.readAsBytesSync();
      return pw.Center(
        child: pw.Image(
          pw.MemoryImage(bytes),
          width: 60,
          height: 60,
          fit: pw.BoxFit.contain,
        ),
      );
    } catch (_) {
      return pw.SizedBox.shrink();
    }
  }

  pw.Widget _buildDivider() {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 3),
      child: pw.Divider(thickness: 0.5, color: PdfColors.grey400),
    );
  }

  pw.Widget _buildClientInfo(Receipt r) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'DATOS DEL CLIENTE',
          style: pw.TextStyle(
            fontSize: 8,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.blue700,
          ),
        ),
        pw.SizedBox(height: 2),
        _infoRow('Cliente:', r.clientName),
        _infoRow('Cédula:', r.clientIdNumber),
        if (r.clientPhone.isNotEmpty)
          _infoRow('Teléfono:', r.clientPhone),
      ],
    );
  }

  pw.Widget _buildPaymentInfo(Receipt r) {
    return pw.Column(
      children: [
        pw.Text(
          'MONTO PAGADO',
          style: pw.TextStyle(
            fontSize: 8,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.blue700,
          ),
          textAlign: pw.TextAlign.center,
        ),
        pw.SizedBox(height: 4),
        pw.Text(
          NumberUtils.formatCurrency(r.amountPaid),
          style: pw.TextStyle(
            fontSize: 20,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.blue700,
          ),
          textAlign: pw.TextAlign.center,
        ),
        pw.SizedBox(height: 4),
        _infoRow('Método de pago:', r.paymentMethod),
      ],
    );
  }

  pw.Widget _buildBreakdown(Receipt r) {
    final capitalAmount = r.amountPaid - r.interestAmount;
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'DETALLE DEL PAGO',
          style: pw.TextStyle(
            fontSize: 8,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.blue700,
          ),
        ),
        pw.SizedBox(height: 2),
        _infoRow('Aplicado a Interés:', NumberUtils.formatCurrency(r.interestAmount)),
        _infoRow('Aplicado a Capital:', NumberUtils.formatCurrency(capitalAmount)),
      ],
    );
  }

  pw.Widget _buildBalances(Receipt r) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'BALANCE',
          style: pw.TextStyle(
            fontSize: 8,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.blue700,
          ),
        ),
        pw.SizedBox(height: 2),
        _infoRow('Saldo Anterior:', NumberUtils.formatCurrency(r.previousBalance)),
        _infoRow('Saldo Actual:', NumberUtils.formatCurrency(r.currentBalance)),
        _infoRow('Capital Restante:', NumberUtils.formatCurrency(r.remainingCapital)),
      ],
    );
  }

  pw.Widget _buildPaidBadge() {
    return pw.Container(
      padding: const pw.EdgeInsets.all(6),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.green700),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
      ),
      child: pw.Column(
        children: [
          pw.Text(
            '✓ PRÉSTAMO SALDADO',
            style: pw.TextStyle(
              fontSize: 11,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.green700,
            ),
            textAlign: pw.TextAlign.center,
          ),
          pw.SizedBox(height: 2),
          pw.Text(
            'Este préstamo ha sido pagado en su totalidad',
            style: pw.TextStyle(fontSize: 7, color: PdfColors.green700),
            textAlign: pw.TextAlign.center,
          ),
        ],
      ),
    );
  }

  pw.Widget _buildNextPayment(Receipt r) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'PRÓXIMO PAGO',
          style: pw.TextStyle(
            fontSize: 8,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.orange700,
          ),
        ),
        pw.SizedBox(height: 2),
        _infoRow('Fecha:', AppDateUtils.formatDate(r.nextPaymentDate!)),
        _infoRow('Pendiente:', NumberUtils.formatCurrency(r.currentBalance)),
      ],
    );
  }

  pw.Widget _buildSignatureArea() {
    return pw.Column(
      children: [
        pw.SizedBox(height: 4),
        pw.Text(
          'Firma del Cliente: ______________________________',
          style: pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
        ),
      ],
    );
  }

  pw.Widget _buildFooter() {
    return pw.Column(
      children: [
        pw.SizedBox(height: 4),
        pw.Text(
          '¡Gracias por su pago!',
          style: pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
          textAlign: pw.TextAlign.center,
        ),
        pw.SizedBox(height: 2),
        pw.Text(
          'Este documento es un comprobante de pago oficial.',
          style: pw.TextStyle(fontSize: 6, color: PdfColors.grey400),
          textAlign: pw.TextAlign.center,
        ),
        pw.SizedBox(height: 4),
      ],
    );
  }

  pw.Widget _infoRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 1),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label, style: const pw.TextStyle(fontSize: 8)),
          pw.Text(
            value,
            style: const pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold),
          ),
        ],
      ),
    );
  }
}
