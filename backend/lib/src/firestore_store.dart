import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:mundiapolis_shared/mundiapolis_shared.dart';

import 'firestore_mapper.dart';
import 'seed_data.dart';
import 'transport_store.dart';

/// Cloud Firestore REST API v1 implementation of [TransportStore].
/// Works with any Firebase project configured via `FIREBASE_PROJECT_ID`
/// (and optional `FIREBASE_API_KEY` or `FIREBASE_BEARER_TOKEN`).
class FirestoreTransportStore implements TransportStore {
  FirestoreTransportStore({
    required this.projectId,
    this.apiKey,
    this.bearerToken,
    http.Client? client,
  }) : _client = client ?? http.Client();

  final String projectId;
  final String? apiKey;
  final String? bearerToken;
  final http.Client _client;

  String get _baseUrl =>
      'https://firestore.googleapis.com/v1/projects/$projectId/databases/(default)/documents';

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (bearerToken != null && bearerToken!.isNotEmpty)
          'Authorization': 'Bearer $bearerToken',
      };

  Uri _collectionUri(String collection, [String? docId]) {
    final path = docId == null ? '$_baseUrl/$collection' : '$_baseUrl/$collection/$docId';
    if (apiKey != null && apiKey!.isNotEmpty) {
      return Uri.parse('$path?key=$apiKey');
    }
    return Uri.parse(path);
  }

  Future<List<Map<String, dynamic>>> _listCollection(String collection) async {
    final res = await _client.get(_collectionUri(collection), headers: _headers);
    if (res.statusCode == 404) return [];
    if (res.statusCode >= 400) {
      throw StateError(
          'Firestore GET $collection failed (${res.statusCode}): ${res.body}');
    }
    final decoded = jsonDecode(res.body) as Map<String, dynamic>;
    final docs = decoded['documents'] as List<dynamic>? ?? [];
    return docs
        .whereType<Map<String, dynamic>>()
        .map(FirestoreMapper.fromFirestoreDocument)
        .toList();
  }

  Future<Map<String, dynamic>?> _getDoc(String collection, String id) async {
    final res =
        await _client.get(_collectionUri(collection, id), headers: _headers);
    if (res.statusCode == 404) return null;
    if (res.statusCode >= 400) {
      throw StateError(
          'Firestore GET $collection/$id failed (${res.statusCode}): ${res.body}');
    }
    return FirestoreMapper.fromFirestoreDocument(
        jsonDecode(res.body) as Map<String, dynamic>);
  }

  Future<void> _putDoc(
      String collection, String id, Map<String, dynamic> data) async {
    final payload = FirestoreMapper.toFirestoreDocument(data);
    final res = await _client.patch(
      _collectionUri(collection, id),
      headers: _headers,
      body: jsonEncode(payload),
    );
    if (res.statusCode >= 400) {
      throw StateError(
          'Firestore PATCH $collection/$id failed (${res.statusCode}): ${res.body}');
    }
  }

  Future<void> _deleteDoc(String collection, String id) async {
    final res =
        await _client.delete(_collectionUri(collection, id), headers: _headers);
    if (res.statusCode >= 400 && res.statusCode != 404) {
      throw StateError(
          'Firestore DELETE $collection/$id failed (${res.statusCode}): ${res.body}');
    }
  }

  @override
  Future<void> init() async {
    final zones = await _listCollection('zones');
    if (zones.isNotEmpty) return;

    for (final u in SeedData.initialUsers()) {
      await _putDoc('users', u.user.id, {
        ...u.user.toJson(),
        'passwordHash': u.passwordHash,
      });
    }
    for (final z in SeedData.initialZones()) {
      await _putDoc('zones', z.id, z.toJson());
    }
    for (final l in SeedData.initialLines()) {
      await _putDoc('lines', l.id, l.toJson());
    }
    for (final s in SeedData.initialStops()) {
      await _putDoc('stops', s.id, s.toJson());
    }
    for (final p in SeedData.initialPassages()) {
      await _putDoc('passages', p.id, p.toJson());
    }
    for (final b in SeedData.initialBuses()) {
      await _putDoc('buses', b.lineId, b.toJson());
    }
    for (final c in SeedData.initialComplaints()) {
      await _putDoc('complaints', c.id, c.toJson());
    }
    for (final n in SeedData.initialNotifications()) {
      await _putDoc('notifications', n.id, n.toJson());
    }
    for (final a in SeedData.initialAuditLogs()) {
      await _putDoc('auditLogs', a.id, a.toJson());
    }
  }

  @override
  Future<StoredUser?> findUserByEmail(String email) async {
    final target = email.trim().toLowerCase();
    final docs = await _listCollection('users');
    for (final doc in docs) {
      if ((doc['email'] as String? ?? '').toLowerCase() == target) {
        return StoredUser(
          user: UserModel.fromJson(doc),
          passwordHash: doc['passwordHash'] as String? ?? '',
        );
      }
    }
    return null;
  }

  @override
  Future<StoredUser?> findUserById(String id) async {
    final doc = await _getDoc('users', id);
    if (doc == null) return null;
    return StoredUser(
      user: UserModel.fromJson(doc),
      passwordHash: doc['passwordHash'] as String? ?? '',
    );
  }

  @override
  Future<List<UserModel>> listUsers() async {
    final docs = await _listCollection('users');
    return docs.map(UserModel.fromJson).toList();
  }

  @override
  Future<UserModel> saveUser(StoredUser user) async {
    await _putDoc('users', user.user.id, {
      ...user.user.toJson(),
      'passwordHash': user.passwordHash,
    });
    return user.user;
  }

  @override
  Future<List<ZoneModel>> listZones() async {
    final docs = await _listCollection('zones');
    return docs.map(ZoneModel.fromJson).toList();
  }

  @override
  Future<List<BusLineModel>> listLines() async {
    final docs = await _listCollection('lines');
    final list = docs.map(BusLineModel.fromJson).toList()
      ..sort((a, b) => a.number.compareTo(b.number));
    return list;
  }

  @override
  Future<BusLineModel?> findLineById(String id) async {
    final doc = await _getDoc('lines', id);
    return doc == null ? null : BusLineModel.fromJson(doc);
  }

  @override
  Future<BusLineModel> saveLine(BusLineModel line) async {
    await _putDoc('lines', line.id, line.toJson());
    return line;
  }

  @override
  Future<void> deleteLine(String lineId) async {
    await _deleteDoc('lines', lineId);
    final passages = await listPassages(lineId: lineId);
    for (final p in passages) {
      await _deleteDoc('passages', p.id);
    }
    await _deleteDoc('buses', lineId);
  }

  @override
  Future<List<StopModel>> listStops() async {
    final docs = await _listCollection('stops');
    return docs.map(StopModel.fromJson).toList();
  }

  @override
  Future<StopModel> saveStop(StopModel stop) async {
    await _putDoc('stops', stop.id, stop.toJson());
    return stop;
  }

  @override
  Future<List<PassageModel>> listPassages({String? lineId}) async {
    final docs = await _listCollection('passages');
    final list = docs
        .map(PassageModel.fromJson)
        .where((p) => lineId == null || p.lineId == lineId)
        .toList()
      ..sort((a, b) => a.order.compareTo(b.order));
    return list;
  }

  @override
  Future<PassageModel> savePassage(PassageModel passage) async {
    await _putDoc('passages', passage.id, passage.toJson());
    return passage;
  }

  @override
  Future<void> saveAllPassagesForLine(
      String lineId, List<PassageModel> passages) async {
    final existing = await listPassages(lineId: lineId);
    for (final p in existing) {
      await _deleteDoc('passages', p.id);
    }
    for (final p in passages) {
      await _putDoc('passages', p.id, p.toJson());
    }
  }

  @override
  Future<void> deletePassage(String passageId) async {
    await _deleteDoc('passages', passageId);
  }

  @override
  Future<List<BusTrackingModel>> listBuses() async {
    final docs = await _listCollection('buses');
    return docs.map(BusTrackingModel.fromJson).toList();
  }

  @override
  Future<BusTrackingModel?> findBusByLineId(String lineId) async {
    final doc = await _getDoc('buses', lineId);
    return doc == null ? null : BusTrackingModel.fromJson(doc);
  }

  @override
  Future<BusTrackingModel> saveBus(BusTrackingModel bus) async {
    await _putDoc('buses', bus.lineId, bus.toJson());
    return bus;
  }

  @override
  Future<List<ComplaintModel>> listComplaints({String? authorId}) async {
    final docs = await _listCollection('complaints');
    final list = docs
        .map(ComplaintModel.fromJson)
        .where((c) => authorId == null || c.authorId == authorId)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  @override
  Future<ComplaintModel?> findComplaintById(String id) async {
    final doc = await _getDoc('complaints', id);
    return doc == null ? null : ComplaintModel.fromJson(doc);
  }

  @override
  Future<ComplaintModel> saveComplaint(ComplaintModel complaint) async {
    await _putDoc('complaints', complaint.id, complaint.toJson());
    return complaint;
  }

  @override
  Future<List<AppNotificationModel>> listNotifications({String? userId}) async {
    final docs = await _listCollection('notifications');
    final list = docs
        .map(AppNotificationModel.fromJson)
        .where((n) => userId == null || n.userId == 'all' || n.userId == userId)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  @override
  Future<AppNotificationModel> saveNotification(
      AppNotificationModel notification) async {
    await _putDoc('notifications', notification.id, notification.toJson());
    return notification;
  }

  @override
  Future<List<AuditLogModel>> listAuditLogs() async {
    final docs = await _listCollection('auditLogs');
    final list = docs.map(AuditLogModel.fromJson).toList()
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return list;
  }

  @override
  Future<AuditLogModel> addAuditLog(AuditLogModel log) async {
    await _putDoc('auditLogs', log.id, log.toJson());
    return log;
  }
}
