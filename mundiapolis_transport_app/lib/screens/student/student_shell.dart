import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../state/app_state.dart';
import 'bus_tracking_screen.dart';
import 'student_home_screen.dart';
import 'student_profile_screen.dart';
import 'submit_complaint_screen.dart';

class StudentShell extends StatefulWidget {
  const StudentShell({super.key, required this.state});
  final AppState state;

  @override
  State<StudentShell> createState() => _StudentShellState();
}

class _StudentShellState extends State<StudentShell> {
  int _tabIndex = 0;
  String? _complaintLineId;

  @override
  Widget build(BuildContext context) {
    final pages = [
      StudentHomeScreen(
        state: widget.state,
        onSelectLineForTracking: (lineId) {
          widget.state.selectTrackingLine(lineId);
          setState(() => _tabIndex = 1);
        },
      ),
      BusTrackingScreen(
        state: widget.state,
        onChangeRoute: () => setState(() => _tabIndex = 0),
        onReportProblem: (lineId) {
          setState(() {
            _complaintLineId = lineId;
            _tabIndex = 2;
          });
        },
      ),
      SubmitComplaintScreen(
        state: widget.state,
        initialLineId: _complaintLineId,
      ),
      StudentProfileScreen(state: widget.state),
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
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded, color: AppColors.primary),
            label: 'Accueil',
          ),
          NavigationDestination(
            icon: Icon(Icons.directions_bus_outlined),
            selectedIcon:
                Icon(Icons.directions_bus_rounded, color: AppColors.primary),
            label: 'Trajets',
          ),
          NavigationDestination(
            icon: Icon(Icons.report_problem_outlined),
            selectedIcon:
                Icon(Icons.report_problem_rounded, color: AppColors.primary),
            label: 'Réclamation',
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
