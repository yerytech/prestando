import 'dart:io';
import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../domain/entities/receipt.dart';
import '../utils/date_utils.dart';
import '../utils/number_utils.dart';

enum ReceiptPaperSize {
  mm58('58 mm', 58),
  mm80('80 mm', 80),
  a4('A4 / Carta', null);

  const ReceiptPaperSize(this.label, this.widthMm);

  final String label;
  final double? widthMm;

  static ReceiptPaperSize fromName(String? name) {
    return ReceiptPaperSize.values.firstWhere(
      (size) => size.name == name,
      orElse: () => ReceiptPaperSize.mm80,
    );
  }

  PdfPageFormat get pageFormat {
    switch (this) {
      case ReceiptPaperSize.mm58:
        return PdfPageFormat(
          58 * PdfPageFormat.mm,
          double.infinity,
          marginAll: 6,
        );
      case ReceiptPaperSize.mm80:
        return PdfPageFormat.roll80;
      case ReceiptPaperSize.a4:
        return PdfPageFormat.a4;
    }
  }
}

class PdfGenerationService {
  static const _primary = PdfColor.fromInt(0xFF1565C0);
  static const _orange = PdfColor.fromInt(0xFFF57C00);
  static const _blue = PdfColor.fromInt(0xFF1976D2);
  static const _green = PdfColor.fromInt(0xFF388E3C);
  static const _red = PdfColor.fromInt(0xFFD32F2F);
  static const _grey = PdfColor.fromInt(0xFF757575);
  static const _lightGrey = PdfColor.fromInt(0xFFBBBBBB);
  static const _outline = PdfColor.fromInt(0xFF79747E);

  static const double _baseWidth = 80 * PdfPageFormat.mm;
  static const double _maxCardWidth = 100 * PdfPageFormat.mm;
  static const double _pageMargin = 6;

  Future<Uint8List> generateReceiptPdf(
    Receipt receipt, {
    String? logoPath,
    String? address,
    String? phone,
    String? email,
    String? rnc,
    ReceiptPaperSize paperSize = ReceiptPaperSize.mm80,
  }) async {
    final pdf = pw.Document();
    final r = receipt;
    final format = paperSize.pageFormat;

    final availableWidth = format.width.isFinite
        ? format.width - _pageMargin * 2
        : _baseWidth;
    final cardWidth =
        availableWidth < _maxCardWidth ? availableWidth : _maxCardWidth;
    final s = (cardWidth / _baseWidth).clamp(0.7, 1.25);

    pdf.addPage(
      pw.Page(
        pageFormat: format,
        margin: const pw.EdgeInsets.all(_pageMargin),
        build: (context) => pw.Center(
          child: pw.SizedBox(
            width: cardWidth,
            child: pw.Container(
              decoration: pw.BoxDecoration(
                color: PdfColors.white,
                border: pw.Border.all(color: _outline, width: 0.6),
                borderRadius: pw.BorderRadius.all(pw.Radius.circular(10 * s)),
              ),
              padding: pw.EdgeInsets.symmetric(
                horizontal: 14 * s,
                vertical: 16 * s,
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                children: [
                  _buildHeader(
                    r,
                    s,
                    logoPath: logoPath,
                    address: address,
                    phone: phone,
                    rnc: rnc,
                  ),
                  _buildDivider(s),
                  _buildClientInfo(r, s),
                  _buildDivider(s),
                  _buildAmountSection(r, s),
                  _buildDivider(s),
                  _buildBreakdown(r, s),
                  _buildDivider(s),
                  _buildBalances(r, s),
                  if (r.isFullyPaid) ...[
                    _buildDivider(s),
                    _buildPaidBadge(s),
                  ] else if (r.nextPaymentDate != null) ...[
                    _buildDivider(s),
                    _buildNextPayment(r, s),
                  ],
                  if (r.qrData != null) ...[
                    _buildDivider(s),
                    _buildQrSection(r, s),
                  ],
                  _buildDivider(s),
                  _buildSignatureArea(s),
                  _buildDivider(s),
                  _buildFooter(s),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    return pdf.save();
  }

  pw.Widget _buildHeader(
    Receipt r,
    double s, {
    String? logoPath,
    String? address,
    String? phone,
    String? rnc,
  }) {
    return pw.Column(
      children: [
        if (logoPath != null) ...[
          _buildLogo(logoPath, s),
          pw.SizedBox(height: 6 * s),
        ],
        pw.Text(
          r.businessName,
          style: pw.TextStyle(
            fontSize: 17 * s,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.black,
          ),
          textAlign: pw.TextAlign.center,
        ),
        if (address != null && address.isNotEmpty) ...[
          pw.SizedBox(height: 2 * s),
          pw.Text(
            address,
            style: pw.TextStyle(fontSize: 8 * s, color: _grey),
            textAlign: pw.TextAlign.center,
          ),
        ],
        if ((phone != null && phone.isNotEmpty) ||
            (rnc != null && rnc.isNotEmpty)) ...[
          pw.SizedBox(height: 2 * s),
          pw.Text(
            [
              if (phone != null && phone.isNotEmpty) phone,
              if (rnc != null && rnc.isNotEmpty) 'RNC: $rnc',
            ].join(' | '),
            style: pw.TextStyle(fontSize: 8 * s, color: _grey),
            textAlign: pw.TextAlign.center,
          ),
        ],
        pw.SizedBox(height: 8 * s),
        pw.Text(
          'RECIBO DE PAGO',
          style: pw.TextStyle(
            fontSize: 13 * s,
            fontWeight: pw.FontWeight.bold,
            color: _primary,
          ),
          textAlign: pw.TextAlign.center,
        ),
        pw.SizedBox(height: 4 * s),
        pw.Text(
          'No. ${r.receiptNumber}',
          style: pw.TextStyle(fontSize: 10 * s),
          textAlign: pw.TextAlign.center,
        ),
        pw.SizedBox(height: 2 * s),
        pw.Text(
          'Préstamo #${r.loanId}',
          style: pw.TextStyle(fontSize: 9 * s),
          textAlign: pw.TextAlign.center,
        ),
        pw.SizedBox(height: 2 * s),
        pw.Text(
          AppDateUtils.formatDateTime(r.dateTime),
          style: pw.TextStyle(fontSize: 8 * s, color: _grey),
          textAlign: pw.TextAlign.center,
        ),
      ],
    );
  }

  pw.Widget _buildLogo(String logoPath, double s) {
    try {
      final file = File(logoPath);
      if (!file.existsSync()) return pw.SizedBox.shrink();

      final bytes = file.readAsBytesSync();
      return pw.Center(
        child: pw.Image(
          pw.MemoryImage(bytes),
          width: 60 * s,
          height: 60 * s,
          fit: pw.BoxFit.contain,
        ),
      );
    } catch (_) {
      return pw.SizedBox.shrink();
    }
  }

  pw.Widget _buildDivider(double s) {
    return pw.Padding(
      padding: pw.EdgeInsets.symmetric(vertical: 6 * s),
      child: pw.Container(height: 0.6, color: _lightGrey),
    );
  }

  pw.Widget _sectionTitle(String text, double s) {
    return pw.Text(
      text,
      style: pw.TextStyle(
        fontSize: 8 * s,
        fontWeight: pw.FontWeight.bold,
        color: _primary,
      ),
    );
  }

  pw.Widget _buildClientInfo(Receipt r, double s) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        _sectionTitle('DATOS DEL CLIENTE', s),
        pw.SizedBox(height: 6 * s),
        _infoRow('Cliente:', r.clientName, s),
        _infoRow('Cédula/ID:', r.clientIdNumber, s),
        if (r.clientPhone.isNotEmpty)
          _infoRow('Teléfono:', r.clientPhone, s),
      ],
    );
  }

  pw.Widget _buildAmountSection(Receipt r, double s) {
    return pw.Column(
      children: [
        pw.Text(
          'Monto Pagado',
          style: pw.TextStyle(fontSize: 8 * s, color: _grey),
          textAlign: pw.TextAlign.center,
        ),
        pw.SizedBox(height: 4 * s),
        pw.Text(
          NumberUtils.formatCurrency(r.amountPaid),
          style: pw.TextStyle(
            fontSize: 24 * s,
            fontWeight: pw.FontWeight.bold,
            color: _primary,
          ),
          textAlign: pw.TextAlign.center,
        ),
        pw.SizedBox(height: 6 * s),
        _infoRow('Método de pago:', r.paymentMethod, s),
      ],
    );
  }

  pw.Widget _buildBreakdown(Receipt r, double s) {
    final capitalAmount = r.amountPaid - r.interestAmount - r.lateFeeAmount;
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        _sectionTitle('DETALLE DEL PAGO', s),
        pw.SizedBox(height: 6 * s),
        if (r.lateFeeAmount > 0)
          _infoRow('Aplicado a Mora:',
              NumberUtils.formatCurrency(r.lateFeeAmount), s,
              valueColor: _red),
        _infoRow('Aplicado a Interés:',
            NumberUtils.formatCurrency(r.interestAmount), s,
            valueColor: _orange),
        _infoRow('Aplicado a Capital:',
            NumberUtils.formatCurrency(capitalAmount), s,
            valueColor: _blue),
      ],
    );
  }

  pw.Widget _buildBalances(Receipt r, double s) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        _sectionTitle('BALANCE', s),
        pw.SizedBox(height: 6 * s),
        _infoRow('Saldo Anterior:',
            NumberUtils.formatCurrency(r.previousBalance), s),
        _infoRow('Saldo Actual:',
            NumberUtils.formatCurrency(r.currentBalance), s),
        _infoRow('Capital Restante:',
            NumberUtils.formatCurrency(r.remainingCapital), s),
      ],
    );
  }

  pw.Widget _buildPaidBadge(double s) {
    return pw.Container(
      width: double.infinity,
      padding: pw.EdgeInsets.symmetric(vertical: 12 * s),
      decoration: pw.BoxDecoration(
        color: PdfColor.fromInt(0xFFE8F5E9),
        border: pw.Border.all(color: _green.withAlpha(0.5)),
        borderRadius: pw.BorderRadius.all(pw.Radius.circular(10 * s)),
      ),
      child: pw.Column(
        children: [
          pw.Text(
            'PRÉSTAMO SALDADO',
            style: pw.TextStyle(
              fontSize: 12 * s,
              fontWeight: pw.FontWeight.bold,
              color: _green,
            ),
            textAlign: pw.TextAlign.center,
          ),
          pw.SizedBox(height: 3 * s),
          pw.Text(
            'Este préstamo ha sido pagado en su totalidad',
            style: pw.TextStyle(fontSize: 7 * s, color: _green),
            textAlign: pw.TextAlign.center,
          ),
        ],
      ),
    );
  }

  pw.Widget _buildNextPayment(Receipt r, double s) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'PRÓXIMO PAGO',
          style: pw.TextStyle(
            fontSize: 8 * s,
            fontWeight: pw.FontWeight.bold,
            color: _orange,
          ),
        ),
        pw.SizedBox(height: 6 * s),
        _infoRow('Fecha:', AppDateUtils.formatDate(r.nextPaymentDate!), s,
            valueColor: _orange),
        _infoRow('Pendiente:', NumberUtils.formatCurrency(r.currentBalance), s,
            valueColor: _red),
      ],
    );
  }

  pw.Widget _buildQrSection(Receipt r, double s) {
    final qrSize = 90 * s;
    return pw.Column(
      children: [
        pw.Text(
          'Codigo QR',
          style: pw.TextStyle(fontSize: 8 * s, color: _grey),
          textAlign: pw.TextAlign.center,
        ),
        pw.SizedBox(height: 8 * s),
        pw.Center(
          child: pw.Container(
            padding: pw.EdgeInsets.all(8 * s),
            decoration: pw.BoxDecoration(
              color: PdfColors.white,
              border: pw.Border.all(color: _lightGrey, width: 0.5),
              borderRadius: pw.BorderRadius.all(pw.Radius.circular(8 * s)),
            ),
            child: pw.BarcodeWidget(
              barcode: pw.Barcode.qrCode(),
              data: r.qrData!,
              width: qrSize,
              height: qrSize,
              drawText: false,
            ),
          ),
        ),
      ],
    );
  }

  pw.Widget _buildSignatureArea(double s) {
    return pw.Column(
      children: [
        pw.SizedBox(height: 4 * s),
        pw.Text(
          'Firma del Cliente: ______________________________',
          style: pw.TextStyle(fontSize: 8 * s, color: _grey),
        ),
      ],
    );
  }

  pw.Widget _buildFooter(double s) {
    return pw.Column(
      children: [
        pw.SizedBox(height: 4 * s),
        pw.Text(
          '¡Gracias por su pago!',
          style: pw.TextStyle(fontSize: 9 * s, color: _grey),
          textAlign: pw.TextAlign.center,
        ),
        pw.SizedBox(height: 2 * s),
        pw.Text(
          'Este documento es un comprobante de pago oficial.',
          style: pw.TextStyle(fontSize: 6 * s, color: _lightGrey),
          textAlign: pw.TextAlign.center,
        ),
        pw.SizedBox(height: 4 * s),
      ],
    );
  }

  pw.Widget _infoRow(
    String label,
    String value,
    double s, {
    PdfColor? valueColor,
  }) {
    return pw.Padding(
      padding: pw.EdgeInsets.symmetric(vertical: 1.5 * s),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label, style: pw.TextStyle(fontSize: 8 * s)),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: 8 * s,
              fontWeight: pw.FontWeight.bold,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }
}
