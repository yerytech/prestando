import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';

import 'package:prestando/core/utils/date_utils.dart';
import 'package:prestando/core/utils/number_utils.dart';
import 'package:prestando/domain/entities/receipt.dart';

class ReceiptScreen extends ConsumerWidget {
  final Receipt receipt;

  const ReceiptScreen({super.key, required this.receipt});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final r = receipt;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Recibo'),
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: () => _generateAndSharePdf(context),
            tooltip: 'Compartir PDF',
          ),
          IconButton(
            icon: const Icon(Icons.print),
            onPressed: () => _printReceipt(context),
            tooltip: 'Imprimir',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _buildReceiptCard(theme, r),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _printReceipt(context),
                    icon: const Icon(Icons.print, size: 18),
                    label: const Text('Imprimir'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => _generateAndSharePdf(context),
                    icon: const Icon(Icons.picture_as_pdf, size: 18),
                    label: const Text('Compartir PDF'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _shareWhatsApp(context, r),
                icon: const Icon(Icons.chat, size: 18),
                label: const Text('Enviar por WhatsApp'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReceiptCard(ThemeData theme, Receipt r) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: theme.colorScheme.outlineVariant,
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildHeader(theme, r),
          _buildDivider(theme),
          _buildClientInfo(theme, r),
          _buildDivider(theme),
          _buildAmountSection(theme, r),
          _buildDivider(theme),
          _buildBreakdown(theme, r),
          _buildDivider(theme),
          _buildBalances(theme, r),
          if (r.isFullyPaid) ...[
            _buildDivider(theme),
            _buildPaidBadge(theme),
          ] else if (r.nextPaymentDate != null) ...[
            _buildDivider(theme),
            _buildNextPayment(theme, r),
          ],
          if (r.qrData != null) ...[
            _buildDivider(theme),
            _buildQrSection(theme, r),
          ],
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildHeader(ThemeData theme, Receipt r) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
      child: Column(
        children: [
          Icon(
            Icons.account_balance_rounded,
            size: 40,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(height: 8),
          Text(
            r.businessName,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            'RECIBO DE PAGO',
            style: theme.textTheme.titleSmall?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.w600,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'No. ${r.receiptNumber}',
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            AppDateUtils.formatDateTime(r.dateTime),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildClientInfo(ThemeData theme, Receipt r) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _labelValueRow(theme, 'Cliente:', r.clientName),
          const SizedBox(height: 4),
          _labelValueRow(theme, 'Cedula/ID:', r.clientIdNumber),
        ],
      ),
    );
  }

  Widget _buildAmountSection(ThemeData theme, Receipt r) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Column(
        children: [
          Text(
            'Monto Pagado',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            NumberUtils.formatCurrency(r.amountPaid),
            style: theme.textTheme.displaySmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.primary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBreakdown(ThemeData theme, Receipt r) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Desglose',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(height: 8),
          _labelValueRow(
            theme,
            'Aplicado a Interes:',
            NumberUtils.formatCurrency(r.interestAmount),
            valueColor: Colors.orange,
          ),
          const SizedBox(height: 4),
          _labelValueRow(
            theme,
            'Aplicado a Capital:',
            NumberUtils.formatCurrency(r.amountPaid - r.interestAmount),
            valueColor: Colors.blue,
          ),
        ],
      ),
    );
  }

  Widget _buildBalances(ThemeData theme, Receipt r) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Balance',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(height: 8),
          _labelValueRow(theme, 'Balance Anterior:', NumberUtils.formatCurrency(r.previousBalance)),
          const SizedBox(height: 4),
          _labelValueRow(theme, 'Balance Actual:', NumberUtils.formatCurrency(r.currentBalance),
              valueColor: r.currentBalance > 0 ? Colors.orange : Colors.green),
          const SizedBox(height: 4),
          _labelValueRow(
            theme,
            'Capital Restante:',
            NumberUtils.formatCurrency(r.remainingCapital),
          ),
        ],
      ),
    );
  }

  Widget _buildPaidBadge(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: Colors.green.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.green.withValues(alpha: 0.3)),
        ),
        child: Column(
          children: [
            Icon(Icons.check_circle, color: Colors.green, size: 40),
            const SizedBox(height: 8),
            Text(
              'PRESTAMO SALDADO',
              style: theme.textTheme.titleMedium?.copyWith(
                color: Colors.green,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Este prestamo ha sido pagado en su totalidad',
              style: theme.textTheme.bodySmall?.copyWith(
                color: Colors.green.withValues(alpha: 0.8),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNextPayment(ThemeData theme, Receipt r) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Proximo Pago',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(height: 8),
          _labelValueRow(
            theme,
            'Fecha:',
            AppDateUtils.formatDate(r.nextPaymentDate!),
            valueColor: Colors.orange,
          ),
          const SizedBox(height: 4),
          _labelValueRow(
            theme,
            'Pendiente:',
            NumberUtils.formatCurrency(r.currentBalance),
            valueColor: Colors.red,
          ),
        ],
      ),
    );
  }

  Widget _buildQrSection(ThemeData theme, Receipt r) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Column(
        children: [
          Text(
            'Codigo QR',
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
            ),
            child: QrImageView(
              data: r.qrData!,
              version: QrVersions.auto,
              size: 100,
              backgroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDivider(ThemeData theme) {
    return Divider(
      height: 1,
      thickness: 1,
      indent: 20,
      endIndent: 20,
      color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
    );
  }

  Widget _labelValueRow(
    ThemeData theme,
    String label,
    String value, {
    Color? valueColor,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
          ),
        ),
        Text(
          value,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: valueColor,
          ),
        ),
      ],
    );
  }

  Future<void> _printReceipt(BuildContext context) async {
    try {
      final pdfBytes = await _generatePdf();
      await Printing.layoutPdf(
        onLayout: (_) => pdfBytes,
        format: PdfPageFormat.roll80,
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al imprimir: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _generateAndSharePdf(BuildContext context) async {
    try {
      final pdfBytes = await _generatePdf();
      final dir = await getTemporaryDirectory();
      final file = File(
        '${dir.path}/recibo_${receipt.receiptNumber.replaceAll('/', '_')}.pdf',
      );
      await file.writeAsBytes(pdfBytes);
      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'Recibo de Pago - ${receipt.clientName}',
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al compartir: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _shareWhatsApp(BuildContext context, Receipt r) {
    final message = _whatsappMessage(r);
    Share.share(
      message,
      subject: 'Recibo de Pago - ${r.clientName}',
    );
  }

  String _whatsappMessage(Receipt r) {
    final buffer = StringBuffer();
    buffer.writeln('*${r.businessName}*');
    buffer.writeln('*RECIBO DE PAGO*');
    buffer.writeln('No. ${r.receiptNumber}');
    buffer.writeln('Fecha: ${AppDateUtils.formatDateTime(r.dateTime)}');
    buffer.writeln('');
    buffer.writeln('*Cliente:* ${r.clientName}');
    buffer.writeln('*Cedula/ID:* ${r.clientIdNumber}');
    buffer.writeln('');
    buffer.writeln('*Monto Pagado:* ${NumberUtils.formatCurrency(r.amountPaid)}');
    buffer.writeln('  - Interes: ${NumberUtils.formatCurrency(r.interestAmount)}');
    buffer.writeln('  - Capital: ${NumberUtils.formatCurrency(r.amountPaid - r.interestAmount)}');
    buffer.writeln('');
    buffer.writeln('*Balance Anterior:* ${NumberUtils.formatCurrency(r.previousBalance)}');
    buffer.writeln('*Balance Actual:* ${NumberUtils.formatCurrency(r.currentBalance)}');
    buffer.writeln('*Capital Restante:* ${NumberUtils.formatCurrency(r.remainingCapital)}');
    if (r.isFullyPaid) {
      buffer.writeln('');
      buffer.writeln('*¡PRESTAMO SALDADO!*');
    } else if (r.nextPaymentDate != null) {
      buffer.writeln('');
      buffer.writeln('*Proximo Pago:* ${AppDateUtils.formatDate(r.nextPaymentDate!)}');
    }
    buffer.writeln('');
    buffer.writeln('Gracias por su pago');
    return buffer.toString();
  }

  Future<Uint8List> _generatePdf() async {
    final pdf = pw.Document();
    final r = receipt;

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.roll80,
        build: (context) => [
          pw.Center(
            child: pw.Column(
              children: [
                pw.Text(
                  r.businessName,
                  style: pw.TextStyle(
                    fontSize: 18,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  'RECIBO DE PAGO',
                  style: pw.TextStyle(
                    fontSize: 14,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.blue,
                  ),
                ),
                pw.SizedBox(height: 8),
                pw.Text('No. ${r.receiptNumber}'),
                pw.Text(AppDateUtils.formatDateTime(r.dateTime)),
                pw.Divider(),
                pw.SizedBox(height: 8),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('Cliente:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                    pw.Text(r.clientName),
                  ],
                ),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('Cedula/ID:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                    pw.Text(r.clientIdNumber),
                  ],
                ),
                pw.Divider(),
                pw.SizedBox(height: 8),
                pw.Text(
                  NumberUtils.formatCurrency(r.amountPaid),
                  style: pw.TextStyle(
                    fontSize: 24,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.blue,
                  ),
                ),
                pw.SizedBox(height: 8),
                pw.Divider(),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('Aplicado a Interes:'),
                    pw.Text(NumberUtils.formatCurrency(r.interestAmount)),
                  ],
                ),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('Aplicado a Capital:'),
                    pw.Text(
                      NumberUtils.formatCurrency(r.amountPaid - r.interestAmount),
                    ),
                  ],
                ),
                pw.Divider(),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('Balance Anterior:'),
                    pw.Text(NumberUtils.formatCurrency(r.previousBalance)),
                  ],
                ),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('Balance Actual:'),
                    pw.Text(NumberUtils.formatCurrency(r.currentBalance)),
                  ],
                ),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('Capital Restante:'),
                    pw.Text(NumberUtils.formatCurrency(r.remainingCapital)),
                  ],
                ),
                if (r.isFullyPaid) ...[
                  pw.SizedBox(height: 12),
                  pw.Container(
                    padding: pw.EdgeInsets.all(8),
                    decoration: pw.BoxDecoration(
                      border: pw.Border.all(color: PdfColors.green),
                      borderRadius: pw.BorderRadius.circular(8),
                    ),
                    child: pw.Text(
                      'PRESTAMO SALDADO',
                      style: pw.TextStyle(
                        fontSize: 16,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.green,
                      ),
                    ),
                  ),
                ] else if (r.nextPaymentDate != null) ...[
                  pw.SizedBox(height: 8),
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text('Proximo Pago:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                      pw.Text(AppDateUtils.formatDate(r.nextPaymentDate!)),
                    ],
                  ),
                ],
                pw.SizedBox(height: 16),
                pw.Text(
                  'Gracias por su pago',
                  style: pw.TextStyle(
                    fontSize: 10,
                    color: PdfColors.grey,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    return pdf.save();
  }
}
