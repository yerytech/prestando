import 'package:flutter/material.dart';
import 'package:prestando/domain/entities/client.dart';
import 'package:prestando/domain/entities/loan.dart';
import 'package:prestando/domain/entities/receipt.dart';
import 'package:prestando/presentation/screens/backup/backup_screen.dart';
import 'package:prestando/presentation/screens/calendar/calendar_screen.dart';
import 'package:prestando/presentation/screens/clients/client_detail_screen.dart';
import 'package:prestando/presentation/screens/clients/client_form_screen.dart';
import 'package:prestando/presentation/screens/clients/client_list_screen.dart';
import 'package:prestando/presentation/screens/clients/client_select_screen.dart';
import 'package:prestando/presentation/screens/dashboard/dashboard_screen.dart';
import 'package:prestando/presentation/screens/loans/loan_detail_screen.dart';
import 'package:prestando/presentation/screens/loans/loan_form_screen.dart';
import 'package:prestando/presentation/screens/payments/payment_form_screen.dart';
import 'package:prestando/presentation/screens/receipt/receipt_screen.dart';
import 'package:prestando/presentation/screens/settings/settings_screen.dart';
import 'package:prestando/presentation/screens/splash/splash_screen.dart';

class AppRouter {
  AppRouter._();

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case '/':
        return MaterialPageRoute(
          builder: (_) => const SplashScreen(),
          settings: settings,
        );

      case '/dashboard':
        return MaterialPageRoute(
          builder: (_) => const DashboardScreen(),
          settings: settings,
        );

      case '/clients':
        return MaterialPageRoute(
          builder: (_) => const ClientListScreen(),
          settings: settings,
        );

      case '/client/new':
      case '/clients/new':
        return MaterialPageRoute(
          builder: (_) => const ClientFormScreen(),
          settings: settings,
        );

      case '/clients/edit':
        final client = settings.arguments as Client;
        return MaterialPageRoute(
          builder: (_) => ClientFormScreen(client: client),
          settings: settings,
        );

      case '/client/detail':
      case '/clients/detail':
      case '/clients/':
        final client = settings.arguments as Client;
        return MaterialPageRoute(
          builder: (_) => ClientDetailScreen(client: client),
          settings: settings,
        );

      case '/client/select':
        return MaterialPageRoute(
          builder: (_) => const ClientSelectScreen(),
          settings: settings,
        );

      case '/loan/new':
      case '/loans/new':
        final client = settings.arguments as Client?;
        return MaterialPageRoute(
          builder: (_) => LoanFormScreen(preselectedClient: client),
          settings: settings,
        );

      case '/loans/detail':
      case '/loans/':
        final loan = settings.arguments as Loan;
        return MaterialPageRoute(
          builder: (_) => LoanDetailScreen(loan: loan),
          settings: settings,
        );

      case '/payments/new':
        final args = settings.arguments as Map<String, dynamic>;
        return MaterialPageRoute(
          builder: (_) => PaymentFormScreen(
            loanId: args['loanId'] as int,
            clientName: args['clientName'] as String,
          ),
          settings: settings,
        );

      case '/receipt/':
        final receipt = settings.arguments as Receipt;
        return MaterialPageRoute(
          builder: (_) => ReceiptScreen(receipt: receipt),
          settings: settings,
        );

      case '/calendar':
        return MaterialPageRoute(
          builder: (_) => const CalendarScreen(),
          settings: settings,
        );

      case '/backup':
        return MaterialPageRoute(
          builder: (_) => const BackUpScreen(),
          settings: settings,
        );

      case '/settings':
        return MaterialPageRoute(
          builder: (_) => const SettingsScreen(),
          settings: settings,
        );

      default:
        return MaterialPageRoute(
          builder: (_) => const SplashScreen(),
          settings: settings,
        );
    }
  }

  static Map<String, dynamic> parseRouteParams(String route) {
    final parts = route.split('/');
    final params = <String, dynamic>{};
    if (parts.length > 2) {
      params['id'] = parts[2];
    }
    return params;
  }
}
