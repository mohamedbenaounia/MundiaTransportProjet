import 'package:flutter/material.dart';
import 'package:mundiapolis_shared/mundiapolis_shared.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/common_widgets.dart';
import '../../state/app_state.dart';
import '../shared/dialogs_and_sheets.dart';

class AdminProfileScreen extends StatelessWidget {
  const AdminProfileScreen({
    super.key,
    required this.state,
    required this.onGoToResolvedComplaints,
  });

  final AppState state;
  final VoidCallback onGoToResolvedComplaints;

  Future<void> _showAuditLogs(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.security_rounded, color: AppColors.primary),
                const SizedBox(width: 8),
                Text('Journal d\'audit',
                    style: Theme.of(context).textTheme.titleMedium),
                const Spacer(),
                IconButton(
                  onPressed: () => Navigator.pop(ctx),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const Divider(),
            Expanded(
              child: ListView.separated(
                itemCount: state.auditLogs.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (_, i) {
                  final log = state.auditLogs[i];
                  return ListTile(
                    leading: const Icon(Icons.history_rounded,
                        color: AppColors.primary),
                    title: Text(log.action,
                        style: const TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 13)),
                    subtitle: Text('${log.target} · ${log.actorEmail}',
                        style: const TextStyle(fontSize: 11)),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Se déconnecter'),
        content: const Text(
            'Voulez-vous vraiment quitter l\'espace Administration ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Se déconnecter'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await state.logout();
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = state.currentUser!;
    final pendingCount = state.complaints
        .where((c) => c.status == ComplaintStatus.aTraiter)
        .length;

    return Column(
      children: [
        MundiapolisHeader(
          title: 'Mon profil',
          subtitle: 'Gérez votre compte administrateur',
          notificationCount: state.unreadNotificationsCount,
          onNotificationTap: () => showNotificationsSheet(context, state),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      const CircleAvatar(
                        radius: 26,
                        backgroundColor: AppColors.infoBg,
                        child: Text(
                          'AD',
                          style: TextStyle(
                            color: AppColors.info,
                            fontWeight: FontWeight.w800,
                            fontSize: 18,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 2),
                            const Text(
                              'Transport · Université Mundiapolis',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            Text(
                              user.email,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _AdminStatBox(
                      value: '${state.lines.length}',
                      label: 'Lignes',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _AdminStatBox(
                      value: '${state.zones.length}',
                      label: 'Zones',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _AdminStatBox(
                      value: '$pendingCount',
                      label: 'En attente',
                      highlight: pendingCount > 0,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                'Paramètres',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontSize: 15),
              ),
              const SizedBox(height: 8),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.notifications_none_rounded),
                      title: const Text('Notifications',
                          style: TextStyle(fontSize: 14)),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => showNotificationsSheet(context, state),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.lock_outline_rounded),
                      title: const Text('Changer le mot de passe',
                          style: TextStyle(fontSize: 14)),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => showChangePasswordDialog(context, state),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.check_circle_outline_rounded),
                      title: const Text('Réclamations traitées',
                          style: TextStyle(fontSize: 14)),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: onGoToResolvedComplaints,
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.history_rounded),
                      title: const Text('Journal d\'audit',
                          style: TextStyle(fontSize: 14)),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => _showAuditLogs(context),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.help_outline_rounded),
                      title: const Text('Aide et support',
                          style: TextStyle(fontSize: 14)),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => showHelpSupportSheet(context),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              AppSecondaryButton(
                label: 'Se déconnecter',
                icon: Icons.logout_rounded,
                foregroundColor: AppColors.error,
                borderColor: AppColors.error.withValues(alpha: 0.45),
                onPressed: () => _confirmLogout(context),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AdminStatBox extends StatelessWidget {
  const _AdminStatBox({
    required this.value,
    required this.label,
    this.highlight = false,
  });

  final String value;
  final String label;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: highlight ? AppColors.warningBg : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: highlight ? AppColors.warning : AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                color: highlight ? AppColors.warning : AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
