import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/common_widgets.dart';
import '../../state/app_state.dart';
import '../shared/dialogs_and_sheets.dart';
import 'change_stop_screen.dart';
import 'submit_complaint_screen.dart';

class StudentProfileScreen extends StatelessWidget {
  const StudentProfileScreen({super.key, required this.state});
  final AppState state;

  Future<void> _editName(BuildContext context) async {
    final ctrl = TextEditingController(text: state.currentUser?.name ?? '');
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Modifier mon profil'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(
            labelText: 'Nom complet',
            prefixIcon: Icon(Icons.person_outline_rounded),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () async {
              final name = ctrl.text.trim();
              if (name.isEmpty) return;
              await state.updateProfileName(name);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Se déconnecter'),
        content: const Text('Voulez-vous vraiment vous déconnecter ?'),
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
    final zoneName = state.currentUserZone?.name ?? 'Zone Azhar';
    final stopName = state.currentUserStop?.name ?? 'Tanwir';
    final myComplaintsCount =
        state.complaints.where((c) => c.authorId == user.id).length;
    final favLine = state.lines
            .where((l) => l.id == state.selectedTrackingLineId)
            .firstOrNull
            ?.number
            .replaceFirst('Transport ', '') ??
        'N01';

    return Column(
      children: [
        MundiapolisHeader(
          title: 'Mon profil',
          subtitle: 'Gérez vos informations',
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
                      CircleAvatar(
                        radius: 26,
                        backgroundColor: AppColors.infoBg,
                        child: Text(
                          user.initials,
                          style: const TextStyle(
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
                              'Étudiant · Université Mundiapolis',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Modifier',
                        onPressed: () => _editName(context),
                        icon: const Icon(Icons.edit_outlined,
                            color: AppColors.primary),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Informations personnelles',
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
                      leading: const Icon(Icons.mail_outline_rounded,
                          color: AppColors.primary),
                      title: const Text('E-mail universitaire',
                          style: TextStyle(
                              fontSize: 12, color: AppColors.textSecondary)),
                      subtitle: Text(
                        user.email,
                        style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                            color: AppColors.textPrimary),
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.location_on_outlined,
                          color: AppColors.primary),
                      title: const Text('Point de départ habituel',
                          style: TextStyle(
                              fontSize: 12, color: AppColors.textSecondary)),
                      subtitle: Text(
                        '$zoneName · $stopName',
                        style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                            color: AppColors.textPrimary),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => ChangeStopScreen(state: state),
                        ),
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.badge_outlined,
                          color: AppColors.primary),
                      title: const Text('N° étudiant',
                          style: TextStyle(
                              fontSize: 12, color: AppColors.textSecondary)),
                      subtitle: Text(
                        user.studentNumber.isEmpty
                            ? '2024-0892'
                            : user.studentNumber,
                        style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                            color: AppColors.textPrimary),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _StatMiniCard(
                      value: '${user.tripsCount}',
                      label: 'Trajets',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _StatMiniCard(
                      value: favLine,
                      label: 'Ligne favorite',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _StatMiniCard(
                      value: '$myComplaintsCount',
                      label: 'Réclamations',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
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
                      leading: const Icon(Icons.chat_bubble_outline_rounded),
                      title: const Text('Mes réclamations',
                          style: TextStyle(fontSize: 14)),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              StudentComplaintsHistoryScreen(state: state),
                        ),
                      ),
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

class _StatMiniCard extends StatelessWidget {
  const _StatMiniCard({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
