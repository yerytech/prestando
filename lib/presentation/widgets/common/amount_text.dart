import 'package:material_ui/material_ui.dart';
import 'package:prestando/core/utils/number_utils.dart';

class AmountText extends StatelessWidget {
  final double amount;
  final bool colorEncode;
  final double? fontSize;
  final FontWeight? fontWeight;

  const AmountText({
    super.key,
    required this.amount,
    this.colorEncode = false,
    this.fontSize,
    this.fontWeight,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    Color? color;
    if (colorEncode) {
      if (amount < 0) {
        color = theme.colorScheme.error;
      } else if (amount > 0) {
        color = Colors.green;
      }
    }

    return Text(
      NumberUtils.formatCurrency(amount),
      style: theme.textTheme.bodyMedium?.copyWith(
        color: color,
        fontSize: fontSize,
        fontWeight: fontWeight,
      ),
    );
  }
}
