import 'package:flutter/material.dart';
import 'package:mundiapolis_shared/mundiapolis_shared.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/common_widgets.dart';
import '../../services/local_seed_cache.dart';
import '../../state/app_state.dart';
import '../shared/dialogs_and_sheets.dart';

class AdminLinesScreen extends StatelessWidget {
  const AdminLinesScreen({super.key, required this.state});
  final AppState state;

  Future<void> _confirmDeleteLine(
      BuildContext context, BusLineModel line) async {
    final confirmed = await showDeleteConfirmationDialog(
      context,
      title: 'Supprimer ${line.number} ?',
      message:
          'Cette action supprimera définitivement ${line.number} (${line.zoneName}) et préviendra les étudiants concernés.',
    );
    if (!confirmed) return;
    await state.deleteLine(line.id);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${line.number} supprimée.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final lines = state.lines;

    return Column(
      children: [
        MundiapolisHeader(
          title: 'Lignes par zone',
          subtitle: 'Chaque ligne couvre une zone',
          notificationCount: state.unreadNotificationsCount,
          onNotificationTap: () => showNotificationsSheet(context, state),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              for (final line in lines) ...[
                _AdminLineCard(
                  line: line,
                  stopsCount: state.passagesForLine(line.id).length,
                  onEdit: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          LineFormScreen(state: state, existingLine: line),
                    ),
                  ),
                  onManageStops: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          LineDetailScreen(state: state, lineId: line.id),
                    ),
                  ),
                  onDelete: () => _confirmDeleteLine(context, line),
                ),
                const SizedBox(height: 12),
              ],
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    '${state.zones.length} zones couvertes · ${lines.length} lignes',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              AppPrimaryButton(
                icon: Icons.add_rounded,
                label: 'Ajouter une ligne',
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => LineFormScreen(state: state),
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

class _AdminLineCard extends StatelessWidget {
  const _AdminLineCard({
    required this.line,
    required this.stopsCount,
    required this.onEdit,
    required this.onManageStops,
    required this.onDelete,
  });

  final BusLineModel line;
  final int stopsCount;
  final VoidCallback onEdit;
  final VoidCallback onManageStops;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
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
                const Spacer(),
                ZoneBadge(zoneId: line.zoneId, label: line.zoneName),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '$stopsCount arrêts · Départ ${line.departureTime}',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            RouteDotsIndicator(stopsCount: stopsCount),
            const SizedBox(height: 14),
            Row(
              children: [
                IconButton.outlined(
                  tooltip: 'Modifier la ligne',
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 18),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onManageStops,
                    icon: const Icon(Icons.alt_route_rounded, size: 18),
                    label: const Text('Gérer les arrêts'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 42),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // Report 3.12: less aggressive delete button + confirmation naming line
                IconButton.outlined(
                  tooltip: 'Supprimer ${line.number}',
                  onPressed: onDelete,
                  style: IconButton.styleFrom(
                    foregroundColor: AppColors.error,
                    side: BorderSide(
                        color: AppColors.error.withValues(alpha: 0.35)),
                  ),
                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class LineFormScreen extends StatefulWidget {
  const LineFormScreen({
    super.key,
    required this.state,
    this.existingLine,
  });

  final AppState state;
  final BusLineModel? existingLine;

  @override
  State<LineFormScreen> createState() => _LineFormScreenState();
}

class _LineFormScreenState extends State<LineFormScreen> {
  late final TextEditingController _numberCtrl;
  late final TextEditingController _depTimeCtrl;
  late final TextEditingController _retTimeCtrl;
  late final TextEditingController _depPointCtrl;
  late final TextEditingController _destCtrl;
  late String _zoneId;
  bool _saving = false;
  String? _error;

  bool get _isEditing => widget.existingLine != null;

  @override
  void initState() {
    super.initState();
    final l = widget.existingLine;
    _numberCtrl = TextEditingController(text: l?.number ?? '');
    _depTimeCtrl = TextEditingController(text: l?.departureTime ?? '07:30');
    _retTimeCtrl =
        TextEditingController(text: l?.returnDepartureTime ?? '17:15');
    _depPointCtrl = TextEditingController(text: l?.departurePoint ?? '');
    _destCtrl = TextEditingController(text: l?.destination ?? 'Mundiapolis');
    _zoneId = l?.zoneId ??
        (widget.state.zones.isNotEmpty
            ? widget.state.zones.first.id
            : 'zone_azhar');
  }

  @override
  void dispose() {
    _numberCtrl.dispose();
    _depTimeCtrl.dispose();
    _retTimeCtrl.dispose();
    _depPointCtrl.dispose();
    _destCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final number = _numberCtrl.text.trim();
    final depTime = _depTimeCtrl.text.trim();
    final retTime = _retTimeCtrl.text.trim();
    final depPoint = _depPointCtrl.text.trim();
    final dest = _destCtrl.text.trim();

    if (number.isEmpty || depPoint.isEmpty) {
      setState(() => _error = 'Numéro de ligne et point de départ requis.');
      return;
    }
    if (!DomainValidators.isValidTime(depTime) ||
        !DomainValidators.isValidTime(retTime)) {
      setState(() => _error = 'Heures invalides (format HH:mm, ex. 07:30).');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      if (_isEditing) {
        final zone = widget.state.zones
            .firstWhere((z) => z.id == _zoneId, orElse: () => widget.state.zones.first);
        await widget.state.updateLine(
          widget.existingLine!.copyWith(
            number: number,
            zoneId: zone.id,
            zoneName: zone.name,
            departureTime: depTime,
            returnDepartureTime: retTime,
            departurePoint: depPoint,
            destination: dest.isEmpty ? 'Mundiapolis' : dest,
          ),
        );
      } else {
        await widget.state.createLine(
          number: number,
          departureTime: depTime,
          returnDepartureTime: retTime,
          departurePoint: depPoint,
          destination: dest.isEmpty ? 'Mundiapolis' : dest,
          zoneId: _zoneId,
        );
      }
      if (mounted) Navigator.of(context).pop();
    } on AuthException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          MundiapolisHeader(
            showBack: true,
            title: _isEditing ? 'Modifier la ligne' : 'Nouvelle ligne',
            subtitle: 'Gestion des transports',
            notificationCount: widget.state.unreadNotificationsCount,
            onNotificationTap: () =>
                showNotificationsSheet(context, widget.state),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                Text(
                  'Renseignez les informations du trajet pour l\'ajouter au réseau.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 14),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Numéro de ligne',
                                      style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 12)),
                                  const SizedBox(height: 6),
                                  TextField(
                                    controller: _numberCtrl,
                                    decoration: const InputDecoration(
                                      hintText: 'Ex. Transport N04',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              flex: 2,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Heure de départ',
                                      style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 12)),
                                  const SizedBox(height: 6),
                                  TextField(
                                    controller: _depTimeCtrl,
                                    decoration: const InputDecoration(
                                      hintText: '07:30',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        // Report 3.13 high-priority fix: Zone dropdown
                        const Text('Zone couverte',
                            style: TextStyle(
                                fontWeight: FontWeight.w600, fontSize: 12)),
                        const SizedBox(height: 6),
                        DropdownButtonFormField<String>(
                          initialValue: _zoneId,
                          items: [
                            for (final z in widget.state.zones)
                              DropdownMenuItem(
                                value: z.id,
                                child: Text(z.name),
                              ),
                          ],
                          onChanged: (v) {
                            if (v != null) setState(() => _zoneId = v);
                          },
                        ),
                        const SizedBox(height: 14),
                        const Text('Point de départ',
                            style: TextStyle(
                                fontWeight: FontWeight.w600, fontSize: 12)),
                        const SizedBox(height: 6),
                        TextField(
                          controller: _depPointCtrl,
                          decoration: const InputDecoration(
                            hintText: 'Ex. Ain chock',
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Destination',
                                      style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 12)),
                                  const SizedBox(height: 6),
                                  TextField(
                                    controller: _destCtrl,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              flex: 2,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Départ retour',
                                      style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 12)),
                                  const SizedBox(height: 6),
                                  TextField(
                                    controller: _retTimeCtrl,
                                    decoration: const InputDecoration(
                                      hintText: '17:15',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: 12),
                          Text(
                            _error!,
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
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: AppSecondaryButton(
                        label: 'Annuler',
                        onPressed:
                            _saving ? null : () => Navigator.of(context).pop(),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: AppPrimaryButton(
                        label: 'Enregistrer la ligne',
                        isLoading: _saving,
                        onPressed: _save,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class LineDetailScreen extends StatelessWidget {
  const LineDetailScreen({
    super.key,
    required this.state,
    required this.lineId,
  });

  final AppState state;
  final String lineId;

  Future<void> _editPassageTime(
      BuildContext context, PassageModel passage) async {
    final timeCtrl = TextEditingController(text: passage.time);
    final nameCtrl = TextEditingController(text: passage.stopName);

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Modifier l\'arrêt'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Nom de l\'arrêt'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: timeCtrl,
              decoration:
                  const InputDecoration(labelText: 'Heure de passage (HH:mm)'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () async {
              if (!DomainValidators.isValidTime(timeCtrl.text)) return;
              await state.updatePassage(
                passage.copyWith(
                  stopName: nameCtrl.text.trim(),
                  time: timeCtrl.text.trim(),
                ),
              );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDeleteStop(
      BuildContext context, PassageModel passage) async {
    final ok = await showDeleteConfirmationDialog(
      context,
      title: 'Retirer ${passage.stopName} ?',
      message:
          'Voulez-vous supprimer l\'arrêt "${passage.stopName}" de cette ligne ?',
    );
    if (ok) {
      await state.deletePassage(passage.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: state,
      builder: (_, _) {
        final line = state.lines.where((l) => l.id == lineId).firstOrNull;
        if (line == null) {
          return const Scaffold(
            body: Center(child: Text('Ligne introuvable.')),
          );
        }
        final passages = state.passagesForLine(lineId);
        final isActive = line.status == LineStatus.active;

        return Scaffold(
          backgroundColor: AppColors.background,
          body: Column(
            children: [
              MundiapolisHeader(
                showBack: true,
                title: line.number,
                subtitle: '${line.zoneName} → ${line.destination}',
                notificationCount: state.unreadNotificationsCount,
                onNotificationTap: () =>
                    showNotificationsSheet(context, state),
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
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${passages.length}',
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const Text('arrêts',
                                    style: TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textSecondary)),
                              ],
                            ),
                            const SizedBox(width: 24),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  line.departureTime,
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const Text('Départ',
                                    style: TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textSecondary)),
                              ],
                            ),
                            const Spacer(),
                            ActionChip(
                              backgroundColor: isActive
                                  ? AppColors.infoBg
                                  : AppColors.warningBg,
                              label: Text(
                                isActive ? 'Ligne active' : 'Ligne en pause',
                                style: TextStyle(
                                  color: isActive
                                      ? AppColors.info
                                      : AppColors.warning,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                ),
                              ),
                              onPressed: () => state.updateLine(
                                line.copyWith(
                                  status: isActive
                                      ? LineStatus.inactive
                                      : LineStatus.active,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Arrêts de la ligne',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontSize: 16),
                        ),
                        const Text(
                          'Glisser pour réordonner',
                          style: TextStyle(
                              fontSize: 11, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ReorderableListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: passages.length,
                      onReorderItem: (oldIndex, newIndex) async {
                        final list = [...passages];
                        final moved = list.removeAt(oldIndex);
                        list.insert(newIndex, moved);
                        await state.reorderPassages(
                          lineId,
                          list.map((e) => e.id).toList(),
                        );
                      },
                      itemBuilder: (_, i) {
                        final p = passages[i];
                        final isDest = i == passages.length - 1;
                        return Card(
                          key: ValueKey(p.id),
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            leading: CircleAvatar(
                              radius: 14,
                              backgroundColor: isDest
                                  ? AppColors.headerDark
                                  : AppColors.infoBg,
                              child: Text(
                                '${i + 1}',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: isDest ? Colors.white : AppColors.info,
                                ),
                              ),
                            ),
                            title: Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    p.stopName,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14),
                                  ),
                                ),
                                if (p.isShared) ...[
                                  const SizedBox(width: 6),
                                  const StatusBadge(
                                    label: 'Partagé',
                                    foreground: AppColors.info,
                                    background: AppColors.infoBg,
                                  ),
                                ],
                              ],
                            ),
                            subtitle: Text(
                              isDest
                                  ? 'Destination · ${p.time}'
                                  : 'Arrêt ${p.order} · ${p.time}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: 'Modifier',
                                  onPressed: () =>
                                      _editPassageTime(context, p),
                                  icon: const Icon(Icons.edit_outlined,
                                      size: 18),
                                ),
                                IconButton(
                                  tooltip: 'Supprimer',
                                  onPressed: passages.length <= 2
                                      ? null
                                      : () => _confirmDeleteStop(context, p),
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    size: 18,
                                    color: AppColors.error,
                                  ),
                                ),
                                const Icon(Icons.drag_handle_rounded,
                                    color: AppColors.textSecondary),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    AppPrimaryButton(
                      icon: Icons.add_location_alt_outlined,
                      label: 'Ajouter un arrêt',
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              AddStopScreen(state: state, line: line),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class AddStopScreen extends StatefulWidget {
  const AddStopScreen({
    super.key,
    required this.state,
    required this.line,
  });

  final AppState state;
  final BusLineModel line;

  @override
  State<AddStopScreen> createState() => _AddStopScreenState();
}

class _AddStopScreenState extends State<AddStopScreen> {
  final _nameCtrl = TextEditingController();
  final _timeCtrl = TextEditingController(text: '07:45');
  final _latCtrl = TextEditingController(text: '33.5910');
  final _lngCtrl = TextEditingController(text: '-7.5150');
  int _insertAfterOrder = 1;
  bool _isShared = false;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _timeCtrl.dispose();
    _latCtrl.dispose();
    _lngCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    final time = _timeCtrl.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Le nom de l\'arrêt est obligatoire.');
      return;
    }
    if (!DomainValidators.isValidTime(time)) {
      setState(() => _error = 'Heure invalide (format HH:mm).');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      await widget.state.addStopToLine(
        lineId: widget.line.id,
        name: name,
        time: time,
        returnTime: '17:45',
        insertAfterOrder: _insertAfterOrder,
        isShared: _isShared,
        latitude: double.tryParse(_latCtrl.text) ?? 33.59,
        longitude: double.tryParse(_lngCtrl.text) ?? -7.52,
      );
      if (mounted) Navigator.of(context).pop();
    } on AuthException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final passages = widget.state.passagesForLine(widget.line.id);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          // Report 6.1 #2 fix: show exact line's zone (e.g. Transport N01 · Zone Azhar)
          MundiapolisHeader(
            showBack: true,
            title: 'Ajouter un arrêt',
            subtitle: '${widget.line.number} · ${widget.line.zoneName}',
            notificationCount: widget.state.unreadNotificationsCount,
            onNotificationTap: () =>
                showNotificationsSheet(context, widget.state),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Nom de l\'arrêt',
                            style: TextStyle(
                                fontWeight: FontWeight.w600, fontSize: 12)),
                        const SizedBox(height: 6),
                        TextField(
                          controller: _nameCtrl,
                          decoration:
                              const InputDecoration(hintText: 'Ex. Ouedna'),
                        ),
                        const SizedBox(height: 14),
                        const Text('Ligne',
                            style: TextStyle(
                                fontWeight: FontWeight.w600, fontSize: 12)),
                        const SizedBox(height: 6),
                        TextField(
                          enabled: false,
                          decoration: InputDecoration(
                            hintText:
                                '${widget.line.number} (${widget.line.zoneName})',
                          ),
                        ),
                        const SizedBox(height: 14),
                        const Text('Heure de passage',
                            style: TextStyle(
                                fontWeight: FontWeight.w600, fontSize: 12)),
                        const SizedBox(height: 6),
                        TextField(
                          controller: _timeCtrl,
                          decoration: const InputDecoration(hintText: '07:45'),
                        ),
                        const SizedBox(height: 14),
                        const Text('Position dans la ligne',
                            style: TextStyle(
                                fontWeight: FontWeight.w600, fontSize: 12)),
                        const SizedBox(height: 6),
                        DropdownButtonFormField<int>(
                          initialValue: _insertAfterOrder.clamp(
                              0, passages.length),
                          items: [
                            const DropdownMenuItem(
                              value: 0,
                              child: Text('En premier (départ)'),
                            ),
                            for (var i = 0; i < passages.length; i++)
                              DropdownMenuItem(
                                value: i + 1,
                                child: Text(
                                    'Après : ${passages[i].stopName} (${passages[i].time})'),
                              ),
                          ],
                          onChanged: (v) {
                            if (v != null) {
                              setState(() => _insertAfterOrder = v);
                            }
                          },
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Latitude',
                                      style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 12)),
                                  const SizedBox(height: 6),
                                  TextField(
                                    controller: _latCtrl,
                                    keyboardType: TextInputType.number,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Longitude',
                                      style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 12)),
                                  const SizedBox(height: 6),
                                  TextField(
                                    controller: _lngCtrl,
                                    keyboardType: TextInputType.number,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          value: _isShared,
                          onChanged: (v) =>
                              setState(() => _isShared = v ?? false),
                          title: const Text(
                            'Arrêt partagé avec une autre ligne',
                            style: TextStyle(fontSize: 13),
                          ),
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            _error!,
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
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: AppSecondaryButton(
                        label: 'Annuler',
                        onPressed:
                            _saving ? null : () => Navigator.of(context).pop(),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: AppPrimaryButton(
                        label: 'Enregistrer l\'arrêt',
                        isLoading: _saving,
                        onPressed: _save,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
