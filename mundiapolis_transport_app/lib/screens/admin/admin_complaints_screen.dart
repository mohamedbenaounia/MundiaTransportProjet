import 'package:flutter/material.dart';
import 'package:mundiapolis_shared/mundiapolis_shared.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/common_widgets.dart';
import '../../state/app_state.dart';
import '../shared/dialogs_and_sheets.dart';

Future<void> showComplaintTreatmentDialog(
  BuildContext context, {
  required AppState state,
  required ComplaintModel complaint,
}) async {
  ComplaintStatus selectedStatus = complaint.status;
  final responseCtrl = TextEditingController(text: complaint.adminResponse);
  bool saving = false;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.md,
          MediaQuery.viewInsetsOf(ctx).bottom + AppSpacing.md,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  StatusBadge(
                    label: complaint.trackingCode,
                    foreground: AppColors.info,
                    background: AppColors.infoBg,
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.pop(ctx),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                '${complaint.type} · ${complaint.lineNumber}',
                style:
                    const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                'Par ${complaint.authorName} (${complaint.authorEmail}) · ${_formatDate(complaint.createdAt)}',
                style: const TextStyle(
                    fontSize: 12, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  complaint.description,
                  style: const TextStyle(fontSize: 13),
                ),
              ),
              if (complaint.photoName != null) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.attach_file_rounded,
                        size: 16, color: AppColors.primary),
                    const SizedBox(width: 6),
                    Text(
                      'Pièce jointe : ${complaint.photoName}',
                      style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 14),
              const Text(
                'Statut du traitement',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                children: [
                  for (final s in ComplaintStatus.values)
                    ChoiceChip(
                      label: Text(s.label),
                      selected: selectedStatus == s,
                      selectedColor: AppColors.primary,
                      labelStyle: TextStyle(
                        color: selectedStatus == s
                            ? Colors.white
                            : AppColors.textPrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                      onSelected: (_) => setState(() => selectedStatus = s),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              const Text(
                'Réponse à l\'étudiant',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: responseCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  hintText: 'Saisissez votre réponse ou action corrective...',
                ),
              ),
              const SizedBox(height: 16),
              AppPrimaryButton(
                label: 'Enregistrer le traitement',
                isLoading: saving,
                onPressed: () async {
                  setState(() => saving = true);
                  await state.updateComplaint(
                    complaintId: complaint.id,
                    status: selectedStatus,
                    adminResponse: responseCtrl.text.trim(),
                  );
                  if (ctx.mounted) Navigator.pop(ctx);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                            'Réclamation ${complaint.trackingCode} mise à jour (${selectedStatus.label}).'),
                      ),
                    );
                  }
                },
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

String _formatDate(DateTime dt) {
  final local = dt.toLocal();
  final d = local.day.toString().padLeft(2, '0');
  final m = local.month.toString().padLeft(2, '0');
  final h = local.hour.toString().padLeft(2, '0');
  final min = local.minute.toString().padLeft(2, '0');
  return '$d/$m/${local.year} à $h:$min';
}

class AdminComplaintsScreen extends StatefulWidget {
  const AdminComplaintsScreen({
    super.key,
    required this.state,
    this.initialFilter,
  });

  final AppState state;
  final String? initialFilter;

  @override
  State<AdminComplaintsScreen> createState() => _AdminComplaintsScreenState();
}

class _AdminComplaintsScreenState extends State<AdminComplaintsScreen> {
  String _filter = 'all';

  @override
  void initState() {
    super.initState();
    _filter = widget.initialFilter ?? 'all';
  }

  @override
  void didUpdateWidget(covariant AdminComplaintsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialFilter != null &&
        widget.initialFilter != oldWidget.initialFilter) {
      _filter = widget.initialFilter!;
    }
  }

  @override
  Widget build(BuildContext context) {
    final all = widget.state.complaints;
    final filtered = _filter == 'all'
        ? all
        : all.where((c) => c.status.code == _filter).toList();
    final pendingCount =
        all.where((c) => c.status == ComplaintStatus.aTraiter).length;

    return Column(
      children: [
        MundiapolisHeader(
          title: 'Réclamations',
          subtitle: 'Réception des réclamations',
          notificationCount: widget.state.unreadNotificationsCount,
          onNotificationTap: () =>
              showNotificationsSheet(context, widget.state),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _FilterChipItem(
                      label: 'Toutes',
                      selected: _filter == 'all',
                      onTap: () => setState(() => _filter = 'all'),
                    ),
                    const SizedBox(width: 8),
                    _FilterChipItem(
                      label: 'À traiter',
                      selected: _filter == 'a_traiter',
                      onTap: () => setState(() => _filter = 'a_traiter'),
                    ),
                    const SizedBox(width: 8),
                    _FilterChipItem(
                      label: 'En cours',
                      selected: _filter == 'en_cours',
                      onTap: () => setState(() => _filter = 'en_cours'),
                    ),
                    const SizedBox(width: 8),
                    _FilterChipItem(
                      label: 'Résolues',
                      selected: _filter == 'resolue',
                      onTap: () => setState(() => _filter = 'resolue'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '$pendingCount réclamation${pendingCount > 1 ? 's' : ''} en attente',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 10),
              if (filtered.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Column(
                      children: [
                        Icon(Icons.inbox_outlined,
                            size: 40, color: AppColors.textSecondary),
                        SizedBox(height: 8),
                        Text(
                          'Aucune réclamation dans cette catégorie.',
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                )
              else
                for (final c in filtered) ...[
                  _AdminComplaintCard(
                    complaint: c,
                    onConsult: () => showComplaintTreatmentDialog(
                      context,
                      state: widget.state,
                      complaint: c,
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
            ],
          ),
        ),
      ],
    );
  }
}

class _FilterChipItem extends StatelessWidget {
  const _FilterChipItem({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      selectedColor: AppColors.headerDark,
      labelStyle: TextStyle(
        color: selected ? Colors.white : AppColors.textPrimary,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
      onSelected: (_) => onTap(),
    );
  }
}

class _AdminComplaintCard extends StatelessWidget {
  const _AdminComplaintCard({
    required this.complaint,
    required this.onConsult,
  });

  final ComplaintModel complaint;
  final VoidCallback onConsult;

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = switch (complaint.status) {
      ComplaintStatus.aTraiter => (AppColors.warning, AppColors.warningBg),
      ComplaintStatus.enCours => (AppColors.info, AppColors.infoBg),
      ComplaintStatus.resolue => (AppColors.success, AppColors.successBg),
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        complaint.type,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${complaint.lineNumber} · ${complaint.authorName}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                StatusBadge(
                  label: complaint.status.label,
                  foreground: fg,
                  background: bg,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${complaint.trackingCode} · ${_formatDate(complaint.createdAt)}',
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: onConsult,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 40),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text(
                  'Consulter',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
