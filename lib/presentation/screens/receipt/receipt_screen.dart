import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'package:prestando/core/services/file_share_service.dart';
import 'package:prestando/core/services/pdf_generation_service.dart';
import 'package:prestando/core/services/thermal_print_service.dart';
import 'package:prestando/core/utils/date_utils.dart';
import 'package:prestando/core/utils/number_utils.dart';
import 'package:prestando/domain/entities/receipt.dart';
import 'package:prestando/domain/repositories/business_repository.dart';
import 'package:prestando/presentation/providers/business_settings_provider.dart';
import 'package:prestando/presentation/providers/payment_providers.dart';

class ReceiptScreen extends ConsumerStatefulWidget {
  final int paymentId;
  const ReceiptScreen({super.key, required this.paymentId});

  @override
  ConsumerState<ReceiptScreen> createState() => _ReceiptScreenState();
}

class _ReceiptScreenState extends ConsumerState<ReceiptScreen> {
  final _pdfService = PdfGenerationService();
  final _printService = ThermalPrintService();
  final _shareService = FileShareService();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final receiptAsync = ref.watch(receiptByPaymentIdProvider(widget.paymentId));

    return receiptAsync.when(
      loading: () => Scaffold(
        appBar: AppBar(title: const Text('Recibo')),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (err, _) => Scaffold(
        appBar: AppBar(title: const Text('Recibo')),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline, size: 64, color: theme.colorScheme.error),
              const SizedBox(height: 16),
              Text('Error al cargar el recibo', style: theme.textTheme.bodyLarge),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Text(
                  '$err',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => ref.invalidate(receiptByPaymentIdProvider(widget.paymentId)),
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      ),
      data: (receipt) {
        if (receipt == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Recibo')),
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.receipt_long_outlined, size: 64,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.3)),
                  const SizedBox(height: 16),
                  Text('Recibo no encontrado', style: theme.textTheme.bodyLarge),
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Text(
                      'No se encontro un recibo para este pago.\n'
                      'Al registrar un pago se genera automaticamente un recibo.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () => ref.invalidate(receiptByPaymentIdProvider(widget.paymentId)),
                    icon: const Icon(Icons.refresh, size: 18),
                    label: const Text('Reintentar'),
                  ),
                ],
              ),
            ),
          );
        }
        return _buildScreen(context, theme, receipt);
      },
    );
  }

  Widget _buildScreen(BuildContext context, ThemeData theme, Receipt r) {
    final businessAsync = ref.watch(businessSettingsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Recibo'),
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: () => _generateAndSharePdf(context, r),
            tooltip: 'Compartir PDF',
          ),
          IconButton(
            icon: const Icon(Icons.print),
            onPressed: () => _printReceipt(context, r),
            tooltip: 'Imprimir',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _buildReceiptCard(theme, r, businessAsync),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _printReceipt(context, r),
                    icon: const Icon(Icons.print, size: 18),
                    label: const Text('Imprimir'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => _generateAndSharePdf(context, r),
                    icon: const Icon(Icons.picture_as_pdf, size: 18),
                    label: const Text('Compartir PDF'),
                  ),
                ),
              ],
            ),

          ],
        ),
      ),
    );
  }

  Widget _buildReceiptCard(ThemeData theme, Receipt r, AsyncValue<BusinessSettings> businessAsync) {
    final business = businessAsync.valueOrNull;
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
          _buildHeader(theme, r, business),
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
          _buildDivider(theme),
          _buildSignatureSection(theme),
          _buildDivider(theme),
          _buildFooter(theme),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildHeader(ThemeData theme, Receipt r, BusinessSettings? business) {
    final logoPath = business?.logoPath;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
      child: Column(
        children: [
          if (logoPath != null && File(logoPath).existsSync())
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.file(
                File(logoPath),
                width: 60,
                height: 60,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            )
          else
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
          if (business?.address != null) ...[
            const SizedBox(height: 2),
            Text(
              business!.address!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
              textAlign: TextAlign.center,
            ),
          ],
          if (business?.phone != null || business?.rnc != null) ...[
            const SizedBox(height: 2),
            Text(
              [
                if (business!.phone != null) business.phone,
                if (business.rnc != null) 'RNC: ${business.rnc}',
              ].join(' | '),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
              ),
              textAlign: TextAlign.center,
            ),
          ],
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
          const SizedBox(height: 2),
          Text(
            'Préstamo #${r.loanId}',
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w500,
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
          _sectionTitle(theme, 'DATOS DEL CLIENTE'),
          const SizedBox(height: 8),
          _labelValueRow(theme, 'Cliente:', r.clientName),
          const SizedBox(height: 4),
          _labelValueRow(theme, 'Cédula/ID:', r.clientIdNumber),
          if (r.clientPhone.isNotEmpty) ...[
            const SizedBox(height: 4),
            _labelValueRow(theme, 'Teléfono:', r.clientPhone),
          ],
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
          const SizedBox(height: 4),
          _labelValueRow(theme, 'Método de pago:', r.paymentMethod),
        ],
      ),
    );
  }

  Widget _buildBreakdown(ThemeData theme, Receipt r) {
    final capitalAmount = r.amountPaid - r.interestAmount - r.lateFeeAmount;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle(theme, 'DETALLE DEL PAGO'),
          const SizedBox(height: 8),
          if (r.lateFeeAmount > 0) ...[
            _labelValueRow(
              theme,
              'Aplicado a Mora:',
              NumberUtils.formatCurrency(r.lateFeeAmount),
              valueColor: Colors.red,
            ),
            const SizedBox(height: 4),
          ],
          _labelValueRow(
            theme,
            'Aplicado a Interés:',
            NumberUtils.formatCurrency(r.interestAmount),
            valueColor: Colors.orange,
          ),
          const SizedBox(height: 4),
          _labelValueRow(
            theme,
            'Aplicado a Capital:',
            NumberUtils.formatCurrency(capitalAmount),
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
          _sectionTitle(theme, 'BALANCE'),
          const SizedBox(height: 8),
          _labelValueRow(theme, 'Saldo Anterior:', NumberUtils.formatCurrency(r.previousBalance)),
          const SizedBox(height: 4),
          _labelValueRow(theme, 'Saldo Actual:', NumberUtils.formatCurrency(r.currentBalance),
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
          _sectionTitle(theme, 'PRÓXIMO PAGO'),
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

  Widget _buildSignatureSection(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Firma del Cliente: ______________________________',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Column(
        children: [
          Text(
            '¡Gracias por su pago!',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 2),
          Text(
            'Este documento es un comprobante de pago oficial.',
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
            ),
            textAlign: TextAlign.center,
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

  Widget _sectionTitle(ThemeData theme, String title) {
    return Text(
      title,
      style: theme.textTheme.labelLarge?.copyWith(
        fontWeight: FontWeight.bold,
        color: theme.colorScheme.primary,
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

  Future<void> _printReceipt(BuildContext context, Receipt r) async {
    if (!mounted) return;
    try {
      final business = ref.read(businessSettingsProvider).valueOrNull;
      final size = ReceiptPaperSize.fromName(business?.defaultPaperSize);
      final pdfBytes = await _pdfService.generateReceiptPdf(
        r,
        paperSize: size,
        logoPath: business?.logoPath,
        address: business?.address,
        phone: business?.phone,
        email: business?.email,
        rnc: business?.rnc,
      );
      await _printService.printReceipt(pdfBytes, format: size.pageFormat);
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

  Future<void> _generateAndSharePdf(BuildContext context, Receipt r) async {
    try {
      final business = ref.read(businessSettingsProvider).valueOrNull;
      final size = ReceiptPaperSize.fromName(business?.defaultPaperSize);
      final pdfBytes = await _pdfService.generateReceiptPdf(
        r,
        paperSize: size,
        logoPath: business?.logoPath,
        address: business?.address,
        phone: business?.phone,
        email: business?.email,
        rnc: business?.rnc,
      );
      await _shareService.sharePdf(
        pdfBytes: pdfBytes,
        fileName: 'recibo_${r.receiptNumber.replaceAll('/', '_')}.pdf',
        text: 'Recibo de Pago - ${r.clientName}',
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


}
