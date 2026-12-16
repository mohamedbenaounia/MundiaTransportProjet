import 'package:flutter/material.dart';
import 'package:mundiapolis_shared/mundiapolis_shared.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/common_widgets.dart';
import '../../state/app_state.dart';
import '../shared/dialogs_and_sheets.dart';

class BusTrackingScreen extends StatefulWidget {
  const BusTrackingScreen({
    super.key,
    required this.state,
    required this.onChangeRoute,
    required this.onReportProblem,
  });

  final AppState state;
  final VoidCallback onChangeRoute;
  final void Function(String lineId) onReportProblem;

  @override
  State<BusTrackingScreen> createState() => _BusTrackingScreenState();
}

class _BusTrackingScreenState extends State<BusTrackingScreen> {
  bool _showWalkingRoute = false;

  @override
  Widget build(BuildContext context) {
    final lineId = widget.state.selectedTrackingLineId;
    final line = widget.state.lines.where((l) => l.id == lineId).firstOrNull ??
        widget.state.lines.firstOrNull;
    final bus = widget.state.busForLine(lineId);
    final passages = widget.state.passagesForLine(lineId);
    final userStop = widget.state.currentUserStop;
    final userPassage = widget.state.nextPassageForUserOnLine(lineId);

    final isGpsActive = bus?.isGpsActive ?? true;
    final updatedSeconds = bus == null
        ? 0
        : DateTime.now().difference(bus.updatedAt.toLocal()).inSeconds.abs();

    // Report 6.1 #1 fix: show accurate stop sequence for the student's stop
    final nextStopName =
        userPassage?.stopName ?? bus?.nextStopName ?? userStop?.name ?? 'Tanwir';
    final nextStopTime = userPassage?.time ?? bus?.nextStopTime ?? '07:47';

    return Column(
      children: [
        MundiapolisHeader(
          title: 'Suivi du bus',
          subtitle: 'Votre transport en temps réel',
          notificationCount: widget.state.unreadNotificationsCount,
          onNotificationTap: () =>
              showNotificationsSheet(context, widget.state),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              // Line selector quick pills
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final l in widget.state.lines) ...[
                      ChoiceChip(
                        label: Text(l.number),
                        selected: l.id == lineId,
                        selectedColor: AppColors.primary,
                        labelStyle: TextStyle(
                          color: l.id == lineId
                              ? Colors.white
                              : AppColors.textPrimary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                        onSelected: (_) =>
                            widget.state.selectTrackingLine(l.id),
                      ),
                      const SizedBox(width: 8),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 10),

              // Interactive Route & Bus Map Card
              Card(
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    SizedBox(
                      height: 220,
                      width: double.infinity,
                      child: Stack(
                        children: [
                          CustomPaint(
                            size: const Size(double.infinity, 220),
                            painter: _RouteMapPainter(
                              passages: passages,
                              highlightedStopId: userStop?.id,
                              busProgress: bus?.progressRatio ?? 0.42,
                              isGpsActive: isGpsActive,
                              showWalkingRoute: _showWalkingRoute,
                            ),
                          ),
                          Positioned(
                            top: 10,
                            right: 10,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: AppColors.headerDark,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: const Text(
                                'Point d\'arrêt sélectionné',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            bottom: 10,
                            left: 10,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.94),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Text(
                                'Votre arrêt : ${userStop?.name ?? "Tanwir"}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            bottom: 8,
                            right: 8,
                            child: Row(
                              children: [
                                Material(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(20),
                                  elevation: 1,
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(20),
                                    onTap: () =>
                                        widget.state.stepBus(lineId),
                                    child: const Padding(
                                      padding: EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 6),
                                      child: Row(
                                        children: [
                                          Icon(Icons.refresh_rounded,
                                              size: 15,
                                              color: AppColors.primary),
                                          SizedBox(width: 4),
                                          Text(
                                            'Avancer bus',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      color: AppColors.background,
                      child: Row(
                        children: [
                          Icon(
                            isGpsActive
                                ? Icons.gps_fixed_rounded
                                : Icons.gps_off_rounded,
                            size: 15,
                            color: isGpsActive
                                ? AppColors.success
                                : AppColors.error,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              isGpsActive
                                  ? 'GPS actif · Mis à jour il y a ${updatedSeconds}s'
                                  : 'Signal GPS perdu · Horaire prévu affiché',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: isGpsActive
                                    ? AppColors.textSecondary
                                    : AppColors.error,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () => widget.state
                                .toggleBusGps(lineId, !isGpsActive),
                            style: TextButton.styleFrom(
                              minimumSize: const Size(0, 28),
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 8),
                            ),
                            child: Text(
                              isGpsActive ? 'Simuler perte GPS' : 'Réactiver GPS',
                              style: const TextStyle(fontSize: 11),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Tracking details card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (!isGpsActive)
                        Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.warningBg,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'Signal GPS indisponible — Passage prévu à $nextStopTime selon l\'horaire officiel.',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.warning,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      RichText(
                        text: TextSpan(
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                          children: [
                            TextSpan(
                              text: isGpsActive
                                  ? 'Temps restant : '
                                  : 'Passage prévu : ',
                            ),
                            TextSpan(
                              text: isGpsActive
                                  ? '${bus?.remainingMinutes ?? 6} min'
                                  : nextStopTime,
                              style: TextStyle(
                                color: isGpsActive
                                    ? AppColors.success
                                    : AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Arrivée estimée à votre arrêt',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: AppColors.headerDark,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.directions_bus_rounded,
                                color: Colors.white, size: 18),
                            const SizedBox(width: 8),
                            Text(
                              '${line?.number ?? "Transport N01"} · Campus ${line?.destination ?? "Mundiapolis"}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      _InfoRow(
                        label: 'Prochain arrêt',
                        value: '$nextStopName ($nextStopTime)',
                      ),
                      const Divider(height: 18),
                      _InfoRow(
                        label: 'Distance restante',
                        value: isGpsActive
                            ? '${bus?.distanceKm ?? 2.4} km'
                            : 'Non mesurée',
                      ),
                      const Divider(height: 18),
                      _InfoRow(
                        label: 'Statut',
                        value: bus?.trafficStatus ?? 'Trafic fluide',
                        valueColor: isGpsActive
                            ? AppColors.success
                            : AppColors.error,
                      ),
                      if (_showWalkingRoute) ...[
                        const Divider(height: 18),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.infoBg,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.directions_walk_rounded,
                                  color: AppColors.info, size: 20),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Itinéraire piéton actif vers $nextStopName : ~4 min (320 m).',
                                  style: const TextStyle(
                                    color: AppColors.info,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: AppSecondaryButton(
                              label: 'Changer de trajet',
                              onPressed: widget.onChangeRoute,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: AppSecondaryButton(
                              label: 'Signaler un problème',
                              foregroundColor: AppColors.error,
                              borderColor:
                                  AppColors.error.withValues(alpha: 0.4),
                              onPressed: () => widget.onReportProblem(lineId),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      AppPrimaryButton(
                        icon: Icons.directions_walk_rounded,
                        label: _showWalkingRoute
                            ? 'Masquer l\'itinéraire piéton'
                            : 'Itinéraire piéton vers l\'arrêt',
                        onPressed: () => setState(
                            () => _showWalkingRoute = !_showWalkingRoute),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.label,
    required this.value,
    this.valueColor = AppColors.textPrimary,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}

class _RouteMapPainter extends CustomPainter {
  _RouteMapPainter({
    required this.passages,
    required this.highlightedStopId,
    required this.busProgress,
    required this.isGpsActive,
    required this.showWalkingRoute,
  });

  final List<PassageModel> passages;
  final String? highlightedStopId;
  final double busProgress;
  final bool isGpsActive;
  final bool showWalkingRoute;

  @override
  void paint(Canvas canvas, Size size) {
    // Subtle street map background
    final bgPaint = Paint()..color = const Color(0xFFEAF0F8);
    canvas.drawRect(Offset.zero & size, bgPaint);

    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.9)
      ..strokeWidth = 6;
    for (var x = 40.0; x < size.width; x += 65) {
      canvas.drawLine(Offset(x, 0), Offset(x - 25, size.height), gridPaint);
    }
    for (var y = 35.0; y < size.height; y += 55) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y + 15), gridPaint);
    }

    final count = passages.length;
    if (count < 2) return;

    final points = <Offset>[];
    for (var i = 0; i < count; i++) {
      final t = i / (count - 1);
      final x = 32 + t * (size.width - 64);
      final y = size.height * 0.68 -
          t * (size.height * 0.42) +
          (i.isEven ? 10.0 : -8.0);
      points.add(Offset(x, y));
    }

    final routePaint = Paint()
      ..color = AppColors.primary
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < points.length - 1; i++) {
      canvas.drawLine(points[i], points[i + 1], routePaint);
    }

    // Draw stops
    Offset? targetStopPoint;
    for (var i = 0; i < count; i++) {
      final pt = points[i];
      final isUserStop = passages[i].stopId == highlightedStopId;
      if (isUserStop) targetStopPoint = pt;

      canvas.drawCircle(
        pt,
        isUserStop ? 8 : 5,
        Paint()..color = isUserStop ? AppColors.warning : Colors.white,
      );
      canvas.drawCircle(
        pt,
        isUserStop ? 8 : 5,
        Paint()
          ..color = AppColors.headerDark
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );

      final tp = TextPainter(
        text: TextSpan(
          text: passages[i].stopName,
          style: TextStyle(
            fontSize: 10,
            fontWeight: isUserStop ? FontWeight.w800 : FontWeight.w600,
            color: AppColors.headerDark,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        Offset(
          (pt.dx - tp.width / 2).clamp(4, size.width - tp.width - 4),
          pt.dy + 10,
        ),
      );
    }

    // Walking route overlay
    if (showWalkingRoute && targetStopPoint != null) {
      final studentPos =
          Offset(targetStopPoint.dx - 38, targetStopPoint.dy + 42);
      final walkPaint = Paint()
        ..color = AppColors.info
        ..strokeWidth = 3;
      canvas.drawLine(studentPos, targetStopPoint, walkPaint);
      canvas.drawCircle(studentPos, 6, Paint()..color = AppColors.info);
    }

    // Bus live marker
    if (isGpsActive) {
      final scaled = busProgress.clamp(0.0, 1.0) * (points.length - 1);
      final idx = scaled.floor().clamp(0, points.length - 2);
      final frac = scaled - idx;
      final busPos = Offset.lerp(points[idx], points[idx + 1], frac)!;

      canvas.drawCircle(
        busPos,
        14,
        Paint()..color = AppColors.primary.withValues(alpha: 0.25),
      );
      canvas.drawCircle(
        busPos,
        10,
        Paint()..color = AppColors.headerDark,
      );
      final iconPainter = TextPainter(
        text: const TextSpan(
          text: 'BUS',
          style: TextStyle(
            color: Colors.white,
            fontSize: 7,
            fontWeight: FontWeight.w800,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      iconPainter.paint(
        canvas,
        Offset(
          busPos.dx - iconPainter.width / 2,
          busPos.dy - iconPainter.height / 2,
        ),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RouteMapPainter oldDelegate) {
    return oldDelegate.busProgress != busProgress ||
        oldDelegate.isGpsActive != isGpsActive ||
        oldDelegate.showWalkingRoute != showWalkingRoute ||
        oldDelegate.highlightedStopId != highlightedStopId;
  }
}
