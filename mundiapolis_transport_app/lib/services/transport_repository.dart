import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'package:mundiapolis_shared/mundiapolis_shared.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import 'local_seed_cache.dart';

abstract class TransportRepository {
  Future<UserModel> login({
    required String email,
    required String password,
    required UserRole expectedRole,
  });

  Future<UserModel> loginWithGoogle({
    required String email,
    required String name,
    required UserRole expectedRole,
  });

  Future<String> sendPasswordReset(String email);

  Future<void> changePassword({
    required String userId,
    required String oldPassword,
    required String newPassword,
  });

  Future<BootstrapBundle> loadBootstrap({String? userId});

  Future<UserModel> updateUserStop({
    required String userId,
    required String zoneId,
    required String stopId,
  });

  Future<UserModel> toggleNotify17({
    required String userId,
    required bool notifyAt17,
  });

  Future<UserModel> updateUserProfile({
    required String userId,
    required String name,
  });

  Future<BusLineModel> createLine({
    required String number,
    required String departureTime,
    required String returnDepartureTime,
    required String departurePoint,
    required String destination,
    required String zoneId,
    required String actorEmail,
  });

  Future<BusLineModel> updateLine({
    required BusLineModel line,
    required String actorEmail,
  });

  Future<void> deleteLine(String lineId);

  Future<List<PassageModel>> addStopToLine({
    required String lineId,
    required String name,
    required String time,
    required String returnTime,
    required int insertAfterOrder,
    required bool isShared,
    required double latitude,
    required double longitude,
    required String actorEmail,
  });

  Future<List<PassageModel>> reorderPassages({
    required String lineId,
    required List<String> orderedIds,
  });

  Future<PassageModel> updatePassage(PassageModel passage);

  Future<List<PassageModel>> deletePassage(String passageId);

  Future<BusTrackingModel> stepBus(String lineId);

  Future<BusTrackingModel> toggleBusGps({
    required String lineId,
    required bool isGpsActive,
  });

  Future<ComplaintModel> createComplaint({
    required UserModel author,
    required String lineId,
    required String lineNumber,
    required String type,
    required String description,
    String? photoName,
  });

  Future<ComplaintModel> updateComplaint({
    required String complaintId,
    required ComplaintStatus status,
    required String adminResponse,
    required String actorEmail,
  });

  Future<void> markNotificationRead(String notificationId);

  Stream<List<BusTrackingModel>> watchBuses();

  void dispose();
}

/// Connects to the Dart Shelf backend (`http://localhost:8080`) with automatic
/// offline/cached fallback when the backend server is unreachable.
class DartBackendRepository implements TransportRepository {
  DartBackendRepository({
    this.baseUrl = 'http://localhost:8080',
    this.enableWebSocket = true,
    http.Client? client,
  }) : _client = client ?? http.Client();

  final String baseUrl;
  final bool enableWebSocket;
  final http.Client _client;
  final StreamController<List<BusTrackingModel>> _busController =
      StreamController<List<BusTrackingModel>>.broadcast();
  WebSocketChannel? _wsChannel;

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
  }) async {
    final uri = Uri.parse('$baseUrl$path');
    final headers = {'Content-Type': 'application/json'};
    late http.Response res;
    switch (method) {
      case 'GET':
        res = await _client
            .get(uri, headers: headers)
            .timeout(const Duration(seconds: 3));
      case 'POST':
        res = await _client
            .post(uri, headers: headers, body: jsonEncode(body ?? {}))
            .timeout(const Duration(seconds: 3));
      case 'PUT':
        res = await _client
            .put(uri, headers: headers, body: jsonEncode(body ?? {}))
            .timeout(const Duration(seconds: 3));
      case 'PATCH':
        res = await _client
            .patch(uri, headers: headers, body: jsonEncode(body ?? {}))
            .timeout(const Duration(seconds: 3));
      case 'DELETE':
        res = await _client
            .delete(uri, headers: headers)
            .timeout(const Duration(seconds: 3));
      default:
        throw UnsupportedError('Method $method not supported');
    }

    if (res.body.trim().isEmpty) {
      if (res.statusCode >= 400) {
        throw StateError('Empty error response (${res.statusCode})');
      }
      return {};
    }

    final decoded = jsonDecode(res.body);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Unexpected JSON payload');
    }

    if (res.statusCode >= 400) {
      if (decoded.containsKey('code') || decoded.containsKey('message')) {
        throw AuthException(
          code: decoded['code'] as String? ?? 'API_ERROR',
          message: decoded['message'] as String? ??
              'Erreur serveur (${res.statusCode})',
        );
      }
      throw StateError('HTTP error (${res.statusCode})');
    }
    return decoded;
  }

  @override
  Future<UserModel> login({
    required String email,
    required String password,
    required UserRole expectedRole,
  }) async {
    try {
      final res = await _request('POST', '/api/auth/login', body: {
        'email': email,
        'password': password,
        'role': expectedRole.name,
      });
      return UserModel.fromJson(res['user'] as Map<String, dynamic>);
    } on AuthException {
      rethrow;
    } catch (_) {
      return _localLogin(email: email, password: password, expectedRole: expectedRole);
    }
  }

  UserModel _localLogin({
    required String email,
    required String password,
    required UserRole expectedRole,
  }) {
    final normalized = email.trim().toLowerCase();
    if (!DomainValidators.isMundiapolisEmail(normalized)) {
      throw AuthException(
        code: 'DOMAIN_NOT_ALLOWED',
        message:
            'Seules les adresses @mundiapolis.ma peuvent se connecter. Vérifiez votre adresse e-mail.',
      );
    }
    final user = LocalFallbackData.users[normalized];
    final expectedPass = LocalFallbackData.passwords[normalized];
    if (user == null || expectedPass != password) {
      throw AuthException(
        code: 'INVALID_CREDENTIALS',
        message:
            'Vérifiez vos informations et réessayez, ou réinitialisez votre mot de passe.',
      );
    }
    if (user.role != expectedRole) {
      throw AuthException(
        code: 'ROLE_MISMATCH',
        message: user.role == UserRole.admin
            ? 'Ce compte est un compte administrateur. Utilisez l\'espace Administration.'
            : 'Ce compte n\'a pas les droits administrateur.',
      );
    }
    return user;
  }

  @override
  Future<UserModel> loginWithGoogle({
    required String email,
    required String name,
    required UserRole expectedRole,
  }) async {
    try {
      final res = await _request('POST', '/api/auth/google', body: {
        'email': email,
        'name': name,
        'role': expectedRole.name,
      });
      return UserModel.fromJson(res['user'] as Map<String, dynamic>);
    } on AuthException {
      rethrow;
    } catch (_) {
      final normalized = email.trim().toLowerCase();
      if (!DomainValidators.isMundiapolisEmail(normalized)) {
        throw AuthException(
          code: 'DOMAIN_NOT_ALLOWED',
          message:
              'Seules les adresses @mundiapolis.ma peuvent se connecter via Google.',
        );
      }
      return LocalFallbackData.users[normalized] ??
          UserModel(
            id: 'user_google',
            name: name.isEmpty ? 'Étudiant Mundiapolis' : name,
            email: normalized,
            role: expectedRole,
            studentNumber: '2026-1042',
          );
    }
  }

  @override
  Future<String> sendPasswordReset(String email) async {
    try {
      final res = await _request('POST', '/api/auth/forgot-password', body: {
        'email': email,
      });
      return res['message'] as String? ??
          'Un lien de réinitialisation a été envoyé.';
    } on AuthException {
      rethrow;
    } catch (_) {
      if (!DomainValidators.isMundiapolisEmail(email)) {
        throw AuthException(
          code: 'DOMAIN_NOT_ALLOWED',
          message: 'Entrez une adresse e-mail @mundiapolis.ma valide.',
        );
      }
      return 'Un lien de réinitialisation a été envoyé à ${email.trim().toLowerCase()}.';
    }
  }

  @override
  Future<void> changePassword({
    required String userId,
    required String oldPassword,
    required String newPassword,
  }) async {
    try {
      await _request('POST', '/api/auth/change-password', body: {
        'userId': userId,
        'oldPassword': oldPassword,
        'newPassword': newPassword,
      });
    } on AuthException {
      rethrow;
    } catch (_) {
      if (newPassword.length < 6) {
        throw AuthException(
          code: 'WEAK_PASSWORD',
          message: 'Minimum 6 caractères requis.',
        );
      }
    }
  }

  @override
  Future<BootstrapBundle> loadBootstrap({String? userId}) async {
    try {
      final query = userId == null ? '' : '?userId=$userId';
      final data = await _request('GET', '/api/bootstrap$query');
      final adminDash = await _request('GET', '/api/admin/dashboard');

      return BootstrapBundle(
        zones: (data['zones'] as List<dynamic>)
            .map((e) => ZoneModel.fromJson(e as Map<String, dynamic>))
            .toList(),
        lines: (data['lines'] as List<dynamic>)
            .map((e) => BusLineModel.fromJson(e as Map<String, dynamic>))
            .toList(),
        stops: (data['stops'] as List<dynamic>)
            .map((e) => StopModel.fromJson(e as Map<String, dynamic>))
            .toList(),
        passages: (data['passages'] as List<dynamic>)
            .map((e) => PassageModel.fromJson(e as Map<String, dynamic>))
            .toList(),
        buses: (data['buses'] as List<dynamic>)
            .map((e) => BusTrackingModel.fromJson(e as Map<String, dynamic>))
            .toList(),
        notifications: (data['notifications'] as List<dynamic>)
            .map((e) => AppNotificationModel.fromJson(e as Map<String, dynamic>))
            .toList(),
        complaints: (data['complaints'] as List<dynamic>)
            .map((e) => ComplaintModel.fromJson(e as Map<String, dynamic>))
            .toList(),
        studentsCount: (data['studentsCount'] as num?)?.toInt() ?? 350,
        auditLogs: (adminDash['auditLogs'] as List<dynamic>? ?? [])
            .map((e) => AuditLogModel.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
    } catch (_) {
      return BootstrapBundle(
        zones: List.of(LocalFallbackData.zones),
        lines: List.of(LocalFallbackData.lines),
        stops: List.of(LocalFallbackData.stops),
        passages: List.of(LocalFallbackData.passages),
        buses: List.of(LocalFallbackData.buses),
        notifications: List.of(LocalFallbackData.notifications),
        complaints: List.of(LocalFallbackData.complaints),
        studentsCount: 350,
        auditLogs: List.of(LocalFallbackData.auditLogs),
        isFromCache: true,
      );
    }
  }

  @override
  Future<UserModel> updateUserStop({
    required String userId,
    required String zoneId,
    required String stopId,
  }) async {
    try {
      final res = await _request('PUT', '/api/users/$userId/stop', body: {
        'zoneId': zoneId,
        'stopId': stopId,
      });
      return UserModel.fromJson(res['user'] as Map<String, dynamic>);
    } catch (_) {
      final entry = LocalFallbackData.users.entries
          .where((e) => e.value.id == userId)
          .firstOrNull;
      final updated = (entry?.value ?? LocalFallbackData.users.values.first)
          .copyWith(selectedZoneId: zoneId, selectedStopId: stopId);
      if (entry != null) LocalFallbackData.users[entry.key] = updated;
      return updated;
    }
  }

  @override
  Future<UserModel> toggleNotify17({
    required String userId,
    required bool notifyAt17,
  }) async {
    try {
      final res = await _request('PUT', '/api/users/$userId/notify17', body: {
        'notifyAt17': notifyAt17,
      });
      return UserModel.fromJson(res['user'] as Map<String, dynamic>);
    } catch (_) {
      final entry = LocalFallbackData.users.entries
          .where((e) => e.value.id == userId)
          .firstOrNull;
      final updated = (entry?.value ?? LocalFallbackData.users.values.first)
          .copyWith(notifyAt17: notifyAt17);
      if (entry != null) LocalFallbackData.users[entry.key] = updated;
      return updated;
    }
  }

  @override
  Future<UserModel> updateUserProfile({
    required String userId,
    required String name,
  }) async {
    try {
      final res = await _request('PUT', '/api/users/$userId', body: {
        'name': name,
      });
      return UserModel.fromJson(res['user'] as Map<String, dynamic>);
    } catch (_) {
      final entry = LocalFallbackData.users.entries
          .where((e) => e.value.id == userId)
          .firstOrNull;
      final updated = (entry?.value ?? LocalFallbackData.users.values.first)
          .copyWith(name: name);
      if (entry != null) LocalFallbackData.users[entry.key] = updated;
      return updated;
    }
  }

  @override
  Future<BusLineModel> createLine({
    required String number,
    required String departureTime,
    required String returnDepartureTime,
    required String departurePoint,
    required String destination,
    required String zoneId,
    required String actorEmail,
  }) async {
    try {
      final res = await _request('POST', '/api/lines', body: {
        'number': number,
        'departureTime': departureTime,
        'returnDepartureTime': returnDepartureTime,
        'departurePoint': departurePoint,
        'destination': destination,
        'zoneId': zoneId,
        'actorEmail': actorEmail,
      });
      return BusLineModel.fromJson(res['line'] as Map<String, dynamic>);
    } on AuthException {
      rethrow;
    } catch (_) {
      if (LocalFallbackData.lines
          .any((l) => l.number.toLowerCase() == number.trim().toLowerCase())) {
        throw AuthException(
          code: 'DUPLICATE_LINE',
          message: 'Une ligne portant le numéro "$number" existe déjà.',
        );
      }
      final zone = LocalFallbackData.zones.firstWhere(
        (z) => z.id == zoneId,
        orElse: () => LocalFallbackData.zones.first,
      );
      final id = 'line_${DateTime.now().millisecondsSinceEpoch}';
      final line = BusLineModel(
        id: id,
        number: number.trim(),
        zoneId: zone.id,
        zoneName: zone.name,
        departurePoint: departurePoint.trim(),
        destination: destination.trim().isEmpty ? 'Mundiapolis' : destination.trim(),
        departureTime: departureTime.trim(),
        returnDepartureTime: returnDepartureTime.trim(),
        status: LineStatus.active,
      );
      LocalFallbackData.lines.add(line);
      final stopId = 'stop_${DateTime.now().millisecondsSinceEpoch}';
      LocalFallbackData.stops.add(StopModel(
        id: stopId,
        name: line.departurePoint,
        zoneId: zone.id,
        latitude: 33.588,
        longitude: -7.545,
      ));
      LocalFallbackData.passages.addAll([
        PassageModel(
          id: 'pas_${id}_1',
          lineId: id,
          stopId: stopId,
          stopName: line.departurePoint,
          order: 1,
          time: line.departureTime,
          returnTime: '18:00',
        ),
        PassageModel(
          id: 'pas_${id}_2',
          lineId: id,
          stopId: 'stop_mundiapolis',
          stopName: line.destination,
          order: 2,
          time: '08:10',
          returnTime: line.returnDepartureTime,
          isShared: true,
        ),
      ]);
      LocalFallbackData.buses.add(BusTrackingModel(
        id: 'bus_$id',
        lineId: id,
        lineNumber: line.number,
        latitude: 33.588,
        longitude: -7.545,
        nextStopId: stopId,
        nextStopName: line.departurePoint,
        nextStopTime: line.departureTime,
        remainingMinutes: 7,
        distanceKm: 2.6,
        trafficStatus: 'Trafic fluide',
        isGpsActive: true,
        progressRatio: 0.25,
        updatedAt: DateTime.now(),
      ));
      return line;
    }
  }

  @override
  Future<BusLineModel> updateLine({
    required BusLineModel line,
    required String actorEmail,
  }) async {
    try {
      final res = await _request('PUT', '/api/lines/${line.id}', body: {
        ...line.toJson(),
        'actorEmail': actorEmail,
      });
      return BusLineModel.fromJson(res['line'] as Map<String, dynamic>);
    } on AuthException {
      rethrow;
    } catch (_) {
      final idx = LocalFallbackData.lines.indexWhere((l) => l.id == line.id);
      if (idx >= 0) LocalFallbackData.lines[idx] = line;
      return line;
    }
  }

  @override
  Future<void> deleteLine(String lineId) async {
    try {
      await _request('DELETE', '/api/lines/$lineId');
    } catch (_) {
      LocalFallbackData.lines.removeWhere((l) => l.id == lineId);
      LocalFallbackData.passages.removeWhere((p) => p.lineId == lineId);
      LocalFallbackData.buses.removeWhere((b) => b.lineId == lineId);
    }
  }

  @override
  Future<List<PassageModel>> addStopToLine({
    required String lineId,
    required String name,
    required String time,
    required String returnTime,
    required int insertAfterOrder,
    required bool isShared,
    required double latitude,
    required double longitude,
    required String actorEmail,
  }) async {
    try {
      final res = await _request('POST', '/api/lines/$lineId/stops', body: {
        'name': name,
        'time': time,
        'returnTime': returnTime,
        'insertAfterOrder': insertAfterOrder,
        'isShared': isShared,
        'latitude': latitude,
        'longitude': longitude,
        'actorEmail': actorEmail,
      });
      return (res['passages'] as List<dynamic>)
          .map((e) => PassageModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } on AuthException {
      rethrow;
    } catch (_) {
      final current = LocalFallbackData.passages
          .where((p) => p.lineId == lineId)
          .toList()
        ..sort((a, b) => a.order.compareTo(b.order));
      final insertIdx = insertAfterOrder.clamp(0, current.length);
      final prevTime = insertIdx > 0 ? current[insertIdx - 1].time : null;
      final nextTime =
          insertIdx < current.length ? current[insertIdx].time : null;
      final err = DomainValidators.validateStopChronology(
        newTime: time,
        previousTime: prevTime,
        nextTime: nextTime,
      );
      if (err != null) {
        throw AuthException(code: 'CHRONOLOGY_ERROR', message: err);
      }
      final line = LocalFallbackData.lines.firstWhere((l) => l.id == lineId);
      final stopId = 'stop_${DateTime.now().millisecondsSinceEpoch}';
      LocalFallbackData.stops.add(StopModel(
        id: stopId,
        name: name.trim(),
        zoneId: line.zoneId,
        latitude: latitude,
        longitude: longitude,
      ));
      current.insert(
        insertIdx,
        PassageModel(
          id: 'pas_${DateTime.now().millisecondsSinceEpoch}',
          lineId: lineId,
          stopId: stopId,
          stopName: name.trim(),
          order: insertIdx + 1,
          time: time.trim(),
          returnTime: returnTime.trim(),
          isShared: isShared,
        ),
      );
      final reindexed = [
        for (var i = 0; i < current.length; i++)
          current[i].copyWith(order: i + 1),
      ];
      LocalFallbackData.passages.removeWhere((p) => p.lineId == lineId);
      LocalFallbackData.passages.addAll(reindexed);
      return reindexed;
    }
  }

  @override
  Future<List<PassageModel>> reorderPassages({
    required String lineId,
    required List<String> orderedIds,
  }) async {
    try {
      final res = await _request('PUT', '/api/lines/$lineId/passages/reorder', body: {
        'orderedIds': orderedIds,
      });
      return (res['passages'] as List<dynamic>)
          .map((e) => PassageModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      final current = LocalFallbackData.passages
          .where((p) => p.lineId == lineId)
          .toList();
      final byId = {for (final p in current) p.id: p};
      final reordered = <PassageModel>[];
      for (final id in orderedIds) {
        final found = byId.remove(id);
        if (found != null) {
          reordered.add(found.copyWith(order: reordered.length + 1));
        }
      }
      LocalFallbackData.passages.removeWhere((p) => p.lineId == lineId);
      LocalFallbackData.passages.addAll(reordered);
      return reordered;
    }
  }

  @override
  Future<PassageModel> updatePassage(PassageModel passage) async {
    try {
      final res = await _request('PUT', '/api/passages/${passage.id}', body: {
        'time': passage.time,
        'stopName': passage.stopName,
      });
      return PassageModel.fromJson(res['passage'] as Map<String, dynamic>);
    } catch (_) {
      final idx =
          LocalFallbackData.passages.indexWhere((p) => p.id == passage.id);
      if (idx >= 0) LocalFallbackData.passages[idx] = passage;
      return passage;
    }
  }

  @override
  Future<List<PassageModel>> deletePassage(String passageId) async {
    try {
      final res = await _request('DELETE', '/api/passages/$passageId');
      return (res['passages'] as List<dynamic>)
          .map((e) => PassageModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      final target =
          LocalFallbackData.passages.firstWhere((p) => p.id == passageId);
      LocalFallbackData.passages.removeWhere((p) => p.id == passageId);
      final remaining = LocalFallbackData.passages
          .where((p) => p.lineId == target.lineId)
          .toList()
        ..sort((a, b) => a.order.compareTo(b.order));
      final reindexed = [
        for (var i = 0; i < remaining.length; i++)
          remaining[i].copyWith(order: i + 1),
      ];
      LocalFallbackData.passages
          .removeWhere((p) => p.lineId == target.lineId);
      LocalFallbackData.passages.addAll(reindexed);
      return reindexed;
    }
  }

  @override
  Future<BusTrackingModel> stepBus(String lineId) async {
    try {
      final res =
          await _request('POST', '/api/buses/$lineId/simulate-step');
      return BusTrackingModel.fromJson(res['bus'] as Map<String, dynamic>);
    } catch (_) {
      final idx = LocalFallbackData.buses.indexWhere((b) => b.lineId == lineId);
      final current = LocalFallbackData.buses[idx];
      if (!current.isGpsActive) return current;
      var ratio = current.progressRatio + 0.08;
      if (ratio >= 0.95) ratio = 0.15;
      final remKm =
          double.parse(((1 - ratio) * 4.5).clamp(0.3, 4.5).toStringAsFixed(1));
      final updated = current.copyWith(
        progressRatio: ratio,
        distanceKm: remKm,
        remainingMinutes: max(1, (remKm * 2.5).round()),
        updatedAt: DateTime.now(),
      );
      LocalFallbackData.buses[idx] = updated;
      return updated;
    }
  }

  @override
  Future<BusTrackingModel> toggleBusGps({
    required String lineId,
    required bool isGpsActive,
  }) async {
    try {
      final res = await _request('PUT', '/api/buses/$lineId/gps', body: {
        'isGpsActive': isGpsActive,
      });
      return BusTrackingModel.fromJson(res['bus'] as Map<String, dynamic>);
    } catch (_) {
      final idx = LocalFallbackData.buses.indexWhere((b) => b.lineId == lineId);
      final updated = LocalFallbackData.buses[idx].copyWith(
        isGpsActive: isGpsActive,
        trafficStatus:
            isGpsActive ? 'Trafic fluide' : 'Signal GPS indisponible',
        updatedAt: DateTime.now(),
      );
      LocalFallbackData.buses[idx] = updated;
      return updated;
    }
  }

  @override
  Future<ComplaintModel> createComplaint({
    required UserModel author,
    required String lineId,
    required String lineNumber,
    required String type,
    required String description,
    String? photoName,
  }) async {
    try {
      final res = await _request('POST', '/api/complaints', body: {
        'authorId': author.id,
        'authorName': author.name,
        'authorEmail': author.email,
        'lineId': lineId,
        'lineNumber': lineNumber,
        'type': type,
        'description': description,
        'photoName': photoName,
      });
      return ComplaintModel.fromJson(res['complaint'] as Map<String, dynamic>);
    } catch (_) {
      final seq =
          (LocalFallbackData.complaints.length + 1).toString().padLeft(3, '0');
      final c = ComplaintModel(
        id: 'comp_${DateTime.now().millisecondsSinceEpoch}',
        trackingCode: 'REC-2026-$seq',
        authorId: author.id,
        authorName: author.name,
        authorEmail: author.email,
        lineId: lineId,
        lineNumber: lineNumber,
        type: type,
        description: description,
        photoName: photoName,
        status: ComplaintStatus.aTraiter,
        createdAt: DateTime.now(),
      );
      LocalFallbackData.complaints.insert(0, c);
      return c;
    }
  }

  @override
  Future<ComplaintModel> updateComplaint({
    required String complaintId,
    required ComplaintStatus status,
    required String adminResponse,
    required String actorEmail,
  }) async {
    try {
      final res = await _request('PATCH', '/api/complaints/$complaintId', body: {
        'status': status.code,
        'adminResponse': adminResponse,
        'actorEmail': actorEmail,
      });
      return ComplaintModel.fromJson(res['complaint'] as Map<String, dynamic>);
    } catch (_) {
      final idx =
          LocalFallbackData.complaints.indexWhere((c) => c.id == complaintId);
      final updated = LocalFallbackData.complaints[idx].copyWith(
        status: status,
        adminResponse: adminResponse,
        updatedAt: DateTime.now(),
      );
      LocalFallbackData.complaints[idx] = updated;
      return updated;
    }
  }

  @override
  Future<void> markNotificationRead(String notificationId) async {
    try {
      await _request('PATCH', '/api/notifications/$notificationId/read');
    } catch (_) {
      final idx = LocalFallbackData.notifications
          .indexWhere((n) => n.id == notificationId);
      if (idx >= 0) {
        LocalFallbackData.notifications[idx] =
            LocalFallbackData.notifications[idx].copyWith(isRead: true);
      }
    }
  }

  @override
  Stream<List<BusTrackingModel>> watchBuses() {
    if (!enableWebSocket) return _busController.stream;
    try {
      final wsUrl = baseUrl.replaceFirst('http', 'ws');
      _wsChannel?.sink.close();
      _wsChannel = WebSocketChannel.connect(Uri.parse('$wsUrl/ws/tracking'));
      _wsChannel!.stream.listen(
        (event) {
          final decoded = jsonDecode(event as String) as Map<String, dynamic>;
          if (decoded['type'] == 'bus_update') {
            final buses = (decoded['buses'] as List<dynamic>)
                .map((e) => BusTrackingModel.fromJson(e as Map<String, dynamic>))
                .toList();
            if (!_busController.isClosed) _busController.add(buses);
          }
        },
        onError: (_) {},
      );
    } catch (_) {}
    return _busController.stream;
  }

  @override
  void dispose() {
    _wsChannel?.sink.close();
    _busController.close();
    _client.close();
  }
}

/// Direct Firebase SDK implementation (`FirebaseAuth` + `CloudFirestore`) used
/// automatically when `DefaultFirebaseOptions.isConfigured == true`.
class FirebaseDirectRepository implements TransportRepository {
  FirebaseDirectRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  @override
  Future<UserModel> login({
    required String email,
    required String password,
    required UserRole expectedRole,
  }) async {
    final normalized = email.trim().toLowerCase();
    if (!DomainValidators.isMundiapolisEmail(normalized)) {
      throw AuthException(
        code: 'DOMAIN_NOT_ALLOWED',
        message:
            'Seules les adresses @mundiapolis.ma peuvent se connecter. Vérifiez votre adresse e-mail.',
      );
    }
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: normalized,
        password: password,
      );
      final uid = cred.user!.uid;
      final doc = await _db.collection('users').doc(uid).get();
      final user = doc.exists
          ? UserModel.fromJson({...doc.data()!, 'id': uid})
          : UserModel(
              id: uid,
              name: cred.user!.displayName ?? normalized.split('@').first,
              email: normalized,
              role: expectedRole,
            );
      if (!doc.exists) {
        await _db.collection('users').doc(uid).set(user.toJson());
      }
      if (user.role != expectedRole) {
        await _auth.signOut();
        throw AuthException(
          code: 'ROLE_MISMATCH',
          message: 'Ce compte appartient à un autre espace.',
        );
      }
      return user;
    } on FirebaseAuthException catch (e) {
      throw AuthException(
        code: 'INVALID_CREDENTIALS',
        message: e.message ?? 'E-mail ou mot de passe incorrect.',
      );
    }
  }

  @override
  Future<UserModel> loginWithGoogle({
    required String email,
    required String name,
    required UserRole expectedRole,
  }) async {
    final provider = GoogleAuthProvider();
    provider.setCustomParameters({'hd': 'mundiapolis.ma'});
    final cred = await _auth.signInWithProvider(provider);
    final signedEmail = (cred.user?.email ?? email).toLowerCase();
    if (!DomainValidators.isMundiapolisEmail(signedEmail)) {
      await _auth.signOut();
      throw AuthException(
        code: 'DOMAIN_NOT_ALLOWED',
        message: 'Seules les adresses @mundiapolis.ma sont autorisées.',
      );
    }
    final uid = cred.user!.uid;
    final doc = await _db.collection('users').doc(uid).get();
    final user = doc.exists
        ? UserModel.fromJson({...doc.data()!, 'id': uid})
        : UserModel(
            id: uid,
            name: cred.user?.displayName ?? name,
            email: signedEmail,
            role: expectedRole,
          );
    if (!doc.exists) {
      await _db.collection('users').doc(uid).set(user.toJson());
    }
    return user;
  }

  @override
  Future<String> sendPasswordReset(String email) async {
    if (!DomainValidators.isMundiapolisEmail(email)) {
      throw AuthException(
        code: 'DOMAIN_NOT_ALLOWED',
        message: 'Entrez une adresse @mundiapolis.ma valide.',
      );
    }
    await _auth.sendPasswordResetEmail(email: email.trim().toLowerCase());
    return 'Un lien de réinitialisation a été envoyé à $email.';
  }

  @override
  Future<void> changePassword({
    required String userId,
    required String oldPassword,
    required String newPassword,
  }) async {
    await _auth.currentUser?.updatePassword(newPassword);
  }

  @override
  Future<BootstrapBundle> loadBootstrap({String? userId}) async {
    final zonesSnap = await _db.collection('zones').get();
    final linesSnap = await _db.collection('lines').get();
    final stopsSnap = await _db.collection('stops').get();
    final passagesSnap = await _db.collection('passages').get();
    final busesSnap = await _db.collection('buses').get();
    final notifSnap = await _db.collection('notifications').get();
    final compSnap = await _db.collection('complaints').get();

    return BootstrapBundle(
      zones: zonesSnap.docs.map((d) => ZoneModel.fromJson(d.data())).toList(),
      lines: linesSnap.docs.map((d) => BusLineModel.fromJson(d.data())).toList(),
      stops: stopsSnap.docs.map((d) => StopModel.fromJson(d.data())).toList(),
      passages: passagesSnap.docs
          .map((d) => PassageModel.fromJson(d.data()))
          .toList()
        ..sort((a, b) => a.order.compareTo(b.order)),
      buses:
          busesSnap.docs.map((d) => BusTrackingModel.fromJson(d.data())).toList(),
      notifications: notifSnap.docs
          .map((d) => AppNotificationModel.fromJson(d.data()))
          .toList(),
      complaints:
          compSnap.docs.map((d) => ComplaintModel.fromJson(d.data())).toList(),
      studentsCount: 350,
    );
  }

  @override
  Future<UserModel> updateUserStop({
    required String userId,
    required String zoneId,
    required String stopId,
  }) async {
    await _db.collection('users').doc(userId).update({
      'selectedZoneId': zoneId,
      'selectedStopId': stopId,
    });
    final doc = await _db.collection('users').doc(userId).get();
    return UserModel.fromJson(doc.data()!);
  }

  @override
  Future<UserModel> toggleNotify17({
    required String userId,
    required bool notifyAt17,
  }) async {
    await _db.collection('users').doc(userId).update({
      'notifyAt17': notifyAt17,
    });
    final doc = await _db.collection('users').doc(userId).get();
    return UserModel.fromJson(doc.data()!);
  }

  @override
  Future<UserModel> updateUserProfile({
    required String userId,
    required String name,
  }) async {
    await _db.collection('users').doc(userId).update({'name': name});
    final doc = await _db.collection('users').doc(userId).get();
    return UserModel.fromJson(doc.data()!);
  }

  @override
  Future<BusLineModel> createLine({
    required String number,
    required String departureTime,
    required String returnDepartureTime,
    required String departurePoint,
    required String destination,
    required String zoneId,
    required String actorEmail,
  }) async {
    final id = 'line_${DateTime.now().millisecondsSinceEpoch}';
    final zoneDoc = await _db.collection('zones').doc(zoneId).get();
    final line = BusLineModel(
      id: id,
      number: number,
      zoneId: zoneId,
      zoneName: zoneDoc.data()?['name'] as String? ?? zoneId,
      departurePoint: departurePoint,
      destination: destination,
      departureTime: departureTime,
      returnDepartureTime: returnDepartureTime,
      status: LineStatus.active,
    );
    await _db.collection('lines').doc(id).set(line.toJson());
    return line;
  }

  @override
  Future<BusLineModel> updateLine({
    required BusLineModel line,
    required String actorEmail,
  }) async {
    await _db.collection('lines').doc(line.id).set(line.toJson());
    return line;
  }

  @override
  Future<void> deleteLine(String lineId) async {
    await _db.collection('lines').doc(lineId).delete();
  }

  @override
  Future<List<PassageModel>> addStopToLine({
    required String lineId,
    required String name,
    required String time,
    required String returnTime,
    required int insertAfterOrder,
    required bool isShared,
    required double latitude,
    required double longitude,
    required String actorEmail,
  }) async {
    final stopId = 'stop_${DateTime.now().millisecondsSinceEpoch}';
    await _db.collection('stops').doc(stopId).set(StopModel(
          id: stopId,
          name: name,
          zoneId: 'zone_azhar',
          latitude: latitude,
          longitude: longitude,
        ).toJson());
    final pasId = 'pas_${DateTime.now().millisecondsSinceEpoch}';
    final passage = PassageModel(
      id: pasId,
      lineId: lineId,
      stopId: stopId,
      stopName: name,
      order: insertAfterOrder + 1,
      time: time,
      returnTime: returnTime,
      isShared: isShared,
    );
    await _db.collection('passages').doc(pasId).set(passage.toJson());
    final snap = await _db
        .collection('passages')
        .where('lineId', isEqualTo: lineId)
        .get();
    return snap.docs.map((d) => PassageModel.fromJson(d.data())).toList()
      ..sort((a, b) => a.order.compareTo(b.order));
  }

  @override
  Future<List<PassageModel>> reorderPassages({
    required String lineId,
    required List<String> orderedIds,
  }) async {
    for (var i = 0; i < orderedIds.length; i++) {
      await _db
          .collection('passages')
          .doc(orderedIds[i])
          .update({'order': i + 1});
    }
    final snap = await _db
        .collection('passages')
        .where('lineId', isEqualTo: lineId)
        .get();
    return snap.docs.map((d) => PassageModel.fromJson(d.data())).toList()
      ..sort((a, b) => a.order.compareTo(b.order));
  }

  @override
  Future<PassageModel> updatePassage(PassageModel passage) async {
    await _db.collection('passages').doc(passage.id).set(passage.toJson());
    return passage;
  }

  @override
  Future<List<PassageModel>> deletePassage(String passageId) async {
    final doc = await _db.collection('passages').doc(passageId).get();
    final lineId = doc.data()?['lineId'] as String? ?? '';
    await _db.collection('passages').doc(passageId).delete();
    final snap = await _db
        .collection('passages')
        .where('lineId', isEqualTo: lineId)
        .get();
    return snap.docs.map((d) => PassageModel.fromJson(d.data())).toList()
      ..sort((a, b) => a.order.compareTo(b.order));
  }

  @override
  Future<BusTrackingModel> stepBus(String lineId) async {
    final doc = await _db.collection('buses').doc(lineId).get();
    return BusTrackingModel.fromJson(doc.data()!);
  }

  @override
  Future<BusTrackingModel> toggleBusGps({
    required String lineId,
    required bool isGpsActive,
  }) async {
    await _db.collection('buses').doc(lineId).update({
      'isGpsActive': isGpsActive,
      'updatedAt': DateTime.now().toUtc().toIso8601String(),
    });
    final doc = await _db.collection('buses').doc(lineId).get();
    return BusTrackingModel.fromJson(doc.data()!);
  }

  @override
  Future<ComplaintModel> createComplaint({
    required UserModel author,
    required String lineId,
    required String lineNumber,
    required String type,
    required String description,
    String? photoName,
  }) async {
    final id = 'comp_${DateTime.now().millisecondsSinceEpoch}';
    final comp = ComplaintModel(
      id: id,
      trackingCode: 'REC-2026-${Random().nextInt(900) + 100}',
      authorId: author.id,
      authorName: author.name,
      authorEmail: author.email,
      lineId: lineId,
      lineNumber: lineNumber,
      type: type,
      description: description,
      photoName: photoName,
      status: ComplaintStatus.aTraiter,
      createdAt: DateTime.now().toUtc(),
    );
    await _db.collection('complaints').doc(id).set(comp.toJson());
    return comp;
  }

  @override
  Future<ComplaintModel> updateComplaint({
    required String complaintId,
    required ComplaintStatus status,
    required String adminResponse,
    required String actorEmail,
  }) async {
    await _db.collection('complaints').doc(complaintId).update({
      'status': status.code,
      'adminResponse': adminResponse,
      'updatedAt': DateTime.now().toUtc().toIso8601String(),
    });
    final doc = await _db.collection('complaints').doc(complaintId).get();
    return ComplaintModel.fromJson(doc.data()!);
  }

  @override
  Future<void> markNotificationRead(String notificationId) async {
    await _db
        .collection('notifications')
        .doc(notificationId)
        .update({'isRead': true});
  }

  @override
  Stream<List<BusTrackingModel>> watchBuses() {
    return _db.collection('buses').snapshots().map(
          (snap) => snap.docs
              .map((d) => BusTrackingModel.fromJson(d.data()))
              .toList(),
        );
  }

  @override
  void dispose() {}
}
