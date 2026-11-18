// table_calendar todavía usa la librería legacy de Material, por lo que
// necesitamos sus tipos (Material) para darle un ancestro válido.
// ignore: deprecated_member_use
import 'package:flutter/material.dart' as legacy;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:table_calendar/table_calendar.dart';

import 'package:prestando/core/utils/date_utils.dart' as app_date_utils;
import 'package:prestando/core/utils/number_utils.dart';
import 'package:prestando/domain/entities/payment.dart';
import 'package:prestando/presentation/providers/calendar_providers.dart';

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  DateTime _selectedDay = DateTime.now();
  DateTime _focusedDay = DateTime.now();
  CalendarFormat _calendarFormat = CalendarFormat.month;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadMonth(DateTime.now());
    });
  }

  void _loadMonth(DateTime month) {
    final notifier = ref.read(calendarProvider);
    notifier.loadMonthEvents(month);
  }

  Map<DateTime, List<Payment>> get _events {
    final state = ref.watch(calendarProvider).monthEvents;
    return state.valueOrNull ?? {};
  }

  List<Payment> _getEventsForDay(DateTime day) {
    final dayKey = app_date_utils.AppDateUtils.getStartOfDay(day);
    return _events[dayKey] ?? [];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final notifier = ref.watch(calendarProvider);
    final dayPayments = notifier.dayEvents;
    final allEvents = _events;

    final todayPayments = _getEventsForDay(DateTime.now());
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    final tomorrowPayments = _getEventsForDay(tomorrow);
    final overduePayments = _getOverduePayments(allEvents);

    return Scaffold(
      appBar: AppBar(title: const Text('Calendario')),
      body: Column(
        children: [
          _buildSummaryHeader(
            theme,
            todayPayments.length,
            overduePayments.length,
            tomorrowPayments.length,
          ),
          // table_calendar usa la librería legacy de Material (flutter/material),
          // así que necesita un Material legacy como ancestro para sus InkWell.
          legacy.Material(
            type: legacy.MaterialType.transparency,
            child: TableCalendar(
              firstDay: DateTime(2020),
              lastDay: DateTime(2035),
              focusedDay: _focusedDay,
              selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
              calendarFormat: _calendarFormat,
              onFormatChanged: (format) {
                setState(() => _calendarFormat = format);
              },
              onDaySelected: (selectedDay, focusedDay) {
                setState(() {
                  _selectedDay = selectedDay;
                  _focusedDay = focusedDay;
                });
                notifier.loadEventsForDate(selectedDay);
              },
              onPageChanged: (focusedDay) {
                _focusedDay = focusedDay;
                _loadMonth(focusedDay);
              },
              eventLoader: _getEventsForDay,
              calendarStyle: CalendarStyle(
                todayDecoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  shape: BoxShape.circle,
                ),
                selectedDecoration: BoxDecoration(
                  color: theme.colorScheme.primary,
                  shape: BoxShape.circle,
                ),
                markerDecoration: BoxDecoration(
                  color: theme.colorScheme.primary,
                  shape: BoxShape.circle,
                ),
                markersMaxCount: 3,
              ),
              headerStyle: HeaderStyle(
                formatButtonVisible: true,
                titleCentered: true,
                formatButtonDecoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                formatButtonTextStyle: TextStyle(
                  color: theme.colorScheme.onPrimaryContainer,
                ),
              ),
              calendarBuilders: CalendarBuilders(
                markerBuilder: (context, date, events) {
                  if (events.isNotEmpty) {
                    final payment = events.first as Payment;
                    final isOverdue = app_date_utils.AppDateUtils.isOverdue(
                      payment.paymentDate,
                    );

                    return Positioned(
                      bottom: 2,
                      child: Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isOverdue ? Colors.red : Colors.orange,
                        ),
                      ),
                    );
                  }
                  return null;
                },
              ),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(child: _buildDayEvents(theme, dayPayments)),
        ],
      ),
    );
  }

  Widget _buildSummaryHeader(
    ThemeData theme,
    int todayCount,
    int overdueCount,
    int tomorrowCount,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          _summaryChip(
            theme,
            icon: Icons.today,
            label: 'Hoy',
            count: todayCount,
            color: Colors.orange,
          ),
          const SizedBox(width: 8),
          _summaryChip(
            theme,
            icon: Icons.warning_amber,
            label: 'Atrasados',
            count: overdueCount,
            color: Colors.red,
          ),
          const SizedBox(width: 8),
          _summaryChip(
            theme,
            icon: Icons.event,
            label: 'Manana',
            count: tomorrowCount,
            color: Colors.blue,
          ),
        ],
      ),
    );
  }

  Widget _summaryChip(
    ThemeData theme, {
    required IconData icon,
    required String label,
    required int count,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 16, color: color),
                const SizedBox(width: 4),
                Text(
                  count.toString(),
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(color: color),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDayEvents(
    ThemeData theme,
    AsyncValue<List<Payment>> dayPayments,
  ) {
    return dayPayments.when(
      data: (payments) {
        if (payments.isEmpty) {
          return ListView(
            children: [
              SizedBox(
                height: 120,
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.event_busy,
                        size: 40,
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: 0.3,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Sin pagos para esta fecha',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurface.withValues(
                            alpha: 0.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        }

        final formatted = app_date_utils.AppDateUtils.formatFullDate(
          _selectedDay,
        );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                'Pagos del $formatted',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: payments.length,
                itemBuilder: (context, index) {
                  final payment = payments[index];
                  final isOverdue = app_date_utils.AppDateUtils.isOverdue(
                    payment.paymentDate,
                  );
                  final isToday = app_date_utils.AppDateUtils.isToday(
                    payment.paymentDate,
                  );

                  Color eventColor;
                  if (isOverdue) {
                    eventColor = Colors.red;
                  } else if (isToday) {
                    eventColor = Colors.orange;
                  } else {
                    eventColor = Colors.blue;
                  }

                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: eventColor.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(Icons.pending, color: eventColor, size: 24),
                      ),
                      title: Text(
                        'Pago #${payment.id ?? ''}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        'Monto: ${NumberUtils.formatCurrency(payment.amount)}',
                      ),
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: eventColor.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          isOverdue ? 'Vencido' : 'Pendiente',
                          style: TextStyle(
                            color: eventColor,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 48, color: theme.colorScheme.error),
            const SizedBox(height: 8),
            Text('Error: $err'),
          ],
        ),
      ),
    );
  }

  List<Payment> _getOverduePayments(Map<DateTime, List<Payment>> events) {
    final now = DateTime.now();
    final overdue = <Payment>[];
    for (final entry in events.entries) {
      if (entry.key.isBefore(app_date_utils.AppDateUtils.getStartOfDay(now))) {
        overdue.addAll(entry.value);
      }
    }
    return overdue;
  }
}
