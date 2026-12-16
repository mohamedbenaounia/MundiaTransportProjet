import 'package:flutter/material.dart';
import 'package:mundiapolis_shared/mundiapolis_shared.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/common_widgets.dart';
import '../../state/app_state.dart';
import '../shared/dialogs_and_sheets.dart';
import 'admin_complaints_screen.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({
    super.key,
    required this.state,
    required this.onGoToLines,
    required this.onGoToComplaints,
  });

  final AppState state;
  final VoidCallback onGoToLines;
  final void Function({String? statusFilter}) onGoToComplaints;

  @override
  Widget build(BuildContext context) {
    final pendingCount = state.pendingComplaintsCount;
    final offlineBuses = state.buses.where((b) => !b.isGpsActive).toList();
    final latestComplaints = state.complaints.take(3).toList();

    return Column(
      children: [
        MundiapolisHeader(
          title: 'Espace Administration',
          subtitle: 'Pilotez le transport du campus',
          notificationCount: state.unreadNotificationsCount,
          onNotificationTap: () => showNotificationsSheet(context, state),
        ),
        if (state.isOffline) OfflineBanner(lastSync: state.lastSyncAt),
        Expanded(
          child: RefreshIndicator(
            onRefresh: state.refreshData,
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                if (offlineBuses.isNotEmpty) ...[
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.errorBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: AppColors.error.withValues(alpha: 0.4)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.gps_off_rounded,
                            color: AppColors.error),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Alerte : ${offlineBuses.length} bus hors ligne GPS (${offlineBuses.map((b) => b.lineNumber).join(', ')})',
                            style: const TextStyle(
                              color: AppColors.error,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                Text(
                  'Vue d\'ensemble',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontSize: 16),
                ),
                const SizedBox(height: 10),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 1.55,
                  children: [
                    _KpiCard(
                      icon: Icons.directions_bus_outlined,
                      value: '${state.lines.length}',
                      label: 'Lignes de transport',
                      iconColor: AppColors.info,
                      iconBg: AppColors.infoBg,
                      onTap: onGoToLines,
                    ),
                    _KpiCard(
                      icon: Icons.alt_route_rounded,
                      value: '${state.buses.where((b) => b.isGpsActive).length + 5}',
                      label: 'Bus en service',
                      iconColor: AppColors.success,
                      iconBg: AppColors.successBg,
                      onTap: onGoToLines,
                    ),
                    _KpiCard(
                      icon: Icons.groups_outlined,
                      value: '${state.studentsCount}',
                      label: 'Étudiants inscrits',
                      iconColor: AppColors.primary,
                      iconBg: AppColors.infoBg,
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                                '${state.studentsCount} étudiants inscrits sur ${state.zones.length} zones.'),
                          ),
                        );
                      },
                    ),
                    _KpiCard(
                      icon: Icons.warning_amber_rounded,
                      value: '$pendingCount',
                      label: 'Réclamations en attente',
                      iconColor: AppColors.warning,
                      iconBg: AppColors.warningBg,
                      highlight: pendingCount > 0,
                      onTap: () => onGoToComplaints(statusFilter: 'a_traiter'),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Text(
                  'Gérer votre espace',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontSize: 16),
                ),
                const SizedBox(height: 10),
                _QuickActionCard(
                  icon: Icons.directions_bus_rounded,
                  title: 'Gestion des transports',
                  subtitle: 'Ajouter, modifier ou supprimer une ligne',
                  onTap: onGoToLines,
                ),
                const SizedBox(height: 8),
                _QuickActionCard(
                  icon: Icons.inbox_outlined,
                  title: 'Réception des réclamations',
                  subtitle: 'Consulter et traiter les demandes',
                  onTap: () => onGoToComplaints(),
                ),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Dernières réclamations',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontSize: 16),
                    ),
                    TextButton(
                      onPressed: () => onGoToComplaints(),
                      child: const Text('Voir tout'),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                if (latestComplaints.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('Aucune réclamation récente.'),
                    ),
                  )
                else
                  for (final c in latestComplaints) ...[
                    _LatestComplaintTile(
                      complaint: c,
                      onTap: () => showComplaintTreatmentDialog(
                        context,
                        state: state,
                        complaint: c,
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.icon,
    required this.value,
    required this.label,
    required this.iconColor,
    required this.iconBg,
    required this.onTap,
    this.highlight = false,
  });

  final IconData icon;
  final String value;
  final String label;
  final Color iconColor;
  final Color iconBg;
  final VoidCallback onTap;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: highlight ? AppColors.warningBg.withValues(alpha: 0.45) : null,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: iconColor, size: 18),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  const _QuickActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppColors.infoBg,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: AppColors.primary),
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: onTap,
      ),
    );
  }
}

class _LatestComplaintTile extends StatelessWidget {
  const _LatestComplaintTile({required this.complaint, required this.onTap});

  final ComplaintModel complaint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = switch (complaint.status) {
      ComplaintStatus.aTraiter => (AppColors.warning, AppColors.warningBg),
      ComplaintStatus.enCours => (AppColors.info, AppColors.infoBg),
      ComplaintStatus.resolue => (AppColors.success, AppColors.successBg),
    };

    return Card(
      child: ListTile(
        onTap: onTap,
        title: Text(
          complaint.type,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
        ),
        subtitle: Text(
          '${complaint.lineNumber} · ${complaint.authorName}',
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
        trailing: StatusBadge(
          label: complaint.status.label,
          foreground: fg,
          background: bg,
        ),
      ),
    );
  }
}
