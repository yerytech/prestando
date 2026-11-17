import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:prestando/core/services/file_share_service.dart';
import 'package:prestando/core/services/pdf_generation_service.dart';
import 'package:prestando/core/services/thermal_print_service.dart';
import 'package:prestando/core/utils/date_utils.dart';
import 'package:prestando/core/utils/number_utils.dart';
import 'package:prestando/core/utils/validators.dart';
import 'package:prestando/domain/entities/loan.dart';
import 'package:prestando/domain/entities/payment.dart';
import 'package:prestando/domain/entities/receipt.dart';
import 'package:prestando/domain/repositories/business_repository.dart';
import 'package:prestando/presentation/providers/business_settings_provider.dart';
import 'package:prestando/presentation/providers/loan_providers.dart';
import 'package:prestando/presentation/providers/payment_providers.dart';

class PaymentFormScreen extends ConsumerStatefulWidget {
  final int loanId;
  final String clientName;

  const PaymentFormScreen({
    super.key,
    required this.loanId,
    required this.clientName,
  });

  @override
  ConsumerState<PaymentFormScreen> createState() => _PaymentFormScreenState();
}

class _PaymentFormScreenState extends ConsumerState<PaymentFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  late final TextEditingController _notesController;

  final _pdfService = PdfGenerationService();
  final _printService = ThermalPrintService();
  final _shareService = FileShareService();

  DateTime _paymentDate = DateTime.now();
  bool _isSaving = false;
  bool _paymentRegistered = false;
  Receipt? _lastReceipt;
  String _paymentMethod = 'Efectivo';

  static const _paymentMethods = ['Efectivo', 'Transferencia', 'Otro'];

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController();
    _notesController = TextEditingController();
    _amountController.addListener(_onUpdatePreview);
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadLoan());
  }

  @override
  void dispose() {
    _amountController.removeListener(_onUpdatePreview);
    _amountController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Loan? _loan;

  Future<void> _loadLoan() async {
    final notifier = ref.read(loanDetailProvider);
    await notifier.loadLoanDetail(widget.loanId);
    if (mounted) {
      final state = notifier.loanDetailState;
      state.whenOrNull(
        data: (data) {
          if (data != null) setState(() => _loan = data.loan);
        },
      );
    }
  }

  void _onUpdatePreview() => setState(() {});

  double get _amount {
    final parsed = double.tryParse(
      _amountController.text.replaceAll(',', '.'),
    );
    return parsed ?? 0;
  }

  double get _pendingLateFee {
    if (_loan == null) return 0;
    return _loan!.lateFee();
  }

  double get _totalDue {
    if (_loan == null) return 0;
    return _loan!.balance + _pendingLateFee;
  }

  double get _lateFeeAmount {
    if (_loan == null || _amount <= 0) return 0;
    return _amount >= _pendingLateFee ? _pendingLateFee : _amount;
  }

  double get _interestAmount {
    if (_loan == null || _amount <= 0) return 0;
    final afterLateFee = _amount - _lateFeeAmount;
    if (afterLateFee <= 0) return 0;
    final pendingInterest = _loan!.pendingInterest;
    return afterLateFee >= pendingInterest ? pendingInterest : afterLateFee;
  }

  double get _capitalAmount {
    if (_loan == null || _amount <= 0) return 0;
    final afterLateFee = _amount - _lateFeeAmount;
    final pendingInterest = _loan!.pendingInterest;
    if (afterLateFee <= pendingInterest) return 0;
    final remainingCapital = _loan!.pendingCapital;
    final toCapital = afterLateFee - pendingInterest;
    return toCapital >= remainingCapital ? remainingCapital : toCapital;
  }

  double get _excessAmount {
    if (_loan == null || _amount <= 0) return 0;
    final totalNeeded =
        _pendingLateFee + _loan!.pendingInterest + _loan!.pendingCapital;
    return _amount > totalNeeded ? (_amount - totalNeeded) : 0;
  }

  String? get _validationError {
    if (_loan == null) return null;
    if (_amount <= 0) return null;
    if (_amount > _totalDue) {
      return 'El monto excede el saldo pendiente de ${NumberUtils.formatCurrency(_totalDue)}';
    }
    return null;
  }

  bool get _isValid {
    if (_loan == null) return false;
    if (_amount <= 0) return false;
    return _validationError == null;
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _paymentDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      locale: const Locale('es', 'DO'),
    );
    if (picked != null) setState(() => _paymentDate = picked);
  }

  Future<void> _submit() async {
    if (_isSaving || _paymentRegistered) return;
    if (!_formKey.currentState!.validate()) return;
    if (!_isValid) return;

    setState(() => _isSaving = true);

    final notifier = ref.read(paymentListProvider);
    final payment = Payment(
      loanId: widget.loanId,
      amount: _amount,
      capitalAmount: _capitalAmount,
      interestAmount: _interestAmount,
      lateFeeAmount: _lateFeeAmount,
      paymentDate: _paymentDate,
      notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
    );

    final result = await notifier.registerPayment(payment);
    result.fold(
      (failure) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${failure.message}'),
            backgroundColor: Colors.red,
          ),
        );
        setState(() => _isSaving = false);
      },
      (savedPayment) async {
        final receiptResult = await notifier.generateReceipt(
          savedPayment,
          paymentMethod: _paymentMethod,
        );
        receiptResult.fold(
          (failure) {
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Error al generar recibo: ${failure.message}'),
                backgroundColor: Colors.orange,
                action: SnackBarAction(
                  label: 'Cerrar',
                  onPressed: () {},
                ),
              ),
            );
          },
          (receipt) => setState(() => _lastReceipt = receipt),
        );

        if (!mounted) return;
        setState(() {
          _isSaving = false;
          _paymentRegistered = true;
        });
        _showSuccessDialog();
      },
    );
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        icon: Icon(Icons.check_circle, color: Colors.green, size: 64),
        title: const Text('Pago Registrado'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _successDetail('Cliente', widget.clientName),
            const SizedBox(height: 4),
            _successDetail('Monto', NumberUtils.formatCurrency(_amount)),
            const SizedBox(height: 4),
            _successDetail('Método', _paymentMethod),
            const SizedBox(height: 4),
            _successDetail('Fecha', AppDateUtils.formatDate(_paymentDate)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pop(context, true);
            },
            child: const Text('Cerrar'),
          ),
          if (_lastReceipt != null) ...[
            const SizedBox(height: 8),
            const Divider(height: 1),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _actionButton(
                    icon: Icons.print,
                    label: 'Imprimir',
                    onPressed: () async {
                      Navigator.pop(ctx);
                      await _printReceipt(context);
                      if (mounted) Navigator.pop(context, true);
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _actionButton(
                    icon: Icons.picture_as_pdf,
                    label: 'Compartir PDF',
                    onPressed: () async {
                      Navigator.pop(ctx);
                      await _sharePdf(context);
                      if (mounted) Navigator.pop(context, true);
                    },
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _successDetail(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          '$label:',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
          ),
        ),
        Text(
          value,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _actionButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
  }) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      label: Text(label, style: const TextStyle(fontSize: 12)),
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      ),
    );
  }

  BusinessSettings? get _business =>
      ref.read(businessSettingsProvider).valueOrNull;

  Future<void> _printReceipt(BuildContext context) async {
    final r = _lastReceipt;
    if (r == null) return;
    if (!mounted) return;
    try {
      final business = _business;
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

  Future<void> _sharePdf(BuildContext context) async {
    final r = _lastReceipt;
    if (r == null) return;
    try {
      final business = _business;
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



  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final loan = _loan;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Registrar Pago'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (loan != null) _buildLoanSummary(theme, loan),
            const SizedBox(height: 20),
            Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _amountController,
                    decoration: InputDecoration(
                      labelText: 'Monto a Pagar',
                      prefixIcon: const Icon(Icons.payments),
                      prefixText: 'RD\$ ',
                      errorText: _validationError,
                    ),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    validator: Validators.validateAmount,
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: _paymentMethod,
                    decoration: const InputDecoration(
                      labelText: 'Método de Pago',
                      prefixIcon: Icon(Icons.payment),
                    ),
                    items: _paymentMethods.map((m) {
                      return DropdownMenuItem(value: m, child: Text(m));
                    }).toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _paymentMethod = v);
                    },
                  ),
                  const SizedBox(height: 16),
                  InkWell(
                    onTap: _selectDate,
                    borderRadius: BorderRadius.circular(12),
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Fecha de Pago',
                        prefixIcon: Icon(Icons.calendar_today),
                      ),
                      child: Text(AppDateUtils.formatDate(_paymentDate)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _notesController,
                    decoration: const InputDecoration(
                      labelText: 'Notas (opcional)',
                      prefixIcon: Icon(Icons.note),
                    ),
                    maxLines: 3,
                    textCapitalization: TextCapitalization.sentences,
                  ),
                ],
              ),
            ),
            if (loan != null && _amount > 0) ...[
              const SizedBox(height: 20),
              _buildAllocationPreview(theme, loan),
            ],
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed:
                  _isSaving || _paymentRegistered || !_isValid ? null : _submit,
              icon: _isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Icon(
                      _paymentRegistered
                          ? Icons.check_circle
                          : Icons.check_circle_outline,
                    ),
              label: Text(
                _paymentRegistered ? 'Pago ya registrado' : 'Registrar Pago',
              ),
              style: FilledButton.styleFrom(
                backgroundColor: _isValid ? null : null,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoanSummary(ThemeData theme, Loan loan) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.summarize, size: 20, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  'Resumen del Prestamo',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _infoRow('Cliente', widget.clientName, theme),
            const Divider(height: 16),
            _infoRow('Capital', NumberUtils.formatCurrency(loan.capital), theme),
            _infoRow('Interes', NumberUtils.formatCurrency(loan.calculatedInterest), theme),
            _infoRow('Saldo Pendiente', NumberUtils.formatCurrency(loan.balance), theme,
                valueColor: loan.balance > 0 ? Colors.orange : Colors.green),
            if (_pendingLateFee > 0) ...[
              _infoRow('Mora por Atraso', NumberUtils.formatCurrency(_pendingLateFee), theme,
                  valueColor: Colors.red),
              _infoRow('Total a Pagar', NumberUtils.formatCurrency(_totalDue), theme,
                  isBold: true, valueColor: Colors.red),
            ],
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: _statusColor(loan.status).withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                _statusLabel(loan.status),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: _statusColor(loan.status),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAllocationPreview(ThemeData theme, Loan loan) {
    return Card(
      color: theme.colorScheme.primaryContainer.withValues(alpha: 0.3),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.pie_chart, size: 20, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  'Distribucion del Pago',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (_lateFeeAmount > 0)
              _infoRow('Mora', NumberUtils.formatCurrency(_lateFeeAmount), theme,
                  valueColor: Colors.red),
            _infoRow('Interes', NumberUtils.formatCurrency(_interestAmount), theme,
                valueColor: Colors.orange),
            _infoRow('Capital', NumberUtils.formatCurrency(_capitalAmount), theme,
                valueColor: Colors.blue),
            if (_excessAmount > 0)
              _infoRow('Excedente', NumberUtils.formatCurrency(_excessAmount), theme,
                  valueColor: Colors.grey),
            const Divider(height: 16),
            _infoRow('Total', NumberUtils.formatCurrency(_amount), theme, isBold: true),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value, ThemeData theme,
      {Color? valueColor, bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: theme.textTheme.bodyMedium),
          Text(
            value,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }

  Color _statusColor(LoanStatus status) {
    switch (status) {
      case LoanStatus.active:
        return Colors.green;
      case LoanStatus.paid:
        return Colors.blue;
      case LoanStatus.overdue:
        return Colors.orange;
      case LoanStatus.defaulted:
        return Colors.red;
      case LoanStatus.cancelled:
        return Colors.grey;
    }
  }

  String _statusLabel(LoanStatus status) {
    switch (status) {
      case LoanStatus.active:
        return 'Activo';
      case LoanStatus.paid:
        return 'Pagado';
      case LoanStatus.overdue:
        return 'Vencido';
      case LoanStatus.defaulted:
        return 'Moroso';
      case LoanStatus.cancelled:
        return 'Cancelado';
    }
  }
}
