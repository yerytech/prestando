import 'package:intl/intl.dart';
import '../constants/app_constants.dart';

class NumberUtils {
  NumberUtils._();

  static final NumberFormat _currencyFormat = NumberFormat.currency(
    symbol: AppConstants.currencySymbol,
    decimalDigits: 2,
    locale: 'es_DO',
  );

  static final NumberFormat _numberFormat = NumberFormat('#,##0.00', 'es_DO');
  static final NumberFormat _integerFormat = NumberFormat('#,##0', 'es_DO');
  static final NumberFormat _percentFormat = NumberFormat('0.0#%', 'es_DO');

  static String formatCurrency(double amount) => _currencyFormat.format(amount);
  static String formatNumber(double amount) => _numberFormat.format(amount);
  static String formatInteger(int number) => _integerFormat.format(number);
  static String formatPercent(double percent) => _percentFormat.format(percent / 100);

  static double parseCurrency(String value) {
    try {
      return _numberFormat.parse(value).toDouble();
    } catch (_) {
      try {
        return double.parse(value.replaceAll(RegExp(r'[^0-9.]'), ''));
      } catch (_) {
        return 0.0;
      }
    }
  }

  static String formatCompact(double amount) {
    if (amount >= 1000000) {
      return '${(amount / 1000000).toStringAsFixed(1)}M';
    } else if (amount >= 1000) {
      return '${(amount / 1000).toStringAsFixed(1)}K';
    }
    return _integerFormat.format(amount);
  }
}
