import 'package:material_ui/material_ui.dart';

class StatusBadge extends StatelessWidget {
  final String status;

  const StatusBadge({super.key, required this.status});

  Color _color() {
    switch (status.toLowerCase()) {
      case 'active':
        return Colors.blue;
      case 'paid':
        return Colors.green;
      case 'overdue':
        return Colors.orange;
      case 'defaulted':
        return Colors.red;
      case 'cancelled':
        return Colors.grey;
      default:
        return Colors.grey;
    }
  }

  String _label() {
    switch (status.toLowerCase()) {
      case 'active':
        return 'Activo';
      case 'paid':
        return 'Pagado';
      case 'overdue':
        return 'Vencido';
      case 'defaulted':
        return 'Moroso';
      case 'cancelled':
        return 'Cancelado';
      default:
        return status;
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _color();
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        _label(),
        style: theme.textTheme.labelSmall?.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
