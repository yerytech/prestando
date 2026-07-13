import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prestando/core/constants/app_constants.dart';
import 'package:prestando/core/utils/number_utils.dart';
import 'package:prestando/presentation/widgets/common/empty_state.dart';
import 'package:prestando/presentation/widgets/common/stat_card.dart';

class _DashboardData {
  final double totalLent;
  final double totalRecovered;
  final int activeClients;
  final int activeLoans;
  final double todayCollections;
  final double weekCollections;
  final double monthCollections;
  final double pendingCapital;
  final double pendingInterest;
  final bool isLoading;
  final String? error;

  const _DashboardData({
    this.totalLent = 0,
    this.totalRecovered = 0,
    this.activeClients = 0,
    this.activeLoans = 0,
    this.todayCollections = 0,
    this.weekCollections = 0,
    this.monthCollections = 0,
    this.pendingCapital = 0,
    this.pendingInterest = 0,
    this.isLoading = true,
    this.error,
  });

  _DashboardData copyWith({
    double? totalLent,
    double? totalRecovered,
    int? activeClients,
    int? activeLoans,
    double? todayCollections,
    double? weekCollections,
    double? monthCollections,
    double? pendingCapital,
    double? pendingInterest,
    bool? isLoading,
    String? error,
  }) {
    return _DashboardData(
      totalLent: totalLent ?? this.totalLent,
      totalRecovered: totalRecovered ?? this.totalRecovered,
      activeClients: activeClients ?? this.activeClients,
      activeLoans: activeLoans ?? this.activeLoans,
      todayCollections: todayCollections ?? this.todayCollections,
      weekCollections: weekCollections ?? this.weekCollections,
      monthCollections: monthCollections ?? this.monthCollections,
      pendingCapital: pendingCapital ?? this.pendingCapital,
      pendingInterest: pendingInterest ?? this.pendingInterest,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
    );
  }
}

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  _DashboardData _data = const _DashboardData();

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _data = _data.copyWith(isLoading: true, error: null));

    try {
      await Future.delayed(const Duration(milliseconds: 300));

      if (!mounted) return;
      setState(() {
        _data = _data.copyWith(
          totalLent: 150000,
          totalRecovered: 45000,
          activeClients: 12,
          activeLoans: 8,
          todayCollections: 3200,
          weekCollections: 15400,
          monthCollections: 58000,
          pendingCapital: 105000,
          pendingInterest: 18500,
          isLoading: false,
        );
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _data = _data.copyWith(isLoading: false, error: e.toString()));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppConstants.appName),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () => Navigator.pushNamed(context, '/settings'),
          ),
        ],
      ),
      body: _buildBody(theme),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.pushNamed(context, '/loan/new'),
        icon: const Icon(Icons.add),
        label: const Text('Nuevo Prestamo'),
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildBody(ThemeData theme) {
    if (_data.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_data.error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 64, color: theme.colorScheme.error),
            const SizedBox(height: 16),
            Text(_data.error!, style: theme.textTheme.bodyLarge),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _loadData,
              icon: const Icon(Icons.refresh),
              label: const Text('Reintentar'),
            ),
          ],
        ),
      );
    }

    if (_data.totalLent == 0 && _data.activeClients == 0) {
      return RefreshIndicator(
        onRefresh: _loadData,
        child: ListView(
          children: [
            SizedBox(
              height: MediaQuery.of(context).size.height * 0.6,
              child: EmptyState(
                title: 'Bienvenido a PrestApp',
                subtitle: 'Comienza agregando tu primer cliente y creando un prestamo',
                icon: Icons.account_balance_rounded,
                actionLabel: 'Agregar Cliente',
                onAction: () => Navigator.pushNamed(context, '/client/new'),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: StatCard(
                  title: 'Total Prestado',
                  value: NumberUtils.formatCurrency(_data.totalLent),
                  icon: Icons.trending_up,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StatCard(
                  title: 'Recuperado',
                  value: NumberUtils.formatCurrency(_data.totalRecovered),
                  icon: Icons.account_balance_wallet,
                  color: Colors.green,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: StatCard(
                  title: 'Clientes Activos',
                  value: _data.activeClients.toString(),
                  icon: Icons.people,
                  color: theme.colorScheme.secondary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StatCard(
                  title: 'Prestamos Activos',
                  value: _data.activeLoans.toString(),
                  icon: Icons.receipt_long,
                  color: Colors.orange,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          _sectionHeader('Cobros'),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: StatCard(
                  title: 'Hoy',
                  value: NumberUtils.formatCurrency(_data.todayCollections),
                  icon: Icons.today,
                  color: Colors.blue,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StatCard(
                  title: 'Semana',
                  value: NumberUtils.formatCurrency(_data.weekCollections),
                  icon: Icons.date_range,
                  color: Colors.teal,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StatCard(
                  title: 'Mes',
                  value: NumberUtils.formatCurrency(_data.monthCollections),
                  icon: Icons.calendar_month,
                  color: Colors.purple,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          _sectionHeader('Pendiente'),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: StatCard(
                  title: 'Capital Pendiente',
                  value: NumberUtils.formatCurrency(_data.pendingCapital),
                  icon: Icons.money_off,
                  color: Colors.red,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StatCard(
                  title: 'Intereses Pendientes',
                  value: NumberUtils.formatCurrency(_data.pendingInterest),
                  icon: Icons.percent,
                  color: Colors.amber,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          _sectionHeader('Acciones Rapidas'),
          const SizedBox(height: 12),
          Row(
            children: [
              _actionButton(
                context,
                icon: Icons.person_add,
                label: 'Nuevo Cliente',
                color: Colors.blue,
                onTap: () => Navigator.pushNamed(context, '/client/new'),
              ),
              const SizedBox(width: 12),
              _actionButton(
                context,
                icon: Icons.add_circle,
                label: 'Nuevo Prestamo',
                color: Colors.green,
                onTap: () => Navigator.pushNamed(context, '/loan/new'),
              ),
              const SizedBox(width: 12),
              _actionButton(
                context,
                icon: Icons.payments,
                label: 'Registrar Pago',
                color: Colors.orange,
                onTap: () {},
              ),
            ],
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _sectionHeader(String title) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
    );
  }

  Widget _actionButton(
    BuildContext context, {
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: color.withValues(alpha: 0.2)),
          ),
          color: color.withValues(alpha: 0.08),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Column(
              children: [
                Icon(icon, color: color, size: 32),
                const SizedBox(height: 8),
                Text(
                  label,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: color,
                        fontWeight: FontWeight.w600,
                      ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomNav() {
    return BottomNavigationBar(
      currentIndex: 0,
      onTap: (index) {
        switch (index) {
          case 1:
            Navigator.pushReplacementNamed(context, '/clients');
            break;
          case 2:
            Navigator.pushNamed(context, '/calendar');
            break;
          case 3:
            Navigator.pushNamed(context, '/settings');
            break;
        }
      },
      items: const [
        BottomNavigationBarItem(
          icon: Icon(Icons.dashboard),
          label: 'Dashboard',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.people),
          label: 'Clientes',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.calendar_month),
          label: 'Calendario',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.settings),
          label: 'Ajustes',
        ),
      ],
    );
  }
}
