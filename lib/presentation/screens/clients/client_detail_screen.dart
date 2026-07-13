import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prestando/core/utils/date_utils.dart';

import 'package:prestando/core/utils/number_utils.dart';
import 'package:prestando/domain/entities/client.dart';
import 'package:prestando/domain/entities/loan.dart';

class ClientDetailScreen extends ConsumerStatefulWidget {
  final Client client;

  const ClientDetailScreen({super.key, required this.client});

  @override
  ConsumerState<ClientDetailScreen> createState() => _ClientDetailScreenState();
}

class _ClientDetailScreenState extends ConsumerState<ClientDetailScreen> {
  final List<Loan> _loans = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    try {
      await Future.delayed(const Duration(milliseconds: 200));
      if (!mounted) return;
      setState(() => _isLoading = false);
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  double get _totalPrestado =>
      _loans.fold(0.0, (sum, l) => sum + l.capital);

  int get _activos =>
      _loans.where((l) => l.status == LoanStatus.active).length;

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

  IconData _loanTypeIcon(LoanType type) {
    return type == LoanType.weekly ? Icons.date_range : Icons.calendar_month;
  }

  String _loanTypeLabel(LoanType type) {
    return type == LoanType.weekly ? 'Semanal' : 'Mensual';
  }

  Future<void> _deleteClient() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar Cliente'),
        content: Text('Esta seguro de eliminar a ${widget.client.nombreCompleto}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final client = widget.client;

    return Scaffold(
      appBar: AppBar(
        title: Text(client.nombreCompleto),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: () async {
              final result = await Navigator.pushNamed(
                context,
                '/client/edit',
                arguments: client,
              );
              if (result == true && mounted) _loadData();
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete),
            onPressed: _deleteClient,
          ),
        ],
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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 28,
                            backgroundColor: theme.colorScheme.primaryContainer,
                            child: Text(
                              '${client.nombre[0]}${client.apellido[0]}',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: theme.colorScheme.onPrimaryContainer,
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  client.nombreCompleto,
                                  style: theme.textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Cliente desde ${AppDateUtils.formatDate(client.fechaRegistro)}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _sectionCard(
                theme,
                title: 'Informacion Personal',
                icon: Icons.person,
                children: [
                  _infoRow(Icons.badge, 'Cedula / ID', client.cedula),
                  const Divider(),
                  _infoRow(Icons.phone, 'Telefono', client.telefono),
                  if (client.direccion != null && client.direccion!.isNotEmpty) ...[
                    const Divider(),
                    _infoRow(Icons.location_on, 'Direccion', client.direccion!),
                  ],
                  if (client.nota != null && client.nota!.isNotEmpty) ...[
                    const Divider(),
                    _infoRow(Icons.note, 'Nota', client.nota!),
                  ],
                ],
              ),
              const SizedBox(height: 16),
              _sectionCard(
                theme,
                title: 'Estadisticas',
                icon: Icons.analytics,
                children: [
                  _infoRow(
                    Icons.trending_up,
                    'Total Prestado',
                    NumberUtils.formatCurrency(_totalPrestado),
                  ),
                  const Divider(),
                  _infoRow(
                    Icons.receipt_long,
                    'Prestamos Activos',
                    '$_activos',
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Prestamos',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: () async {
                      final result = await Navigator.pushNamed(
                        context,
                        '/loan/new',
                        arguments: client,
                      );
                      if (result == true && mounted) _loadData();
                    },
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Nuevo Prestamo'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (_isLoading)
                const Center(child: CircularProgressIndicator())
              else if (_loans.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Center(
                      child: Column(
                        children: [
                          Icon(
                            Icons.receipt_long_outlined,
                            size: 48,
                            color: theme.colorScheme.onSurface.withValues(alpha: 0.3),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Sin prestamos',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else
                ...List.generate(_loans.length, (index) {
                  final loan = _loans[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: Icon(
                        _loanTypeIcon(loan.type),
                        color: _statusColor(loan.status),
                      ),
                      title: Text(
                        '${NumberUtils.formatCurrency(loan.capital)} - ${_loanTypeLabel(loan.type)}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        '${AppDateUtils.formatDate(loan.loanDate)} - Balance: ${NumberUtils.formatCurrency(loan.balance)}',
                      ),
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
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
                      onTap: () => Navigator.pushNamed(
                        context,
                        '/loan/detail',
                        arguments: loan,
                      ),
                    ),
                  );
                }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionCard(
    ThemeData theme, {
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 20, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 18, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '$label: $value',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}
