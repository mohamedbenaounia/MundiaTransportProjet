import 'package:flutter/material.dart';
import 'package:mundiapolis_shared/mundiapolis_shared.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/common_widgets.dart';
import '../../state/app_state.dart';
import '../shared/dialogs_and_sheets.dart';

class ChangeStopScreen extends StatefulWidget {
  const ChangeStopScreen({super.key, required this.state});
  final AppState state;

  @override
  State<ChangeStopScreen> createState() => _ChangeStopScreenState();
}

class _ChangeStopScreenState extends State<ChangeStopScreen> {
  late String _selectedZoneId;
  late String _selectedStopId;
  String _searchQuery = '';
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _selectedZoneId =
        widget.state.currentUser?.selectedZoneId ?? 'zone_azhar';
    _selectedStopId =
        widget.state.currentUser?.selectedStopId ?? 'stop_tanwir';
  }

  Future<void> _confirm() async {
    setState(() => _saving = true);
    try {
      await widget.state.updateUserStop(
        zoneId: _selectedZoneId,
        stopId: _selectedStopId,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Votre arrêt de départ a été enregistré.')),
        );
        Navigator.of(context).pop();
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _selectNearestStop(List<StopModel> stopsInZone) {
    if (stopsInZone.isEmpty) return;
    // Simulates selecting nearest stop (Tanwir or middle stop of zone)
    final nearest = stopsInZone.firstWhere(
      (s) => s.id == 'stop_tanwir',
      orElse: () => stopsInZone.first,
    );
    setState(() => _selectedStopId = nearest.id);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Arrêt le plus proche détecté : ${nearest.name}'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final zones = widget.state.zones;
    final zone = zones.where((z) => z.id == _selectedZoneId).firstOrNull ??
        zones.firstOrNull;
    final stopsInZone = widget.state.stops
        .where((s) =>
            s.zoneId == _selectedZoneId && s.id != 'stop_mundiapolis')
        .where((s) =>
            _searchQuery.isEmpty ||
            s.name.toLowerCase().contains(_searchQuery.toLowerCase()))
        .toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          MundiapolisHeader(
            showBack: true,
            title: 'Changer d\'arrêt',
            subtitle: 'Choisissez votre arrêt de départ',
            notificationCount: widget.state.unreadNotificationsCount,
            onNotificationTap: () =>
                showNotificationsSheet(context, widget.state),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                // Scrollable zone chips with explicit scroll arrow affordance (Report 3.5)
                Row(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (final z in zones) ...[
                              ChoiceChip(
                                label: Text(z.name),
                                selected: z.id == _selectedZoneId,
                                selectedColor: AppColors.primary,
                                labelStyle: TextStyle(
                                  color: z.id == _selectedZoneId
                                      ? Colors.white
                                      : AppColors.textPrimary,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12,
                                ),
                                onSelected: (_) {
                                  final firstStop = widget.state.stops
                                      .where((s) =>
                                          s.zoneId == z.id &&
                                          s.id != 'stop_mundiapolis')
                                      .firstOrNull;
                                  setState(() {
                                    _selectedZoneId = z.id;
                                    if (firstStop != null) {
                                      _selectedStopId = firstStop.id;
                                    }
                                  });
                                },
                              ),
                              const SizedBox(width: 8),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded,
                        color: AppColors.textSecondary, size: 18),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  onChanged: (v) => setState(() => _searchQuery = v.trim()),
                  decoration: const InputDecoration(
                    hintText: 'Rechercher un arrêt',
                    prefixIcon: Icon(Icons.search_rounded),
                  ),
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () => _selectNearestStop(stopsInZone),
                    icon: const Icon(Icons.my_location_rounded, size: 16),
                    label: const Text('Arrêt le plus proche'),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Arrêts de la ${zone?.name ?? "zone"}',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontSize: 15),
                ),
                const SizedBox(height: 10),
                if (stopsInZone.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: Text(
                        'Aucun arrêt ne correspond à votre recherche.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                else
                  for (final stop in stopsInZone) ...[
                    _StopSelectionCard(
                      stop: stop,
                      passage: widget.state.passages
                          .where((p) => p.stopId == stop.id)
                          .firstOrNull,
                      lines: widget.state.lines,
                      selected: stop.id == _selectedStopId,
                      onTap: () => setState(() => _selectedStopId = stop.id),
                    ),
                    const SizedBox(height: 8),
                  ],
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: AppPrimaryButton(
                label: 'Confirmer mon arrêt',
                isLoading: _saving,
                onPressed: _confirm,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StopSelectionCard extends StatelessWidget {
  const _StopSelectionCard({
    required this.stop,
    required this.passage,
    required this.lines,
    required this.selected,
    required this.onTap,
  });

  final StopModel stop;
  final PassageModel? passage;
  final List<BusLineModel> lines;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final lineName = passage == null
        ? 'Ligne associée'
        : lines
                .where((l) => l.id == passage!.lineId)
                .firstOrNull
                ?.number ??
            'Transport';
    final timeStr = passage?.time ?? '--:--';

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: selected ? AppColors.primary : AppColors.border,
          width: selected ? 1.8 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
                color: selected ? AppColors.primary : AppColors.textSecondary,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      stop.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$lineName · Passage à $timeStr',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '${stop.latitude.toStringAsFixed(2)}, ${stop.longitude.toStringAsFixed(2)}',
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
