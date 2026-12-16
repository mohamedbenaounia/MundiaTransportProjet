import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../state/app_state.dart';
import 'admin_complaints_screen.dart';
import 'admin_dashboard_screen.dart';
import 'admin_lines_screen.dart';
import 'admin_profile_screen.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key, required this.state});
  final AppState state;

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _tabIndex = 0;
  String? _complaintsFilter;

  @override
  Widget build(BuildContext context) {
    final pages = [
      AdminDashboardScreen(
        state: widget.state,
        onGoToLines: () => setState(() => _tabIndex = 1),
        onGoToComplaints: ({String? statusFilter}) {
          setState(() {
            _complaintsFilter = statusFilter ?? 'all';
            _tabIndex = 2;
          });
        },
      ),
      AdminLinesScreen(state: widget.state),
      AdminComplaintsScreen(
        state: widget.state,
        initialFilter: _complaintsFilter,
      ),
      AdminProfileScreen(
        state: widget.state,
        onGoToResolvedComplaints: () {
          setState(() {
            _complaintsFilter = 'resolue';
            _tabIndex = 2;
          });
        },
      ),
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: IndexedStack(index: _tabIndex, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        backgroundColor: AppColors.surface,
        indicatorColor: AppColors.infoBg,
        onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon:
                Icon(Icons.dashboard_rounded, color: AppColors.primary),
            label: 'Tableau',
          ),
          NavigationDestination(
            icon: Icon(Icons.directions_bus_outlined),
            selectedIcon:
                Icon(Icons.directions_bus_rounded, color: AppColors.primary),
            label: 'Lignes',
          ),
          NavigationDestination(
            icon: Icon(Icons.chat_bubble_outline_rounded),
            selectedIcon:
                Icon(Icons.chat_bubble_rounded, color: AppColors.primary),
            label: 'Réclamations',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded, color: AppColors.primary),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}
