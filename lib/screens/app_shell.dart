import 'package:flutter/material.dart';
import 'dashboard_screen.dart';
import 'production_ledger_screen.dart';
import 'issue_ledger_screen.dart';
import 'reports_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});
  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int index = 0;
  final pages = const [
    DashboardScreen(),
    ProductionLedgerScreen(),
    IssueLedgerScreen(),
    ReportsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(child: IndexedStack(index: index, children: pages)),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (v) => setState(() => index = v),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.grid_view_rounded), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.bakery_dining_outlined), label: 'Production'),
          NavigationDestination(icon: Icon(Icons.local_shipping_outlined), label: 'Issues'),
          NavigationDestination(icon: Icon(Icons.description_outlined), label: 'Reports'),
        ],
      ),
    );
  }
}
