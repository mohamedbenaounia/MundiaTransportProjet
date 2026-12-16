import 'dart:convert';
import 'dart:io';

import 'package:mundiapolis_shared/mundiapolis_shared.dart';

import 'seed_data.dart';

abstract class TransportStore {
  Future<void> init();

  Future<StoredUser?> findUserByEmail(String email);
  Future<StoredUser?> findUserById(String id);
  Future<List<UserModel>> listUsers();
  Future<UserModel> saveUser(StoredUser user);

  Future<List<ZoneModel>> listZones();
  Future<List<BusLineModel>> listLines();
  Future<BusLineModel?> findLineById(String id);
  Future<BusLineModel> saveLine(BusLineModel line);
  Future<void> deleteLine(String lineId);

  Future<List<StopModel>> listStops();
  Future<StopModel> saveStop(StopModel stop);

  Future<List<PassageModel>> listPassages({String? lineId});
  Future<PassageModel> savePassage(PassageModel passage);
  Future<void> saveAllPassagesForLine(
      String lineId, List<PassageModel> passages);
  Future<void> deletePassage(String passageId);

  Future<List<BusTrackingModel>> listBuses();
  Future<BusTrackingModel?> findBusByLineId(String lineId);
  Future<BusTrackingModel> saveBus(BusTrackingModel bus);

  Future<List<ComplaintModel>> listComplaints({String? authorId});
  Future<ComplaintModel?> findComplaintById(String id);
  Future<ComplaintModel> saveComplaint(ComplaintModel complaint);

  Future<List<AppNotificationModel>> listNotifications({String? userId});
  Future<AppNotificationModel> saveNotification(
      AppNotificationModel notification);

  Future<List<AuditLogModel>> listAuditLogs();
  Future<AuditLogModel> addAuditLog(AuditLogModel log);
}

class LocalTransportStore implements TransportStore {
  LocalTransportStore({this.storageFile});

  final File? storageFile;

  final Map<String, StoredUser> _users = {};
  final Map<String, ZoneModel> _zones = {};
  final Map<String, BusLineModel> _lines = {};
  final Map<String, StopModel> _stops = {};
  final Map<String, PassageModel> _passages = {};
  final Map<String, BusTrackingModel> _buses = {};
  final Map<String, ComplaintModel> _complaints = {};
  final Map<String, AppNotificationModel> _notifications = {};
  final List<AuditLogModel> _auditLogs = [];

  @override
  Future<void> init() async {
    if (storageFile != null && await storageFile!.exists()) {
      final raw = await storageFile!.readAsString();
      if (raw.trim().isNotEmpty) {
        _loadFromJson(jsonDecode(raw) as Map<String, dynamic>);
        return;
      }
    }
    _seed();
    await _persist();
  }

  void _seed() {
    for (final u in SeedData.initialUsers()) {
      _users[u.user.id] = u;
    }
    for (final z in SeedData.initialZones()) {
      _zones[z.id] = z;
    }
    for (final l in SeedData.initialLines()) {
      _lines[l.id] = l;
    }
    for (final s in SeedData.initialStops()) {
      _stops[s.id] = s;
    }
    for (final p in SeedData.initialPassages()) {
      _passages[p.id] = p;
    }
    for (final b in SeedData.initialBuses()) {
      _buses[b.lineId] = b;
    }
    for (final c in SeedData.initialComplaints()) {
      _complaints[c.id] = c;
    }
    for (final n in SeedData.initialNotifications()) {
      _notifications[n.id] = n;
    }
    _auditLogs
      ..clear()
      ..addAll(SeedData.initialAuditLogs());
  }

  void _loadFromJson(Map<String, dynamic> data) {
    _users.clear();
    for (final item in (data['users'] as List<dynamic>? ?? [])) {
      final su = StoredUser.fromJson(item as Map<String, dynamic>);
      _users[su.user.id] = su;
    }
    _zones.clear();
    for (final item in (data['zones'] as List<dynamic>? ?? [])) {
      final z = ZoneModel.fromJson(item as Map<String, dynamic>);
      _zones[z.id] = z;
    }
    _lines.clear();
    for (final item in (data['lines'] as List<dynamic>? ?? [])) {
      final l = BusLineModel.fromJson(item as Map<String, dynamic>);
      _lines[l.id] = l;
    }
    _stops.clear();
    for (final item in (data['stops'] as List<dynamic>? ?? [])) {
      final s = StopModel.fromJson(item as Map<String, dynamic>);
      _stops[s.id] = s;
    }
    _passages.clear();
    for (final item in (data['passages'] as List<dynamic>? ?? [])) {
      final p = PassageModel.fromJson(item as Map<String, dynamic>);
      _passages[p.id] = p;
    }
    _buses.clear();
    for (final item in (data['buses'] as List<dynamic>? ?? [])) {
      final b = BusTrackingModel.fromJson(item as Map<String, dynamic>);
      _buses[b.lineId] = b;
    }
    _complaints.clear();
    for (final item in (data['complaints'] as List<dynamic>? ?? [])) {
      final c = ComplaintModel.fromJson(item as Map<String, dynamic>);
      _complaints[c.id] = c;
    }
    _notifications.clear();
    for (final item in (data['notifications'] as List<dynamic>? ?? [])) {
      final n = AppNotificationModel.fromJson(item as Map<String, dynamic>);
      _notifications[n.id] = n;
    }
    _auditLogs.clear();
    for (final item in (data['auditLogs'] as List<dynamic>? ?? [])) {
      _auditLogs.add(AuditLogModel.fromJson(item as Map<String, dynamic>));
    }
  }

  Future<void> _persist() async {
    if (storageFile == null) return;
    await storageFile!.parent.create(recursive: true);
    final payload = {
      'users': _users.values.map((e) => e.toJson()).toList(),
      'zones': _zones.values.map((e) => e.toJson()).toList(),
      'lines': _lines.values.map((e) => e.toJson()).toList(),
      'stops': _stops.values.map((e) => e.toJson()).toList(),
      'passages': _passages.values.map((e) => e.toJson()).toList(),
      'buses': _buses.values.map((e) => e.toJson()).toList(),
      'complaints': _complaints.values.map((e) => e.toJson()).toList(),
      'notifications': _notifications.values.map((e) => e.toJson()).toList(),
      'auditLogs': _auditLogs.map((e) => e.toJson()).toList(),
    };
    await storageFile!.writeAsString(
      const JsonEncoder.withIndent('  ').convert(payload),
    );
  }

  @override
  Future<StoredUser?> findUserByEmail(String email) async {
    final target = email.trim().toLowerCase();
    for (final su in _users.values) {
      if (su.user.email.toLowerCase() == target) return su;
    }
    return null;
  }

  @override
  Future<StoredUser?> findUserById(String id) async => _users[id];

  @override
  Future<List<UserModel>> listUsers() async =>
      _users.values.map((e) => e.user).toList();

  @override
  Future<UserModel> saveUser(StoredUser user) async {
    _users[user.user.id] = user;
    await _persist();
    return user.user;
  }

  @override
  Future<List<ZoneModel>> listZones() async => _zones.values.toList();

  @override
  Future<List<BusLineModel>> listLines() async {
    final list = _lines.values.toList()
      ..sort((a, b) => a.number.compareTo(b.number));
    return list;
  }

  @override
  Future<BusLineModel?> findLineById(String id) async => _lines[id];

  @override
  Future<BusLineModel> saveLine(BusLineModel line) async {
    _lines[line.id] = line;
    await _persist();
    return line;
  }

  @override
  Future<void> deleteLine(String lineId) async {
    _lines.remove(lineId);
    _passages.removeWhere((_, p) => p.lineId == lineId);
    _buses.remove(lineId);
    await _persist();
  }

  @override
  Future<List<StopModel>> listStops() async => _stops.values.toList();

  @override
  Future<StopModel> saveStop(StopModel stop) async {
    _stops[stop.id] = stop;
    await _persist();
    return stop;
  }

  @override
  Future<List<PassageModel>> listPassages({String? lineId}) async {
    final filtered = _passages.values
        .where((p) => lineId == null || p.lineId == lineId)
        .toList()
      ..sort((a, b) => a.order.compareTo(b.order));
    return filtered;
  }

  @override
  Future<PassageModel> savePassage(PassageModel passage) async {
    _passages[passage.id] = passage;
    await _persist();
    return passage;
  }

  @override
  Future<void> saveAllPassagesForLine(
      String lineId, List<PassageModel> passages) async {
    _passages.removeWhere((_, p) => p.lineId == lineId);
    for (final p in passages) {
      _passages[p.id] = p;
    }
    await _persist();
  }

  @override
  Future<void> deletePassage(String passageId) async {
    _passages.remove(passageId);
    await _persist();
  }

  @override
  Future<List<BusTrackingModel>> listBuses() async => _buses.values.toList();

  @override
  Future<BusTrackingModel?> findBusByLineId(String lineId) async =>
      _buses[lineId];

  @override
  Future<BusTrackingModel> saveBus(BusTrackingModel bus) async {
    _buses[bus.lineId] = bus;
    await _persist();
    return bus;
  }

  @override
  Future<List<ComplaintModel>> listComplaints({String? authorId}) async {
    final list = _complaints.values
        .where((c) => authorId == null || c.authorId == authorId)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  @override
  Future<ComplaintModel?> findComplaintById(String id) async =>
      _complaints[id];

  @override
  Future<ComplaintModel> saveComplaint(ComplaintModel complaint) async {
    _complaints[complaint.id] = complaint;
    await _persist();
    return complaint;
  }

  @override
  Future<List<AppNotificationModel>> listNotifications({String? userId}) async {
    final list = _notifications.values
        .where((n) => userId == null || n.userId == 'all' || n.userId == userId)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  @override
  Future<AppNotificationModel> saveNotification(
      AppNotificationModel notification) async {
    _notifications[notification.id] = notification;
    await _persist();
    return notification;
  }

  @override
  Future<List<AuditLogModel>> listAuditLogs() async =>
      List.unmodifiable(_auditLogs.reversed);

  @override
  Future<AuditLogModel> addAuditLog(AuditLogModel log) async {
    _auditLogs.add(log);
    await _persist();
    return log;
  }
}
