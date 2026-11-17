import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prestando/core/utils/date_utils.dart';
import 'package:prestando/core/utils/number_utils.dart';
import 'package:prestando/domain/entities/loan.dart';
import 'package:prestando/domain/entities/payment.dart';
import 'package:prestando/presentation/providers/payment_providers.dart';
import 'package:prestando/presentation/providers/loan_providers.dart';

class LoanDetailScreen extends ConsumerStatefulWidget {
  final Loan loan;

  const LoanDetailScreen({super.key, required this.loan});

  @override
  ConsumerState<LoanDetailScreen> createState() => _LoanDetailScreenState();
}

class _LoanDetailScreenState extends ConsumerState<LoanDetailScreen> {
  bool _isLoading = true;
  String? _clientName;
  late Loan _loan;

  @override
  void initState() {
    super.initState();
    _loan = widget.loan;
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadData());
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    await Future.wait([
      ref.read(paymentListProvider.notifier).loadPayments(widget.loan.id!),
      _loadClientName(),
    ]);

    if (!mounted) return;
    setState(() => _isLoading = false);
  }

  Future<void> _loadClientName() async {
    final notifier = ref.read(loanDetailProvider);
    await notifier.loadLoanDetail(widget.loan.id!);
    if (mounted) {
      final state = notifier.loanDetailState;
      state.whenOrNull(
        data: (data) {
          if (data != null) {
            setState(() {
              _clientName = data.client.nombreCompleto;
              _loan = data.loan;
            });
          }
        },
      );
    }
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

  String _typeLabel(LoanType type) {
    return type == LoanType.weekly ? 'Semanal' : 'Mensual';
  }

  List<Payment> get _payments {
    final state = ref.watch(paymentListProvider).paymentsState;
    return state.valueOrNull ?? [];
  }

  double get _totalPaid =>
      _payments.fold(0.0, (sum, p) => sum + p.amount);

  double get _progress =>
      _loan.totalAmount > 0
          ? (_totalPaid / _loan.totalAmount).clamp(0.0, 1.0)
          : 0.0;

  String? get _nextPaymentDateLabel {
    if (_loan.nextPaymentDate == null) return null;
    final next = _loan.nextPaymentDate!;
    if (AppDateUtils.isToday(next)) return 'Hoy';
    if (AppDateUtils.isTomorrow(next)) return 'Manana';
    return AppDateUtils.formatDate(next);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final loan = _loan;
    final payments = _payments;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalle del Prestamo'),
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: theme.colorScheme.primaryContainer,
                        child: Icon(
                          Icons.person,
                          color: theme.colorScheme.onPrimaryContainer,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _clientName ?? 'Cliente #${loan.clientId}',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: _statusColor(loan.status).withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                _statusLabel(loan.status),
                                style: TextStyle(
                                  color: _statusColor(loan.status),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            _typeLabel(loan.type),
                            style: theme.textTheme.bodySmall,
                          ),
                          Text(
                            AppDateUtils.formatDate(loan.loanDate),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Card(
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
                            'Resumen',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _summaryRow('Capital', NumberUtils.formatCurrency(loan.capital), theme),
                      const SizedBox(height: 8),
                      _summaryRow('Interes', NumberUtils.formatCurrency(loan.calculatedInterest), theme),
                      const Divider(height: 24),
                      _summaryRow('Monto Total', NumberUtils.formatCurrency(loan.totalAmount), theme, isTotal: true),
                      const SizedBox(height: 8),
                      _summaryRow('Total Pagado', NumberUtils.formatCurrency(_totalPaid), theme,
                          valueColor: Colors.green),
                      _summaryRow('Saldo Pendiente', NumberUtils.formatCurrency(loan.balance), theme,
                          valueColor: loan.balance > 0 ? Colors.red : Colors.green),
                      if (loan.cumulativeInterest && loan.accruedInterest > 0) ...[
                        const Divider(height: 24),
                        _summaryRow(
                          'Intereses Acumulados',
                          NumberUtils.formatCurrency(loan.accruedInterest),
                          theme,
                          valueColor: Colors.orange,
                        ),
                        _summaryRow(
                          'Total con Acumulados',
                          NumberUtils.formatCurrency(loan.totalWithAccrued),
                          theme,
                          isTotal: true,
                          valueColor: Colors.orange,
                        ),
                      ],
                      if (loan.hasLateFee) ...[
                        const Divider(height: 24),
                        _summaryRow(
                          'Mora por Atraso (${_formatRate(loan.lateFeeRate)}%/${loan.type == LoanType.weekly ? 'sem' : 'mes'})',
                          NumberUtils.formatCurrency(loan.lateFee()),
                          theme,
                          valueColor: loan.lateFee() > 0 ? Colors.red : null,
                        ),
                        if (loan.daysOverdue() > 0)
                          _summaryRow(
                            'Días de Atraso',
                            '${loan.daysOverdue()}',
                            theme,
                            valueColor: Colors.red,
                          ),
                        _summaryRow(
                          'Total a Pagar',
                          NumberUtils.formatCurrency(loan.balanceWithLateFee),
                          theme,
                          isTotal: true,
                          valueColor: Colors.red,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Progreso de Pago',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            '${(_progress * 100).toStringAsFixed(1)}%',
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: _progress,
                          minHeight: 12,
                          backgroundColor: theme.colorScheme.surfaceContainerHighest,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            _progress >= 1.0 ? Colors.green : theme.colorScheme.primary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Pagado: ${NumberUtils.formatCurrency(_totalPaid)}',
                            style: theme.textTheme.bodySmall,
                          ),
                          Text(
                            'Total: ${NumberUtils.formatCurrency(loan.totalAmount)}',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (loan.nextPaymentDate != null)
                Card(
                  color: theme.colorScheme.primaryContainer.withValues(alpha: 0.3),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Icon(
                          Icons.event,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Proximo Pago',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                              ),
                            ),
                            Text(
                              _nextPaymentDateLabel ?? '',
                              style: theme.textTheme.bodyLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Pagos Realizados',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: () async {
                      final result = await Navigator.pushNamed(
                        context,
                        '/payment/new',
                        arguments: {
                          'loanId': loan.id,
                          'clientName': _clientName ?? 'Cliente #${loan.clientId}',
                        },
                      );
                      if (result == true && mounted) _loadData();
                    },
                    icon: const Icon(Icons.payments, size: 18),
                    label: const Text('Registrar Pago'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              _buildPaymentsList(theme, payments),
              const SizedBox(height: 16),
              if (loan.notes != null && loan.notes!.isNotEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.note, size: 20, color: theme.colorScheme.primary),
                            const SizedBox(width: 8),
                            Text(
                              'Notas',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(loan.notes!),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPaymentsList(ThemeData theme, List<Payment> payments) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (payments.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Center(
            child: Column(
              children: [
                Icon(
                  Icons.payments_outlined,
                  size: 48,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.3),
                ),
                const SizedBox(height: 8),
                Text(
                  'Sin pagos registrados',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Column(
      children: List.generate(payments.length, (index) {
        final payment = payments[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.payments,
                    color: theme.colorScheme.primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        NumberUtils.formatCurrency(payment.amount),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        AppDateUtils.formatDate(payment.paymentDate),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                        ),
                      ),
                    ],
                  ),
                ),
                if (payment.id != null)
                  TextButton.icon(
                    onPressed: () {
                      Navigator.pushNamed(
                        context,
                        '/receipt/${payment.id}',
                      );
                    },
                    icon: const Icon(Icons.receipt, size: 16),
                    label: const Text('Recibo'),
                  ),
              ],
            ),
          ),
        );
      }),
    );
  }

  String _formatRate(double rate) {
    return rate == rate.truncateToDouble()
        ? rate.toStringAsFixed(0)
        : rate.toStringAsFixed(1);
  }

  Widget _summaryRow(
    String label,
    String value,
    ThemeData theme, {
    bool isTotal = false,
    Color? valueColor,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        Text(
          value,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: isTotal ? FontWeight.bold : FontWeight.w600,
            color: valueColor ?? (isTotal ? theme.colorScheme.primary : null),
          ),
        ),
      ],
    );
  }
}
