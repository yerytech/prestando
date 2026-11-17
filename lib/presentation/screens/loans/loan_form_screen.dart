import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prestando/core/constants/app_constants.dart';
import 'package:prestando/core/utils/date_utils.dart';
import 'package:prestando/core/utils/number_utils.dart';
import 'package:prestando/core/utils/validators.dart';
import 'package:prestando/domain/entities/client.dart';
import 'package:prestando/domain/entities/loan.dart';
import 'package:prestando/domain/repositories/business_repository.dart';
import 'package:prestando/presentation/providers/business_settings_provider.dart';
import 'package:prestando/presentation/providers/loan_providers.dart';

class LoanFormScreen extends ConsumerStatefulWidget {
  final Client? preselectedClient;

  const LoanFormScreen({super.key, this.preselectedClient});

  @override
  ConsumerState<LoanFormScreen> createState() => _LoanFormScreenState();
}

class _LoanFormScreenState extends ConsumerState<LoanFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _capitalController;
  late final TextEditingController _interestRateController;
  late final TextEditingController _lateFeeController;
  late final TextEditingController _notesController;

  Client? _selectedClient;
  DateTime _loanDate = DateTime.now();
  LoanType _loanType = LoanType.weekly;
  bool _cumulativeInterest = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _selectedClient = widget.preselectedClient;
    _capitalController = TextEditingController();
    _interestRateController =
        TextEditingController(text: AppConstants.defaultInterestRate.toString());
    _lateFeeController = TextEditingController();
    _notesController = TextEditingController();
    _capitalController.addListener(_onUpdatePreview);
    _interestRateController.addListener(_onUpdatePreview);
    _lateFeeController.addListener(_onUpdatePreview);
  }

  @override
  void dispose() {
    _capitalController.removeListener(_onUpdatePreview);
    _interestRateController.removeListener(_onUpdatePreview);
    _lateFeeController.removeListener(_onUpdatePreview);
    _capitalController.dispose();
    _interestRateController.dispose();
    _lateFeeController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _onUpdatePreview() => setState(() {});

  double get _capital {
    final parsed = double.tryParse(
      _capitalController.text.replaceAll(',', '.'),
    );
    return parsed ?? 0;
  }

  double get _interestRate {
    final parsed = double.tryParse(
      _interestRateController.text.replaceAll(',', '.'),
    );
    return parsed ?? 0;
  }

  double? get _lateFeeOverride {
    final text = _lateFeeController.text.trim();
    if (text.isEmpty) return null;
    return double.tryParse(text.replaceAll(',', '.'));
  }

  double _resolveLateFeeRate(BusinessSettings? global) {
    final override = _lateFeeOverride;
    if (override != null && override > 0) return override;
    if (global == null) return 0.0;
    return global.lateFeeEnabled ? global.lateFeeRate : 0.0;
  }

  double get _calculatedInterest => _capital * (_interestRate / 100);
  double get _totalAmount => _capital + _calculatedInterest;

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _loanDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      locale: const Locale('es', 'DO'),
    );
    if (picked != null) {
      setState(() => _loanDate = picked);
    }
  }

  Future<void> _selectClient() async {
    final result = await Navigator.pushNamed(context, '/client/select');
    if (result is Client) {
      setState(() => _selectedClient = result);
    }
  }

  Future<void> _save() async {
    if (_selectedClient == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Seleccione un cliente'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    if (!_formKey.currentState!.validate()) return;

    final global = ref.read(businessSettingsProvider).valueOrNull;

    setState(() => _isSaving = true);

    try {
      final loan = Loan(
        clientId: _selectedClient!.id!,
        capital: _capital,
        interestRate: _interestRate,
        loanDate: _loanDate,
        type: _loanType,
        cumulativeInterest: _cumulativeInterest,
        lateFeeRate: _resolveLateFeeRate(global),
        lateFeeGraceDays: global?.lateFeeGraceDays ?? 0,
        notes: _notesController.text.trim().isEmpty
            ? null
            : _notesController.text.trim(),
      );

      final notifier = ref.read(loanListProvider.notifier);
      final result = await notifier.createLoan(loan);

      result.fold(
        (failure) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error: ${failure.message}'),
              backgroundColor: Colors.red,
            ),
          );
        },
        (_) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Prestamo creado exitosamente'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context, true);
        },
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final global = ref.watch(businessSettingsProvider).valueOrNull;
    final effectiveLateFeeRate = _resolveLateFeeRate(global);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Nuevo Prestamo'),
        actions: [
          TextButton(
            onPressed: _isSaving ? null : _save,
            child: _isSaving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Guardar'),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              InkWell(
                onTap: _selectClient,
                borderRadius: BorderRadius.circular(12),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Icon(
                          Icons.person,
                          color: _selectedClient != null
                              ? theme.colorScheme.primary
                              : theme.colorScheme.onSurface.withValues(alpha: 0.4),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Cliente',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                                ),
                              ),
                              Text(
                                _selectedClient?.nombreCompleto ?? 'Toca para seleccionar',
                                style: theme.textTheme.bodyLarge?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _capitalController,
                decoration: const InputDecoration(
                  labelText: 'Capital',
                  prefixIcon: Icon(Icons.money),
                  prefixText: 'RD\$ ',
                ),
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                validator: Validators.validateAmount,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _interestRateController,
                decoration: const InputDecoration(
                  labelText: 'Tasa de Interes (%)',
                  prefixIcon: Icon(Icons.percent),
                ),
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                validator: Validators.validateInterestRate,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _lateFeeController,
                decoration: InputDecoration(
                  labelText: 'Mora por atraso (%, opcional)',
                  prefixIcon: const Icon(Icons.gavel),
                  helperText: global == null
                      ? 'Cargando...'
                      : global.lateFeeEnabled
                          ? 'Global: ${global.lateFeeRate}% (+${global.lateFeeGraceDays}d gracia). Dejar vacio para usarla'
                          : 'Mora global desactivada en Ajustes',
                ),
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                validator: (v) {
                  final text = (v ?? '').trim();
                  if (text.isEmpty) return null;
                  final parsed = double.tryParse(text.replaceAll(',', '.'));
                  if (parsed == null) return 'Numero invalido';
                  if (parsed < 0) return 'Debe ser mayor o igual a 0';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              InkWell(
                onTap: _selectDate,
                borderRadius: BorderRadius.circular(12),
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Fecha del Prestamo',
                    prefixIcon: Icon(Icons.calendar_today),
                  ),
                  child: Text(AppDateUtils.formatDate(_loanDate)),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Tipo',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                ),
              ),
              const SizedBox(height: 8),
              SegmentedButton<LoanType>(
                segments: const [
                  ButtonSegment(
                    value: LoanType.weekly,
                    label: Text('Semanal'),
                    icon: Icon(Icons.date_range),
                  ),
                  ButtonSegment(
                    value: LoanType.monthly,
                    label: Text('Mensual'),
                    icon: Icon(Icons.calendar_month),
                  ),
                ],
                selected: {_loanType},
                onSelectionChanged: (selected) {
                  setState(() => _loanType = selected.first);
                },
              ),
              const SizedBox(height: 16),
              SwitchListTile(
                title: const Text('Intereses Acumulativos'),
                subtitle: const Text('Los intereses no pagados se acumulan'),
                value: _cumulativeInterest,
                onChanged: (v) => setState(() => _cumulativeInterest = v),
                secondary: const Icon(Icons.auto_graph),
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
              const SizedBox(height: 24),
              Card(
                color: theme.colorScheme.primaryContainer.withValues(alpha: 0.3),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Resumen',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _summaryRow(
                        'Capital',
                        NumberUtils.formatCurrency(_capital),
                        theme,
                      ),
                      const SizedBox(height: 8),
                      _summaryRow(
                        'Interes',
                        NumberUtils.formatCurrency(_calculatedInterest),
                        theme,
                      ),
                      if (effectiveLateFeeRate > 0) ...[
                        const SizedBox(height: 8),
                        _summaryRow(
                          'Mora por atraso',
                          '$effectiveLateFeeRate% / ${_loanType == LoanType.weekly ? "semana" : "mes"}',
                          theme,
                          valueColor: Colors.red,
                        ),
                      ],
                      const Divider(height: 24),
                      _summaryRow(
                        'Monto Total',
                        NumberUtils.formatCurrency(_totalAmount),
                        theme,
                        isTotal: true,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 32),
              FilledButton.icon(
                onPressed: _isSaving ? null : _save,
                icon: _isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.add_circle),
                label: const Text('Crear Prestamo'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _summaryRow(String label, String value, ThemeData theme,
      {bool isTotal = false, Color? valueColor}) {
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
