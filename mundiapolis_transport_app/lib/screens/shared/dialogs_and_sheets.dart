import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../services/local_seed_cache.dart';
import '../../state/app_state.dart';

Future<void> showNotificationsSheet(BuildContext context, AppState state) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.6,
      maxChildSize: 0.9,
      builder: (_, scrollCtrl) => AnimatedBuilder(
        animation: state,
        builder: (_, _) {
          final list = state.notifications;
          return Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.notifications_active_outlined,
                        color: AppColors.primary),
                    const SizedBox(width: 8),
                    Text(
                      'Notifications',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const Divider(),
                if (list.isEmpty)
                  const Expanded(
                    child: Center(
                      child: Text('Aucune notification pour le moment.'),
                    ),
                  )
                else
                  Expanded(
                    child: ListView.separated(
                      controller: scrollCtrl,
                      itemCount: list.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (_, i) {
                        final n = list[i];
                        return Card(
                          color: n.isRead
                              ? AppColors.surface
                              : AppColors.infoBg.withValues(alpha: 0.45),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: n.type == 'alert'
                                  ? AppColors.errorBg
                                  : AppColors.infoBg,
                              child: Icon(
                                n.type == 'alert'
                                    ? Icons.warning_amber_rounded
                                    : n.type == 'complaint'
                                        ? Icons.chat_bubble_outline_rounded
                                        : Icons.directions_bus_rounded,
                                color: n.type == 'alert'
                                    ? AppColors.error
                                    : AppColors.primary,
                                size: 20,
                              ),
                            ),
                            title: Text(
                              n.title,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700, fontSize: 13),
                            ),
                            subtitle: Text(
                              n.body,
                              style: const TextStyle(fontSize: 12),
                            ),
                            trailing: n.isRead
                                ? null
                                : TextButton(
                                    onPressed: () =>
                                        state.markNotificationRead(n.id),
                                    child: const Text('Lu'),
                                  ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    ),
  );
}

Future<void> showChangePasswordDialog(
    BuildContext context, AppState state) async {
  final oldCtrl = TextEditingController();
  final newCtrl = TextEditingController();
  String? errorText;
  bool loading = false;

  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        title: const Text('Changer le mot de passe'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: oldCtrl,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Mot de passe actuel',
                prefixIcon: Icon(Icons.lock_outline),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: newCtrl,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Nouveau mot de passe (min. 6 car.)',
                prefixIcon: Icon(Icons.lock_reset_rounded),
              ),
            ),
            if (errorText != null) ...[
              const SizedBox(height: 8),
              Text(
                errorText!,
                style: const TextStyle(color: AppColors.error, fontSize: 12),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: loading ? null : () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: loading
                ? null
                : () async {
                    setState(() {
                      loading = true;
                      errorText = null;
                    });
                    try {
                      await state.repository.changePassword(
                        userId: state.currentUser!.id,
                        oldPassword: oldCtrl.text,
                        newPassword: newCtrl.text,
                      );
                      if (ctx.mounted) Navigator.pop(ctx);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content:
                                Text('Mot de passe mis à jour avec succès.'),
                          ),
                        );
                      }
                    } on AuthException catch (e) {
                      setState(() {
                        errorText = e.message;
                        loading = false;
                      });
                    }
                  },
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    ),
  );
}

Future<void> showHelpSupportSheet(BuildContext context) async {
  await showModalBottomSheet<void>(
    context: context,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.help_outline_rounded, color: AppColors.primary),
              const SizedBox(width: 8),
              Text('Aide et support',
                  style: Theme.of(context).textTheme.titleMedium),
              const Spacer(),
              IconButton(
                onPressed: () => Navigator.pop(ctx),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
          const Divider(),
          const SizedBox(height: 8),
          const _FaqItem(
            question: 'Horaires du transport universitaire',
            answer:
                'Aller (matin) : 06:00 à 09:00 · Pause campus : 09:00 à 17:00 · Retour (soir) : 17:00 à 20:00.',
          ),
          const SizedBox(height: 10),
          const _FaqItem(
            question: 'Que faire en cas de retard ou d\'objet oublié ?',
            answer:
                'Utilisez l\'onglet Réclamation pour envoyer un signalement. Vous recevrez un numéro de suivi et pourrez consulter la réponse de l\'administration dans votre profil.',
          ),
          const SizedBox(height: 10),
          const _FaqItem(
            question: 'Contact service transport Mundiapolis',
            answer:
                'transport@mundiapolis.ma · Campus Nouaceur, Casablanca · +212 522 00 00 00',
          ),
          const SizedBox(height: 16),
        ],
      ),
    ),
  );
}

class _FaqItem extends StatelessWidget {
  const _FaqItem({required this.question, required this.answer});

  final String question;
  final String answer;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            question,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
          ),
          const SizedBox(height: 4),
          Text(
            answer,
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

Future<bool> showDeleteConfirmationDialog(
  BuildContext context, {
  required String title,
  required String message,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Annuler'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.error),
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Supprimer'),
        ),
      ],
    ),
  );
  return result ?? false;
}

class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key, this.lastSync});
  final DateTime? lastSync;

  @override
  Widget build(BuildContext context) {
    final timeStr = lastSync == null
        ? 'données locales'
        : '${lastSync!.hour.toString().padLeft(2, '0')}:${lastSync!.minute.toString().padLeft(2, '0')}';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      color: AppColors.warningBg,
      child: Row(
        children: [
          const Icon(Icons.cloud_off_rounded,
              size: 16, color: AppColors.warning),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Mode hors ligne / local — Derniers horaires affichés ($timeStr)',
              style: const TextStyle(
                color: AppColors.warning,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class MiniProfileBadge extends StatelessWidget {
  const MiniProfileBadge({
    super.key,
    required this.initials,
    required this.name,
    required this.subtitle,
  });

  final String initials;
  final String name;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: AppColors.infoBg,
              child: Text(
                initials,
                style: const TextStyle(
                  color: AppColors.info,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Bonjour,',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    name,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
