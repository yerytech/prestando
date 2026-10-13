import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prestando/core/constants/app_constants.dart';
import 'package:prestando/core/utils/number_utils.dart';
import 'package:prestando/presentation/providers/dashboard_providers.dart';
import 'package:prestando/presentation/router/app_router.dart';
import 'package:prestando/presentation/widgets/common/empty_state.dart';
import 'package:prestando/presentation/widgets/common/stat_card.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen>
    with RouteAware {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(dashboardProvider.notifier).loadDashboard();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is PageRoute) {
      routeObserver.subscribe(this, route);
    }
  }

  @override
  void dispose() {
    routeObserver.unsubscribe(this);
    super.dispose();
  }

  @override
  void didPopNext() {
    ref.read(dashboardProvider.notifier).loadDashboard();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dashboardAsync = ref.watch(dashboardProvider).dashboardState;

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
      body: _buildBody(theme, dashboardAsync),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildBody(ThemeData theme, AsyncValue<DashboardData> dashboardAsync) {
    return dashboardAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 64, color: theme.colorScheme.error),
            const SizedBox(height: 16),
            Text(err.toString(), style: theme.textTheme.bodyLarge),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => ref.read(dashboardProvider.notifier).loadDashboard(),
              icon: const Icon(Icons.refresh),
              label: const Text('Reintentar'),
            ),
          ],
        ),
      ),
      data: (data) {
        if (data.totalLent == 0 && data.activeClients == 0) {
          return RefreshIndicator(
            onRefresh: () => ref.read(dashboardProvider.notifier).loadDashboard(),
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
          onRefresh: () => ref.read(dashboardProvider.notifier).loadDashboard(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
            children: [
              Row(
                children: [
                  Expanded(
                    child: StatCard(
                      title: 'Total Prestado',
                      value: NumberUtils.formatCurrency(data.totalLent),
                      icon: Icons.trending_up,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: StatCard(
                      title: 'Recuperado',
                      value: NumberUtils.formatCurrency(data.totalRecovered),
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
                      value: data.activeClients.toString(),
                      icon: Icons.people,
                      color: theme.colorScheme.secondary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: StatCard(
                      title: 'Prestamos Activos',
                      value: data.activeLoans.toString(),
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
                      value: NumberUtils.formatCurrency(data.todayCollections),
                      icon: Icons.today,
                      color: Colors.blue,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: StatCard(
                      title: 'Semana',
                      value: NumberUtils.formatCurrency(data.weekCollections),
                      icon: Icons.date_range,
                      color: Colors.teal,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: StatCard(
                      title: 'Mes',
                      value: NumberUtils.formatCurrency(data.monthCollections),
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
                      value: NumberUtils.formatCurrency(data.pendingCapital),
                      icon: Icons.money_off,
                      color: Colors.red,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: StatCard(
                      title: 'Intereses Pendientes',
                      value: NumberUtils.formatCurrency(data.pendingInterest),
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
                    onTap: () => Navigator.pushNamed(context, '/clients'),
                  ),
                ],
              ),
              const SizedBox(height: 24),
            ],
          ),
        );
      },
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
            Navigator.pushNamed(context, '/clients');
            break;
          case 2:
            Navigator.pushNamed(context, '/receipts');
            break;
          case 3:
            Navigator.pushNamed(context, '/calendar');
            break;
          case 4:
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
          icon: Icon(Icons.receipt_long),
          label: 'Recibos',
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
