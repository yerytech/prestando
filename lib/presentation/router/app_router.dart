import 'package:flutter/material.dart';
import 'package:prestando/domain/entities/client.dart';
import 'package:prestando/domain/entities/loan.dart';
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
import 'package:prestando/presentation/screens/receipt/receipt_list_screen.dart';
import 'package:prestando/presentation/screens/receipt/receipt_screen.dart';
import 'package:prestando/presentation/screens/settings/settings_screen.dart';
import 'package:prestando/presentation/screens/splash/splash_screen.dart';

final RouteObserver<PageRoute<dynamic>> routeObserver =
    RouteObserver<PageRoute<dynamic>>();

class AppRouter {
  AppRouter._();

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    final routeName = settings.name ?? '/';

    if (routeName == '/' || routeName == '/splash') {
      return MaterialPageRoute(
        builder: (_) => const SplashScreen(),
        settings: settings,
      );
    }

    if (routeName == '/dashboard') {
      return MaterialPageRoute(
        builder: (_) => const DashboardScreen(),
        settings: settings,
      );
    }

    if (routeName == '/clients') {
      return MaterialPageRoute(
        builder: (_) => const ClientListScreen(),
        settings: settings,
      );
    }

    if (routeName == '/client/new' || routeName == '/clients/new') {
      return MaterialPageRoute(
        builder: (_) => const ClientFormScreen(),
        settings: settings,
      );
    }

    if (routeName == '/clients/edit') {
      final client = settings.arguments as Client;
      return MaterialPageRoute(
        builder: (_) => ClientFormScreen(client: client),
        settings: settings,
      );
    }

    if (routeName == '/client/detail' ||
        routeName == '/clients/detail' ||
        routeName == '/clients/') {
      final client = settings.arguments as Client;
      return MaterialPageRoute(
        builder: (_) => ClientDetailScreen(client: client),
        settings: settings,
      );
    }

    if (routeName == '/client/select') {
      return MaterialPageRoute(
        builder: (_) => const ClientSelectScreen(),
        settings: settings,
      );
    }

    if (routeName == '/client/new/loan' || routeName == '/clients/new/loan') {
      final client = settings.arguments as Client?;
      return MaterialPageRoute(
        builder: (_) => LoanFormScreen(preselectedClient: client),
        settings: settings,
      );
    }

    if (routeName == '/loan/new' || routeName == '/loans/new') {
      final client = settings.arguments as Client?;
      return MaterialPageRoute(
        builder: (_) => LoanFormScreen(preselectedClient: client),
        settings: settings,
      );
    }

    if (routeName == '/loan/detail' ||
        routeName == '/loans/detail' ||
        routeName == '/loans/') {
      final loan = settings.arguments as Loan;
      return MaterialPageRoute(
        builder: (_) => LoanDetailScreen(loan: loan),
        settings: settings,
      );
    }

    if (routeName == '/payment/new' || routeName == '/payments/new') {
      final args = settings.arguments;
      if (args is Loan) {
        return MaterialPageRoute(
          builder: (_) => PaymentFormScreen(
            loanId: args.id!,
            clientName: '',
          ),
          settings: settings,
        );
      }
      final map = args as Map<String, dynamic>;
      return MaterialPageRoute(
        builder: (_) => PaymentFormScreen(
          loanId: map['loanId'] as int,
          clientName: map['clientName'] as String,
        ),
        settings: settings,
      );
    }

    if (routeName == '/receipts') {
      return MaterialPageRoute(
        builder: (_) => const ReceiptListScreen(),
        settings: settings,
      );
    }

    if (routeName.startsWith('/receipt/')) {
      final paymentId = int.tryParse(routeName.split('/').last) ?? 0;
      return MaterialPageRoute(
        builder: (_) => ReceiptScreen(paymentId: paymentId),
        settings: settings,
      );
    }

    if (routeName == '/calendar') {
      return MaterialPageRoute(
        builder: (_) => const CalendarScreen(),
        settings: settings,
      );
    }

    if (routeName == '/backup') {
      return MaterialPageRoute(
        builder: (_) => const BackUpScreen(),
        settings: settings,
      );
    }

    if (routeName == '/settings') {
      return MaterialPageRoute(
        builder: (_) => const SettingsScreen(),
        settings: settings,
      );
    }

    return MaterialPageRoute(
      builder: (_) => const SplashScreen(),
      settings: settings,
    );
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
