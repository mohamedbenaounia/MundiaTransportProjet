import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:mundiapolis_shared/mundiapolis_shared.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/transport_repository.dart';

enum ServicePeriod {
  morning('06:00 - 09:00', 'Matin (Aller)'),
  pause('09:00 - 17:00', 'Pause (Pas de service)'),
  evening('17:00 - 20:00', 'Soir (Retour)');

  const ServicePeriod(this.hoursLabel, this.label);
  final String hoursLabel;
  final String label;
}

class AppState extends ChangeNotifier {
  AppState({required this.repository});

  final TransportRepository repository;

  UserRole? _selectedSpace;
  UserModel? _currentUser;
  bool _isLoading = false;
  bool _isOffline = false;
  DateTime? _lastSyncAt;
  String? _selectedTrackingLineId;
  ServicePeriod _servicePeriod = ServicePeriod.morning;

  List<ZoneModel> _zones = [];
  List<BusLineModel> _lines = [];
  List<StopModel> _stops = [];
  List<PassageModel> _passages = [];
  List<BusTrackingModel> _buses = [];
  List<AppNotificationModel> _notifications = [];
  List<ComplaintModel> _complaints = [];
  List<AuditLogModel> _auditLogs = [];
  int _studentsCount = 350;

  StreamSubscription<List<BusTrackingModel>>? _busSub;
  Timer? _localTrackingTimer;

  UserRole? get selectedSpace => _selectedSpace;
  UserModel? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  bool get isOffline => _isOffline;
  DateTime? get lastSyncAt => _lastSyncAt;
  ServicePeriod get servicePeriod => _servicePeriod;
  List<ZoneModel> get zones => _zones;
  List<BusLineModel> get lines => _lines;
  List<StopModel> get stops => _stops;
  List<PassageModel> get passages => _passages;
  List<BusTrackingModel> get buses => _buses;
  List<AppNotificationModel> get notifications => _notifications;
  List<ComplaintModel> get complaints => _complaints;
  List<AuditLogModel> get auditLogs => _auditLogs;
  int get studentsCount => _studentsCount;

  int get unreadNotificationsCount =>
      _notifications.where((n) => !n.isRead).length;

  int get pendingComplaintsCount => _complaints
      .where((c) => c.status == ComplaintStatus.aTraiter)
      .length;

  ZoneModel? get currentUserZone {
    final zid = _currentUser?.selectedZoneId;
    if (zid == null) return _zones.firstOrNull;
    return _zones.where((z) => z.id == zid).firstOrNull ?? _zones.firstOrNull;
  }

  StopModel? get currentUserStop {
    final sid = _currentUser?.selectedStopId;
    if (sid == null) return _stops.firstOrNull;
    return _stops.where((s) => s.id == sid).firstOrNull ?? _stops.firstOrNull;
  }

  String get selectedTrackingLineId {
    if (_selectedTrackingLineId != null &&
        _lines.any((l) => l.id == _selectedTrackingLineId)) {
      return _selectedTrackingLineId!;
    }
    final userStopId = _currentUser?.selectedStopId;
    if (userStopId != null) {
      final matchingPassage =
          _passages.where((p) => p.stopId == userStopId).firstOrNull;
      if (matchingPassage != null) return matchingPassage.lineId;
    }
    return _lines.firstOrNull?.id ?? 'line_n01';
  }

  List<PassageModel> passagesForLine(String lineId) {
    final list = _passages.where((p) => p.lineId == lineId).toList()
      ..sort((a, b) => a.order.compareTo(b.order));
    return list;
  }

  BusTrackingModel? busForLine(String lineId) {
    return _buses.where((b) => b.lineId == lineId).firstOrNull;
  }

  PassageModel? nextPassageForUserOnLine(String lineId) {
    final stopId = _currentUser?.selectedStopId;
    final linePassages = passagesForLine(lineId);
    if (stopId != null) {
      final found = linePassages.where((p) => p.stopId == stopId).firstOrNull;
      if (found != null) return found;
    }
    return linePassages.firstOrNull;
  }

  Future<void> restoreSavedSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedSpace = prefs.getString('selected_space');
      if (savedSpace != null) {
        _selectedSpace = UserRole.fromString(savedSpace);
      }
      final savedEmail = prefs.getString('user_email');
      final savedRole = prefs.getString('user_role');
      if (savedEmail != null && savedRole != null) {
        final role = UserRole.fromString(savedRole);
        _currentUser = await repository.loginWithGoogle(
          email: savedEmail,
          name: prefs.getString('user_name') ?? '',
          expectedRole: role,
        );
        await refreshData();
        _startTracking();
      }
    } catch (_) {}
    notifyListeners();
  }

  Future<void> chooseSpace(UserRole role) async {
    _selectedSpace = role;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('selected_space', role.name);
    } catch (_) {}
    notifyListeners();
  }

  void clearSelectedSpace() {
    _selectedSpace = null;
    notifyListeners();
  }

  void setServicePeriod(ServicePeriod period) {
    _servicePeriod = period;
    notifyListeners();
  }

  void selectTrackingLine(String lineId) {
    _selectedTrackingLineId = lineId;
    notifyListeners();
  }

  Future<void> login({
    required String email,
    required String password,
    required UserRole expectedRole,
  }) async {
    _isLoading = true;
    notifyListeners();
    try {
      _currentUser = await repository.login(
        email: email,
        password: password,
        expectedRole: expectedRole,
      );
      await _persistUserSession(_currentUser!);
      await refreshData();
      _startTracking();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loginWithGoogle({
    required String email,
    required String name,
    required UserRole expectedRole,
  }) async {
    _isLoading = true;
    notifyListeners();
    try {
      _currentUser = await repository.loginWithGoogle(
        email: email,
        name: name,
        expectedRole: expectedRole,
      );
      await _persistUserSession(_currentUser!);
      await refreshData();
      _startTracking();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _persistUserSession(UserModel user) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('user_email', user.email);
      await prefs.setString('user_name', user.name);
      await prefs.setString('user_role', user.role.name);
    } catch (_) {}
  }

  Future<void> logout() async {
    _busSub?.cancel();
    _localTrackingTimer?.cancel();
    _currentUser = null;
    _selectedSpace = null;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('user_email');
      await prefs.remove('user_name');
      await prefs.remove('user_role');
    } catch (_) {}
    notifyListeners();
  }

  Future<void> refreshData() async {
    final bundle = await repository.loadBootstrap(userId: _currentUser?.id);
    _zones = bundle.zones;
    _lines = bundle.lines;
    _stops = bundle.stops;
    _passages = bundle.passages;
    _buses = bundle.buses;
    _notifications = bundle.notifications;
    _complaints = bundle.complaints;
    _studentsCount = bundle.studentsCount;
    _auditLogs = bundle.auditLogs;
    _isOffline = bundle.isFromCache;
    _lastSyncAt = DateTime.now();
    notifyListeners();
  }

  void _startTracking() {
    _busSub?.cancel();
    _busSub = repository.watchBuses().listen((updatedBuses) {
      if (updatedBuses.isNotEmpty) {
        for (final b in updatedBuses) {
          final idx = _buses.indexWhere((x) => x.lineId == b.lineId);
          if (idx >= 0) {
            _buses[idx] = b;
          } else {
            _buses.add(b);
          }
        }
        notifyListeners();
      }
    });
  }

  Future<void> stepBus(String lineId) async {
    final updated = await repository.stepBus(lineId);
    final idx = _buses.indexWhere((b) => b.lineId == lineId);
    if (idx >= 0) {
      _buses[idx] = updated;
    } else {
      _buses.add(updated);
    }
    notifyListeners();
  }

  Future<void> toggleBusGps(String lineId, bool isActive) async {
    final updated = await repository.toggleBusGps(
      lineId: lineId,
      isGpsActive: isActive,
    );
    final idx = _buses.indexWhere((b) => b.lineId == lineId);
    if (idx >= 0) {
      _buses[idx] = updated;
    }
    notifyListeners();
  }

  Future<void> updateUserStop({
    required String zoneId,
    required String stopId,
  }) async {
    if (_currentUser == null) return;
    _currentUser = await repository.updateUserStop(
      userId: _currentUser!.id,
      zoneId: zoneId,
      stopId: stopId,
    );
    final matchingLine =
        _passages.where((p) => p.stopId == stopId).firstOrNull?.lineId;
    if (matchingLine != null) {
      _selectedTrackingLineId = matchingLine;
    }
    notifyListeners();
  }

  Future<void> toggleNotify17() async {
    if (_currentUser == null) return;
    _currentUser = await repository.toggleNotify17(
      userId: _currentUser!.id,
      notifyAt17: !_currentUser!.notifyAt17,
    );
    await refreshData();
  }

  Future<void> updateProfileName(String name) async {
    if (_currentUser == null) return;
    _currentUser = await repository.updateUserProfile(
      userId: _currentUser!.id,
      name: name,
    );
    await _persistUserSession(_currentUser!);
    notifyListeners();
  }

  Future<BusLineModel> createLine({
    required String number,
    required String departureTime,
    required String returnDepartureTime,
    required String departurePoint,
    required String destination,
    required String zoneId,
  }) async {
    final created = await repository.createLine(
      number: number,
      departureTime: departureTime,
      returnDepartureTime: returnDepartureTime,
      departurePoint: departurePoint,
      destination: destination,
      zoneId: zoneId,
      actorEmail: _currentUser?.email ?? 'admin@mundiapolis.ma',
    );
    await refreshData();
    return created;
  }

  Future<void> updateLine(BusLineModel line) async {
    await repository.updateLine(
      line: line,
      actorEmail: _currentUser?.email ?? 'admin@mundiapolis.ma',
    );
    await refreshData();
  }

  Future<void> deleteLine(String lineId) async {
    await repository.deleteLine(lineId);
    await refreshData();
  }

  Future<void> addStopToLine({
    required String lineId,
    required String name,
    required String time,
    required String returnTime,
    required int insertAfterOrder,
    required bool isShared,
    required double latitude,
    required double longitude,
  }) async {
    await repository.addStopToLine(
      lineId: lineId,
      name: name,
      time: time,
      returnTime: returnTime,
      insertAfterOrder: insertAfterOrder,
      isShared: isShared,
      latitude: latitude,
      longitude: longitude,
      actorEmail: _currentUser?.email ?? 'admin@mundiapolis.ma',
    );
    await refreshData();
  }

  Future<void> reorderPassages(String lineId, List<String> orderedIds) async {
    await repository.reorderPassages(lineId: lineId, orderedIds: orderedIds);
    await refreshData();
  }

  Future<void> updatePassage(PassageModel passage) async {
    await repository.updatePassage(passage);
    await refreshData();
  }

  Future<void> deletePassage(String passageId) async {
    await repository.deletePassage(passageId);
    await refreshData();
  }

  Future<ComplaintModel> submitComplaint({
    required String lineId,
    required String lineNumber,
    required String type,
    required String description,
    String? photoName,
  }) async {
    final comp = await repository.createComplaint(
      author: _currentUser!,
      lineId: lineId,
      lineNumber: lineNumber,
      type: type,
      description: description,
      photoName: photoName,
    );
    await refreshData();
    return comp;
  }

  Future<void> updateComplaint({
    required String complaintId,
    required ComplaintStatus status,
    required String adminResponse,
  }) async {
    await repository.updateComplaint(
      complaintId: complaintId,
      status: status,
      adminResponse: adminResponse,
      actorEmail: _currentUser?.email ?? 'admin@mundiapolis.ma',
    );
    await refreshData();
  }

  Future<void> markNotificationRead(String id) async {
    await repository.markNotificationRead(id);
    await refreshData();
  }

  @override
  void dispose() {
    _busSub?.cancel();
    _localTrackingTimer?.cancel();
    repository.dispose();
    super.dispose();
  }
}
