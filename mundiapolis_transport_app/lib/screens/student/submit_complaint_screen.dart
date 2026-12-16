import 'package:flutter/material.dart';
import 'package:mundiapolis_shared/mundiapolis_shared.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/common_widgets.dart';
import '../../state/app_state.dart';
import '../shared/dialogs_and_sheets.dart';

class SubmitComplaintScreen extends StatefulWidget {
  const SubmitComplaintScreen({
    super.key,
    required this.state,
    this.initialLineId,
  });

  final AppState state;
  final String? initialLineId;

  @override
  State<SubmitComplaintScreen> createState() => _SubmitComplaintScreenState();
}

class _SubmitComplaintScreenState extends State<SubmitComplaintScreen> {
  static const List<String> _complaintTypes = [
    'Retard de transport',
    'Changement de trajet',
    'Objet oublié',
    'Problème de conduite / confort',
    'Autre',
  ];

  String? _selectedLineId;
  String? _selectedType;
  final _descCtrl = TextEditingController();
  String? _photoName;
  bool _submitting = false;
  String? _validationError;

  @override
  void initState() {
    super.initState();
    _selectedLineId = widget.initialLineId;
  }

  @override
  void didUpdateWidget(covariant SubmitComplaintScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialLineId != null &&
        widget.initialLineId != oldWidget.initialLineId) {
      _selectedLineId = widget.initialLineId;
    }
  }

  @override
  void dispose() {
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    final desc = _descCtrl.text.trim();
    if (_selectedLineId == null || _selectedType == null || desc.length < 5) {
      setState(() {
        _validationError =
            'Sélectionnez une ligne, un type et décrivez votre problème (min. 5 caractères).';
      });
      return;
    }
    setState(() {
      _validationError = null;
      _submitting = true;
    });

    try {
      final line = widget.state.lines
          .where((l) => l.id == _selectedLineId)
          .firstOrNull;
      final created = await widget.state.submitComplaint(
        lineId: _selectedLineId!,
        lineNumber: line?.number ?? _selectedLineId!,
        type: _selectedType!,
        description: desc,
        photoName: _photoName,
      );
      if (!mounted) return;
      _descCtrl.clear();
      setState(() {
        _selectedType = null;
        _photoName = null;
      });

      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          icon: const Icon(Icons.check_circle_rounded,
              color: AppColors.success, size: 44),
          title: const Text('Réclamation envoyée'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Votre demande a bien été transmise à l\'administration.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              StatusBadge(
                label: 'N° de suivi : ${created.trackingCode}',
                foreground: AppColors.info,
                background: AppColors.infoBg,
              ),
            ],
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Compris'),
            ),
          ],
        ),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lines = widget.state.lines;

    return Column(
      children: [
        MundiapolisHeader(
          title: 'Espace de réclamation',
          subtitle: 'Nous sommes là pour améliorer votre expérience',
          notificationCount: widget.state.unreadNotificationsCount,
          onNotificationTap: () =>
              showNotificationsSheet(context, widget.state),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              Text(
                'Réclamation',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 4),
              Text(
                'Décrivez le problème rencontré pendant votre trajet.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.edit_note_rounded,
                              color: AppColors.primary),
                          SizedBox(width: 8),
                          Text(
                            'Votre demande',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Transport concerné',
                        style: TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 13),
                      ),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<String>(
                        initialValue:
                            lines.any((l) => l.id == _selectedLineId)
                                ? _selectedLineId
                                : null,
                        hint: const Text('Sélectionner une ligne'),
                        items: [
                          for (final l in lines)
                            DropdownMenuItem(
                              value: l.id,
                              child: Text('${l.number} · ${l.zoneName}'),
                            ),
                        ],
                        onChanged: _submitting
                            ? null
                            : (v) => setState(() => _selectedLineId = v),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Type de réclamation',
                        style: TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 13),
                      ),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<String>(
                        initialValue: _selectedType,
                        hint: const Text('Retard / Trajet / Autre'),
                        items: [
                          for (final t in _complaintTypes)
                            DropdownMenuItem(value: t, child: Text(t)),
                        ],
                        onChanged: _submitting
                            ? null
                            : (v) => setState(() => _selectedType = v),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Description',
                        style: TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 13),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _descCtrl,
                        enabled: !_submitting,
                        maxLines: 4,
                        decoration: const InputDecoration(
                          hintText: 'Expliquez votre problème...',
                          alignLabelWithHint: true,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          OutlinedButton.icon(
                            onPressed: _submitting
                                ? null
                                : () {
                                    setState(() {
                                      _photoName = _photoName == null
                                          ? 'justificatif_trajet.jpg'
                                          : null;
                                    });
                                  },
                            icon: const Icon(Icons.attach_file_rounded,
                                size: 16),
                            label: Text(_photoName == null
                                ? 'Joindre une photo (optionnel)'
                                : 'Retirer : $_photoName'),
                          ),
                        ],
                      ),
                      if (_validationError != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          _validationError!,
                          style: const TextStyle(
                            color: AppColors.error,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              AppPrimaryButton(
                label: 'Envoyer la réclamation',
                isLoading: _submitting,
                onPressed: _submit,
              ),
              const SizedBox(height: 8),
              const Center(
                child: Text(
                  'Votre demande sera transmise à l\'administration.',
                  style:
                      TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class StudentComplaintsHistoryScreen extends StatelessWidget {
  const StudentComplaintsHistoryScreen({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final userId = state.currentUser?.id;
    final myComplaints = state.complaints
        .where((c) => c.authorId == userId)
        .toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const MundiapolisHeader(
            showBack: true,
            title: 'Mes réclamations',
            subtitle: 'Suivi et réponses de l\'administration',
          ),
          Expanded(
            child: myComplaints.isEmpty
                ? const Center(
                    child: Text('Vous n\'avez envoyé aucune réclamation.'),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    itemCount: myComplaints.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, i) {
                      final c = myComplaints[i];
                      final (fg, bg) = switch (c.status) {
                        ComplaintStatus.aTraiter => (
                            AppColors.warning,
                            AppColors.warningBg
                          ),
                        ComplaintStatus.enCours => (
                            AppColors.info,
                            AppColors.infoBg
                          ),
                        ComplaintStatus.resolue => (
                            AppColors.success,
                            AppColors.successBg
                          ),
                      };
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    c.trackingCode,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  const Spacer(),
                                  StatusBadge(
                                    label: c.status.label,
                                    foreground: fg,
                                    background: bg,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '${c.type} · ${c.lineNumber}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                c.description,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              if (c.adminResponse.isNotEmpty) ...[
                                const SizedBox(height: 10),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: AppColors.infoBg
                                        .withValues(alpha: 0.6),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    'Réponse admin : ${c.adminResponse}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.info,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
