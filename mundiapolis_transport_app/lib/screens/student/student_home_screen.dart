import 'package:flutter/material.dart';
import 'package:mundiapolis_shared/mundiapolis_shared.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/common_widgets.dart';
import '../../state/app_state.dart';
import '../shared/dialogs_and_sheets.dart';
import 'change_stop_screen.dart';

class StudentHomeScreen extends StatelessWidget {
  const StudentHomeScreen({
    super.key,
    required this.state,
    required this.onSelectLineForTracking,
  });

  final AppState state;
  final void Function(String lineId) onSelectLineForTracking;

  @override
  Widget build(BuildContext context) {
    final user = state.currentUser!;
    final zone = state.currentUserZone;
    final stop = state.currentUserStop;
    final period = state.servicePeriod;
    final activeLines =
        state.lines.where((l) => l.status == LineStatus.active).toList();

    final primaryLineId = state.selectedTrackingLineId;
    final nextPassage = state.nextPassageForUserOnLine(primaryLineId);
    final primaryLine =
        activeLines.where((l) => l.id == primaryLineId).firstOrNull ??
            activeLines.firstOrNull;

    return Column(
      children: [
        MundiapolisHeader(
          title: 'Espace étudiant',
          subtitle: 'Votre trajet commence ici',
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
                // Report 3.7 recommendation: Aller / Pause / Retour selector
                _ServicePeriodSelector(
                  current: period,
                  onChanged: state.setServicePeriod,
                ),
                const SizedBox(height: 12),

                // Report 3.4 recommendation: Salutation + Prochain passage + Point de départ + Lignes
                MiniProfileBadge(
                  initials: user.initials,
                  name: user.name,
                  subtitle: 'Étudiant · Université Mundiapolis',
                ),
                const SizedBox(height: 12),

                if (period == ServicePeriod.pause)
                  _AbsenceOfServiceSection(state: state)
                else ...[
                  _NextPassageCard(
                    lineNumber: primaryLine?.number ?? 'Transport N01',
                    stopName: stop?.name ?? 'Tanwir',
                    time: period == ServicePeriod.morning
                        ? (nextPassage?.time ?? '07:47')
                        : (nextPassage?.returnTime ?? '17:37'),
                    isReturn: period == ServicePeriod.evening,
                  ),
                  const SizedBox(height: 12),
                  _DeparturePointCard(
                    zoneName: zone?.name ?? 'Zone Azhar',
                    stopName: stop?.name ?? 'Tanwir',
                    isReturn: period == ServicePeriod.evening,
                    onChangeTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => ChangeStopScreen(state: state),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        period == ServicePeriod.morning
                            ? 'Lignes disponibles'
                            : 'Trajets de retour',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontSize: 16),
                      ),
                      if (period == ServicePeriod.evening)
                        const StatusBadge(
                          label: '17:00 - 20:00',
                          foreground: AppColors.info,
                          background: AppColors.infoBg,
                        )
                      else
                        Text(
                          '${activeLines.length} lignes',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (activeLines.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(20),
                        child: Text(
                          'Aucune ligne active disponible pour le moment.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  else
                    for (final line in activeLines) ...[
                      _StudentLineCard(
                        line: line,
                        passages: state.passagesForLine(line.id),
                        userStopId: user.selectedStopId,
                        isReturn: period == ServicePeriod.evening,
                        onChoose: () => onSelectLineForTracking(line.id),
                      ),
                      const SizedBox(height: 10),
                    ],
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ServicePeriodSelector extends StatelessWidget {
  const _ServicePeriodSelector({
    required this.current,
    required this.onChanged,
  });

  final ServicePeriod current;
  final ValueChanged<ServicePeriod> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          for (final p in ServicePeriod.values)
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(p),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: p == current
                        ? AppColors.primary
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Text(
                    p == ServicePeriod.morning
                        ? 'Aller'
                        : p == ServicePeriod.pause
                            ? '09h-17h'
                            : 'Retour',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color:
                          p == current ? Colors.white : AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _NextPassageCard extends StatelessWidget {
  const _NextPassageCard({
    required this.lineNumber,
    required this.stopName,
    required this.time,
    required this.isReturn,
  });

  final String lineNumber;
  final String stopName;
  final String time;
  final bool isReturn;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isReturn ? 'Prochain départ retour' : 'Prochain passage',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$lineNumber · $stopName',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              time,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DeparturePointCard extends StatelessWidget {
  const _DeparturePointCard({
    required this.zoneName,
    required this.stopName,
    required this.isReturn,
    required this.onChangeTap,
  });

  final String zoneName;
  final String stopName;
  final bool isReturn;
  final VoidCallback onChangeTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  isReturn ? 'Mon point de retour' : 'Mon point de départ',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                TextButton(
                  onPressed: onChangeTap,
                  style: TextButton.styleFrom(
                    backgroundColor: AppColors.infoBg,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    minimumSize: const Size(0, 32),
                  ),
                  child: const Text(
                    'Changer',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.info,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isReturn ? 'Départ' : 'Départ · $zoneName',
                          style: const TextStyle(
                              fontSize: 11, color: AppColors.textSecondary),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isReturn ? 'Mundiapolis' : stopName,
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    child: Icon(Icons.directions_bus_rounded,
                        color: AppColors.primary, size: 22),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          isReturn
                              ? 'Destination · $zoneName'
                              : 'Destination',
                          style: const TextStyle(
                              fontSize: 11, color: AppColors.textSecondary),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isReturn ? stopName : 'Mundiapolis',
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 14),
                        ),
                      ],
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

class _StudentLineCard extends StatelessWidget {
  const _StudentLineCard({
    required this.line,
    required this.passages,
    required this.userStopId,
    required this.isReturn,
    required this.onChoose,
  });

  final BusLineModel line;
  final List<PassageModel> passages;
  final String userStopId;
  final bool isReturn;
  final VoidCallback onChoose;

  @override
  Widget build(BuildContext context) {
    final matched = passages.where((p) => p.stopId == userStopId).firstOrNull;
    final highlighted = matched != null ? matched.order - 1 : 0;
    final depTime = isReturn ? line.returnDepartureTime : line.departureTime;
    final estTime = isReturn
        ? (matched?.returnTime ?? passages.lastOrNull?.returnTime ?? '17:45')
        : (matched?.time ?? line.departureTime);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  line.number,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(width: 8),
                ZoneBadge(zoneId: line.zoneId, label: line.zoneName),
                const Spacer(),
                FilledButton(
                  onPressed: onChoose,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 8),
                    minimumSize: const Size(0, 36),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text(
                    'Choisir',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${passages.length} arrêts · Départ $depTime',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 10),
            RouteDotsIndicator(
              stopsCount: passages.length,
              highlightedIndex: highlighted,
            ),
            const SizedBox(height: 8),
            Text(
              isReturn
                  ? 'Arrivée estimée à votre arrêt : $estTime'
                  : 'Prochain passage à votre arrêt : $estTime',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AbsenceOfServiceSection extends StatelessWidget {
  const _AbsenceOfServiceSection({required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final notifyOn = state.currentUser?.notifyAt17 ?? false;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: const BoxDecoration(
                    color: AppColors.warningBg,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.access_time_rounded,
                    color: AppColors.warning,
                    size: 28,
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Pas de transport pour le moment',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                const Text(
                  'Les bus ne circulent pas entre 09:00 et 17:00, pendant vos heures de cours.',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                const StatusBadge(
                  label: 'Prochain service : 17:00',
                  foreground: AppColors.info,
                  background: AppColors.infoBg,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: AppSecondaryButton(
            icon: notifyOn
                ? Icons.notifications_active_rounded
                : Icons.notifications_none_rounded,
            label: notifyOn
                ? 'Notification activée pour 17:00'
                : 'Me notifier à 17:00',
            foregroundColor:
                notifyOn ? AppColors.success : AppColors.textPrimary,
            borderColor: notifyOn ? AppColors.success : AppColors.border,
            onPressed: () async {
              await state.toggleNotify17();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      !notifyOn
                          ? 'Vous serez notifié à 17:00 avant le départ.'
                          : 'Rappel de 17:00 désactivé.',
                    ),
                  ),
                );
              }
            },
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'Horaires du jour',
          style:
              Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 16),
        ),
        const SizedBox(height: 10),
        const _ScheduleSlotRow(
          range: '06:00 - 09:00',
          label: 'Trajets du matin',
          badge: 'Terminé',
          fg: AppColors.textSecondary,
          bg: Color(0xFFE2E8F0),
        ),
        const SizedBox(height: 8),
        const _ScheduleSlotRow(
          range: '09:00 - 17:00',
          label: 'Pas de service',
          badge: 'En cours',
          fg: AppColors.warning,
          bg: AppColors.warningBg,
        ),
        const SizedBox(height: 8),
        const _ScheduleSlotRow(
          range: '17:00 - 20:00',
          label: 'Trajets du soir',
          badge: 'À venir',
          fg: AppColors.info,
          bg: AppColors.infoBg,
        ),
      ],
    );
  }
}

class _ScheduleSlotRow extends StatelessWidget {
  const _ScheduleSlotRow({
    required this.range,
    required this.label,
    required this.badge,
    required this.fg,
    required this.bg,
  });

  final String range;
  final String label;
  final String badge;
  final Color fg;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    range,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            StatusBadge(label: badge, foreground: fg, background: bg),
          ],
        ),
      ),
    );
  }
}
