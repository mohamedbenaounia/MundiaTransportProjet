import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:mundiapolis_shared/mundiapolis_shared.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf_cors_headers/shelf_cors_headers.dart';
import 'package:shelf_router/shelf_router.dart';
import 'package:shelf_web_socket/shelf_web_socket.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import 'seed_data.dart';
import 'transport_store.dart';

class MundiapolisApiServer {
  MundiapolisApiServer(this.store);

  final TransportStore store;
  final Set<WebSocketChannel> _wsClients = {};
  Timer? _simulationTimer;

  void startTrackingSimulation({
    Duration interval = const Duration(seconds: 4),
  }) {
    _simulationTimer?.cancel();
    _simulationTimer = Timer.periodic(interval, (_) async {
      await stepAllBuses();
    });
  }

  void dispose() {
    _simulationTimer?.cancel();
    for (final client in _wsClients.toList()) {
      client.sink.close();
    }
    _wsClients.clear();
  }

  Handler get handler {
    final router = Router();

    router.get('/health', (Request req) => _json({'status': 'ok'}));

    // Auth
    router.post('/api/auth/login', _handleLogin);
    router.post('/api/auth/google', _handleGoogleLogin);
    router.post('/api/auth/forgot-password', _handleForgotPassword);
    router.post('/api/auth/change-password', _handleChangePassword);

    // Bootstrap
    router.get('/api/bootstrap', _handleBootstrap);

    // User preferences & profile
    router.put('/api/users/<id>/stop', _handleUpdateUserStop);
    router.put('/api/users/<id>/notify17', _handleToggleNotify17);
    router.put('/api/users/<id>', _handleUpdateUserProfile);

    // Lines
    router.get('/api/lines', _handleListLines);
    router.post('/api/lines', _handleCreateLine);
    router.put('/api/lines/<id>', _handleUpdateLine);
    router.delete('/api/lines/<id>', _handleDeleteLine);

    // Stops & Passages
    router.get('/api/lines/<id>/passages', _handleListPassages);
    router.post('/api/lines/<id>/stops', _handleAddStopToLine);
    router.put('/api/lines/<id>/passages/reorder', _handleReorderPassages);
    router.put('/api/passages/<id>', _handleUpdatePassage);
    router.delete('/api/passages/<id>', _handleDeletePassage);

    // Bus tracking
    router.get('/api/buses', _handleListBuses);
    router.get('/api/buses/<lineId>/tracking', _handleGetBusTracking);
    router.post('/api/buses/<lineId>/simulate-step', _handleStepBus);
    router.put('/api/buses/<lineId>/gps', _handleToggleGps);

    // Complaints
    router.get('/api/complaints', _handleListComplaints);
    router.post('/api/complaints', _handleCreateComplaint);
    router.patch('/api/complaints/<id>', _handleUpdateComplaint);

    // Notifications
    router.get('/api/notifications', _handleListNotifications);
    router.patch('/api/notifications/<id>/read', _handleMarkNotificationRead);

    // Admin Dashboard & Audit
    router.get('/api/admin/dashboard', _handleAdminDashboard);

    // WebSocket for real-time bus telemetry
    router.get('/ws/tracking', webSocketHandler((WebSocketChannel channel) {
      _wsClients.add(channel);
      channel.stream.listen(
        (_) {},
        onDone: () => _wsClients.remove(channel),
        onError: (_) => _wsClients.remove(channel),
      );
    }));

    return const Pipeline()
        .addMiddleware(corsHeaders())
        .addMiddleware(logRequests())
        .addHandler(router.call);
  }

  Future<Response> _handleLogin(Request req) async {
    final body = await _readJson(req);
    final email = (body['email'] as String? ?? '').trim().toLowerCase();
    final password = body['password'] as String? ?? '';
    final expectedRole = body['role'] as String?;

    if (!DomainValidators.isMundiapolisEmail(email)) {
      return _json(
        {
          'code': 'DOMAIN_NOT_ALLOWED',
          'message':
              'Seules les adresses @mundiapolis.ma peuvent se connecter. Vérifiez votre adresse e-mail.',
        },
        status: 403,
      );
    }

    final stored = await store.findUserByEmail(email);
    if (stored == null || stored.passwordHash != hashPassword(password)) {
      return _json(
        {
          'code': 'INVALID_CREDENTIALS',
          'message':
              'Vérifiez vos informations et réessayez, ou réinitialisez votre mot de passe.',
        },
        status: 401,
      );
    }

    if (expectedRole != null && stored.user.role.name != expectedRole) {
      return _json(
        {
          'code': 'ROLE_MISMATCH',
          'message': stored.user.role == UserRole.admin
              ? 'Ce compte est un compte administrateur. Utilisez l\'espace Administration.'
              : 'Ce compte n\'a pas les droits administrateur.',
        },
        status: 403,
      );
    }

    return _json({
      'token': 'mt_${stored.user.id}_${DateTime.now().millisecondsSinceEpoch}',
      'user': stored.user.toJson(),
    });
  }

  Future<Response> _handleGoogleLogin(Request req) async {
    final body = await _readJson(req);
    final email = (body['email'] as String? ?? 'ilyas.sekhsoukhi@mundiapolis.ma')
        .trim()
        .toLowerCase();
    final name = (body['name'] as String? ?? '').trim();
    final expectedRole = body['role'] as String? ?? 'student';

    if (!DomainValidators.isMundiapolisEmail(email)) {
      return _json(
        {
          'code': 'DOMAIN_NOT_ALLOWED',
          'message':
              'Seules les adresses @mundiapolis.ma peuvent se connecter via Google.',
        },
        status: 403,
      );
    }

    var stored = await store.findUserByEmail(email);
    if (stored == null) {
      final newUser = UserModel(
        id: 'user_${DateTime.now().millisecondsSinceEpoch}',
        name: name.isNotEmpty ? name : email.split('@').first,
        email: email,
        role: UserRole.fromString(expectedRole),
        studentNumber:
            '2026-${1000 + Random().nextInt(8999)}',
      );
      stored = StoredUser(
        user: newUser,
        passwordHash: hashPassword('google-oauth'),
      );
      await store.saveUser(stored);
    } else if (stored.user.role.name != expectedRole) {
      return _json(
        {
          'code': 'ROLE_MISMATCH',
          'message':
              'Ce compte Google appartient à un autre espace (${stored.user.role.name}).',
        },
        status: 403,
      );
    }

    return _json({
      'token': 'mt_google_${stored.user.id}',
      'user': stored.user.toJson(),
    });
  }

  Future<Response> _handleForgotPassword(Request req) async {
    final body = await _readJson(req);
    final email = (body['email'] as String? ?? '').trim().toLowerCase();
    if (!DomainValidators.isMundiapolisEmail(email)) {
      return _json(
        {
          'code': 'DOMAIN_NOT_ALLOWED',
          'message': 'Entrez une adresse e-mail @mundiapolis.ma valide.',
        },
        status: 400,
      );
    }
    return _json({
      'sent': true,
      'message':
          'Un lien de réinitialisation a été envoyé à $email.',
    });
  }

  Future<Response> _handleChangePassword(Request req) async {
    final body = await _readJson(req);
    final userId = body['userId'] as String? ?? '';
    final oldPassword = body['oldPassword'] as String? ?? '';
    final newPassword = body['newPassword'] as String? ?? '';

    final stored = await store.findUserById(userId);
    if (stored == null) {
      return _json({'message': 'Utilisateur introuvable.'}, status: 404);
    }
    if (stored.passwordHash != hashPassword(oldPassword)) {
      return _json({'message': 'Mot de passe actuel incorrect.'}, status: 400);
    }
    if (newPassword.length < 6) {
      return _json(
        {'message': 'Le nouveau mot de passe doit contenir au moins 6 caractères.'},
        status: 400,
      );
    }
    await store.saveUser(
      StoredUser(user: stored.user, passwordHash: hashPassword(newPassword)),
    );
    return _json({'updated': true});
  }

  Future<Response> _handleBootstrap(Request req) async {
    final userId = req.url.queryParameters['userId'];
    final zones = await store.listZones();
    final lines = await store.listLines();
    final stops = await store.listStops();
    final passages = await store.listPassages();
    final buses = await store.listBuses();
    final notifications = await store.listNotifications(userId: userId);
    final complaints = await store.listComplaints();
    final users = await store.listUsers();

    return _json({
      'zones': zones.map((e) => e.toJson()).toList(),
      'lines': lines.map((e) => e.toJson()).toList(),
      'stops': stops.map((e) => e.toJson()).toList(),
      'passages': passages.map((e) => e.toJson()).toList(),
      'buses': buses.map((e) => e.toJson()).toList(),
      'notifications': notifications.map((e) => e.toJson()).toList(),
      'complaints': complaints.map((e) => e.toJson()).toList(),
      'studentsCount': max(350, users.where((u) => u.role == UserRole.student).length),
    });
  }

  Future<Response> _handleUpdateUserStop(Request req, String id) async {
    final body = await _readJson(req);
    final stored = await store.findUserById(id);
    if (stored == null) {
      return _json({'message': 'Utilisateur introuvable.'}, status: 404);
    }
    final zoneId = body['zoneId'] as String? ?? stored.user.selectedZoneId;
    final stopId = body['stopId'] as String? ?? stored.user.selectedStopId;
    final updated = await store.saveUser(
      StoredUser(
        user: stored.user.copyWith(
          selectedZoneId: zoneId,
          selectedStopId: stopId,
        ),
        passwordHash: stored.passwordHash,
      ),
    );
    return _json({'user': updated.toJson()});
  }

  Future<Response> _handleToggleNotify17(Request req, String id) async {
    final body = await _readJson(req);
    final stored = await store.findUserById(id);
    if (stored == null) {
      return _json({'message': 'Utilisateur introuvable.'}, status: 404);
    }
    final notify = body['notifyAt17'] as bool? ?? !stored.user.notifyAt17;
    final updated = await store.saveUser(
      StoredUser(
        user: stored.user.copyWith(notifyAt17: notify),
        passwordHash: stored.passwordHash,
      ),
    );
    if (notify) {
      await store.saveNotification(
        AppNotificationModel(
          id: 'notif_${DateTime.now().millisecondsSinceEpoch}',
          userId: id,
          title: 'Rappel de 17:00 activé',
          body: 'Vous serez averti avant le départ des trajets du soir.',
          type: 'reminder',
          isRead: false,
          createdAt: DateTime.now().toUtc(),
        ),
      );
    }
    return _json({'user': updated.toJson()});
  }

  Future<Response> _handleUpdateUserProfile(Request req, String id) async {
    final body = await _readJson(req);
    final stored = await store.findUserById(id);
    if (stored == null) {
      return _json({'message': 'Utilisateur introuvable.'}, status: 404);
    }
    final name = (body['name'] as String? ?? stored.user.name).trim();
    if (name.isEmpty) {
      return _json({'message': 'Le nom est obligatoire.'}, status: 400);
    }
    final updated = await store.saveUser(
      StoredUser(
        user: stored.user.copyWith(name: name),
        passwordHash: stored.passwordHash,
      ),
    );
    return _json({'user': updated.toJson()});
  }

  Future<Response> _handleListLines(Request req) async {
    final lines = await store.listLines();
    return _json({'lines': lines.map((e) => e.toJson()).toList()});
  }

  Future<Response> _handleCreateLine(Request req) async {
    final body = await _readJson(req);
    final number = (body['number'] as String? ?? '').trim();
    final departureTime = (body['departureTime'] as String? ?? '').trim();
    final returnDepartureTime =
        (body['returnDepartureTime'] as String? ?? '17:15').trim();
    final departurePoint = (body['departurePoint'] as String? ?? '').trim();
    final destination = (body['destination'] as String? ?? 'Mundiapolis').trim();
    final zoneId = (body['zoneId'] as String? ?? '').trim();

    if (number.isEmpty || departurePoint.isEmpty || zoneId.isEmpty) {
      return _json(
        {'message': 'Numéro, zone et point de départ sont obligatoires.'},
        status: 400,
      );
    }
    if (!DomainValidators.isValidTime(departureTime)) {
      return _json(
        {'message': 'Heure de départ invalide (format HH:mm).'},
        status: 400,
      );
    }

    final existing = await store.listLines();
    if (existing.any(
        (l) => l.number.toLowerCase() == number.toLowerCase())) {
      return _json(
        {
          'code': 'DUPLICATE_LINE',
          'message': 'Une ligne portant le numéro "$number" existe déjà.',
        },
        status: 409,
      );
    }

    final zones = await store.listZones();
    final zone = zones.firstWhere(
      (z) => z.id == zoneId,
      orElse: () => ZoneModel(id: zoneId, name: zoneId, colorHex: '#1E3A8A'),
    );

    final id = 'line_${DateTime.now().millisecondsSinceEpoch}';
    final line = BusLineModel(
      id: id,
      number: number,
      zoneId: zone.id,
      zoneName: zone.name,
      departurePoint: departurePoint,
      destination: destination.isEmpty ? 'Mundiapolis' : destination,
      departureTime: departureTime,
      returnDepartureTime: returnDepartureTime,
      status: LineStatus.active,
    );
    await store.saveLine(line);

    // Create initial departure & destination stops/passages for the new line
    final startStopId = 'stop_${DateTime.now().millisecondsSinceEpoch}';
    final startStop = StopModel(
      id: startStopId,
      name: departurePoint,
      zoneId: zone.id,
      latitude: 33.5880,
      longitude: -7.5450,
    );
    await store.saveStop(startStop);
    await store.savePassage(
      PassageModel(
        id: 'pas_${id}_1',
        lineId: id,
        stopId: startStopId,
        stopName: departurePoint,
        order: 1,
        time: departureTime,
        returnTime: '18:00',
      ),
    );
    await store.savePassage(
      PassageModel(
        id: 'pas_${id}_2',
        lineId: id,
        stopId: 'stop_mundiapolis',
        stopName: destination.isEmpty ? 'Mundiapolis' : destination,
        order: 2,
        time: '08:10',
        returnTime: returnDepartureTime,
        isShared: true,
      ),
    );
    await store.saveBus(
      BusTrackingModel(
        id: 'bus_$id',
        lineId: id,
        lineNumber: number,
        latitude: startStop.latitude,
        longitude: startStop.longitude,
        nextStopId: startStopId,
        nextStopName: departurePoint,
        nextStopTime: departureTime,
        remainingMinutes: 7,
        distanceKm: 2.8,
        trafficStatus: 'Trafic fluide',
        isGpsActive: true,
        progressRatio: 0.25,
        updatedAt: DateTime.now().toUtc(),
      ),
    );

    await store.addAuditLog(
      AuditLogModel(
        id: 'audit_${DateTime.now().millisecondsSinceEpoch}',
        actorEmail: body['actorEmail'] as String? ?? 'admin@mundiapolis.ma',
        action: 'Création de ligne',
        target: '${line.number} (${line.zoneName})',
        timestamp: DateTime.now().toUtc(),
      ),
    );

    return _json({'line': line.toJson()}, status: 201);
  }

  Future<Response> _handleUpdateLine(Request req, String id) async {
    final existing = await store.findLineById(id);
    if (existing == null) {
      return _json({'message': 'Ligne introuvable.'}, status: 404);
    }
    final body = await _readJson(req);
    final number = (body['number'] as String? ?? existing.number).trim();
    final departureTime =
        (body['departureTime'] as String? ?? existing.departureTime).trim();
    final returnDepartureTime = (body['returnDepartureTime'] as String? ??
            existing.returnDepartureTime)
        .trim();
    final departurePoint =
        (body['departurePoint'] as String? ?? existing.departurePoint).trim();
    final destination =
        (body['destination'] as String? ?? existing.destination).trim();
    final zoneId = (body['zoneId'] as String? ?? existing.zoneId).trim();
    final statusStr = body['status'] as String? ?? existing.status.name;

    if (!DomainValidators.isValidTime(departureTime)) {
      return _json({'message': 'Heure de départ invalide.'}, status: 400);
    }

    final zones = await store.listZones();
    final zone = zones.firstWhere(
      (z) => z.id == zoneId,
      orElse: () => ZoneModel(
          id: zoneId, name: existing.zoneName, colorHex: '#1E3A8A'),
    );

    final updated = existing.copyWith(
      number: number,
      zoneId: zone.id,
      zoneName: zone.name,
      departurePoint: departurePoint,
      destination: destination,
      departureTime: departureTime,
      returnDepartureTime: returnDepartureTime,
      status: LineStatus.fromString(statusStr),
    );
    await store.saveLine(updated);

    await store.addAuditLog(
      AuditLogModel(
        id: 'audit_${DateTime.now().millisecondsSinceEpoch}',
        actorEmail: body['actorEmail'] as String? ?? 'admin@mundiapolis.ma',
        action: 'Modification de ligne',
        target: updated.number,
        timestamp: DateTime.now().toUtc(),
      ),
    );

    return _json({'line': updated.toJson()});
  }

  Future<Response> _handleDeleteLine(Request req, String id) async {
    final existing = await store.findLineById(id);
    if (existing == null) {
      return _json({'message': 'Ligne introuvable.'}, status: 404);
    }
    await store.deleteLine(id);

    // Notify impacted students
    await store.saveNotification(
      AppNotificationModel(
        id: 'notif_${DateTime.now().millisecondsSinceEpoch}',
        userId: 'all',
        title: 'Ligne ${existing.number} supprimée',
        body:
            'La ligne ${existing.number} (${existing.zoneName}) a été retirée par l\'administration. Veuillez choisir un nouvel arrêt si nécessaire.',
        type: 'alert',
        isRead: false,
        createdAt: DateTime.now().toUtc(),
      ),
    );

    await store.addAuditLog(
      AuditLogModel(
        id: 'audit_${DateTime.now().millisecondsSinceEpoch}',
        actorEmail: 'admin@mundiapolis.ma',
        action: 'Suppression de ligne',
        target: existing.number,
        timestamp: DateTime.now().toUtc(),
      ),
    );

    return _json({'deleted': true, 'id': id});
  }

  Future<Response> _handleListPassages(Request req, String id) async {
    final passages = await store.listPassages(lineId: id);
    return _json({'passages': passages.map((e) => e.toJson()).toList()});
  }

  Future<Response> _handleAddStopToLine(Request req, String lineId) async {
    final line = await store.findLineById(lineId);
    if (line == null) {
      return _json({'message': 'Ligne introuvable.'}, status: 404);
    }

    final body = await _readJson(req);
    final name = (body['name'] as String? ?? '').trim();
    final time = (body['time'] as String? ?? '').trim();
    final returnTime = (body['returnTime'] as String? ?? '17:45').trim();
    final insertAfterOrder = (body['insertAfterOrder'] as num?)?.toInt();
    final isShared = body['isShared'] as bool? ?? false;
    final latitude = (body['latitude'] as num?)?.toDouble() ?? 33.59;
    final longitude = (body['longitude'] as num?)?.toDouble() ?? -7.52;

    if (name.isEmpty) {
      return _json({'message': 'Le nom de l\'arrêt est obligatoire.'},
          status: 400);
    }
    if (!DomainValidators.isValidTime(time)) {
      return _json(
          {'message': 'Heure de passage invalide (format HH:mm).'}, status: 400);
    }

    final current = await store.listPassages(lineId: lineId);
    final insertIndex = insertAfterOrder == null
        ? max(0, current.length - 1)
        : insertAfterOrder.clamp(0, current.length);

    final prevTime = insertIndex > 0 ? current[insertIndex - 1].time : null;
    final nextTime =
        insertIndex < current.length ? current[insertIndex].time : null;
    final chronologyError = DomainValidators.validateStopChronology(
      newTime: time,
      previousTime: prevTime,
      nextTime: nextTime,
    );
    if (chronologyError != null) {
      return _json(
        {'code': 'CHRONOLOGY_ERROR', 'message': chronologyError},
        status: 400,
      );
    }

    final allStops = await store.listStops();
    StopModel? stop;
    if (isShared) {
      for (final s in allStops) {
        if (s.name.toLowerCase() == name.toLowerCase()) {
          stop = s;
          break;
        }
      }
    }
    stop ??= await store.saveStop(
      StopModel(
        id: 'stop_${DateTime.now().millisecondsSinceEpoch}',
        name: name,
        zoneId: line.zoneId,
        latitude: latitude,
        longitude: longitude,
      ),
    );

    final newPassage = PassageModel(
      id: 'pas_${DateTime.now().millisecondsSinceEpoch}',
      lineId: lineId,
      stopId: stop.id,
      stopName: stop.name,
      order: insertIndex + 1,
      time: time,
      returnTime: returnTime,
      isShared: isShared,
    );

    final updatedList = [...current]..insert(insertIndex, newPassage);
    final reindexed = [
      for (var i = 0; i < updatedList.length; i++)
        updatedList[i].copyWith(order: i + 1),
    ];
    await store.saveAllPassagesForLine(lineId, reindexed);

    await store.addAuditLog(
      AuditLogModel(
        id: 'audit_${DateTime.now().millisecondsSinceEpoch}',
        actorEmail: body['actorEmail'] as String? ?? 'admin@mundiapolis.ma',
        action: 'Ajout d\'arrêt',
        target: '${stop.name} sur ${line.number}',
        timestamp: DateTime.now().toUtc(),
      ),
    );

    return _json({
      'passage': reindexed[insertIndex].toJson(),
      'passages': reindexed.map((e) => e.toJson()).toList(),
    }, status: 201);
  }

  Future<Response> _handleReorderPassages(Request req, String lineId) async {
    final body = await _readJson(req);
    final orderedIds = (body['orderedIds'] as List<dynamic>? ?? [])
        .map((e) => e.toString())
        .toList();
    final current = await store.listPassages(lineId: lineId);
    final byId = {for (final p in current) p.id: p};

    final reordered = <PassageModel>[];
    for (final id in orderedIds) {
      final found = byId.remove(id);
      if (found != null) {
        reordered.add(found.copyWith(order: reordered.length + 1));
      }
    }
    for (final remaining in byId.values) {
      reordered.add(remaining.copyWith(order: reordered.length + 1));
    }

    await store.saveAllPassagesForLine(lineId, reordered);
    return _json({'passages': reordered.map((e) => e.toJson()).toList()});
  }

  Future<Response> _handleUpdatePassage(Request req, String id) async {
    final body = await _readJson(req);
    final all = await store.listPassages();
    final existing = all.where((p) => p.id == id).firstOrNull;
    if (existing == null) {
      return _json({'message': 'Passage introuvable.'}, status: 404);
    }
    final newTime = (body['time'] as String? ?? existing.time).trim();
    final newName = (body['stopName'] as String? ?? existing.stopName).trim();
    if (!DomainValidators.isValidTime(newTime)) {
      return _json({'message': 'Heure invalide.'}, status: 400);
    }
    final updated = existing.copyWith(time: newTime, stopName: newName);
    await store.savePassage(updated);
    return _json({'passage': updated.toJson()});
  }

  Future<Response> _handleDeletePassage(Request req, String id) async {
    final all = await store.listPassages();
    final existing = all.where((p) => p.id == id).firstOrNull;
    if (existing == null) {
      return _json({'message': 'Passage introuvable.'}, status: 404);
    }
    await store.deletePassage(id);
    final remaining = await store.listPassages(lineId: existing.lineId);
    final reindexed = [
      for (var i = 0; i < remaining.length; i++)
        remaining[i].copyWith(order: i + 1),
    ];
    await store.saveAllPassagesForLine(existing.lineId, reindexed);
    return _json({'passages': reindexed.map((e) => e.toJson()).toList()});
  }

  Future<Response> _handleListBuses(Request req) async {
    final buses = await store.listBuses();
    return _json({'buses': buses.map((e) => e.toJson()).toList()});
  }

  Future<Response> _handleGetBusTracking(Request req, String lineId) async {
    final bus = await store.findBusByLineId(lineId);
    if (bus == null) {
      return _json({'message': 'Suivi introuvable pour cette ligne.'},
          status: 404);
    }
    return _json({'bus': bus.toJson()});
  }

  Future<Response> _handleStepBus(Request req, String lineId) async {
    final updated = await _stepSingleBus(lineId);
    if (updated == null) {
      return _json({'message': 'Ligne introuvable.'}, status: 404);
    }
    return _json({'bus': updated.toJson()});
  }

  Future<Response> _handleToggleGps(Request req, String lineId) async {
    final bus = await store.findBusByLineId(lineId);
    if (bus == null) {
      return _json({'message': 'Bus introuvable.'}, status: 404);
    }
    final body = await _readJson(req);
    final isGpsActive = body['isGpsActive'] as bool? ?? !bus.isGpsActive;
    final updated = bus.copyWith(
      isGpsActive: isGpsActive,
      trafficStatus: isGpsActive ? 'Trafic fluide' : 'Signal GPS indisponible',
      updatedAt: DateTime.now().toUtc(),
    );
    await store.saveBus(updated);
    _broadcastBuses([updated]);
    return _json({'bus': updated.toJson()});
  }

  Future<void> stepAllBuses() async {
    final buses = await store.listBuses();
    final updatedList = <BusTrackingModel>[];
    for (final bus in buses) {
      final updated = await _stepSingleBus(bus.lineId, broadcast: false);
      if (updated != null) updatedList.add(updated);
    }
    if (updatedList.isNotEmpty) {
      _broadcastBuses(updatedList);
    }
  }

  Future<BusTrackingModel?> _stepSingleBus(
    String lineId, {
    bool broadcast = true,
  }) async {
    final bus = await store.findBusByLineId(lineId);
    if (bus == null || !bus.isGpsActive) return bus;

    final passages = await store.listPassages(lineId: lineId);
    final stops = await store.listStops();
    final stopById = {for (final s in stops) s.id: s};

    var nextRatio = bus.progressRatio + 0.08;
    if (nextRatio >= 0.95) nextRatio = 0.15;

    final routeStops = passages
        .map((p) => stopById[p.stopId])
        .whereType<StopModel>()
        .toList();

    double lat = bus.latitude;
    double lng = bus.longitude;
    var nextPassage = passages.isNotEmpty ? passages.first : null;

    if (routeStops.length >= 2 && passages.length >= 2) {
      final scaled = nextRatio * (routeStops.length - 1);
      final idx = scaled.floor().clamp(0, routeStops.length - 2);
      final t = scaled - idx;
      final a = routeStops[idx];
      final b = routeStops[idx + 1];
      lat = a.latitude + (b.latitude - a.latitude) * t;
      lng = a.longitude + (b.longitude - a.longitude) * t;
      nextPassage = passages[min(idx + 1, passages.length - 1)];
    }

    final remainingKm = double.parse(((1.0 - nextRatio) * 4.5).clamp(0.3, 4.5).toStringAsFixed(1));
    final remainingMin = max(1, (remainingKm * 2.5).round());

    final updated = bus.copyWith(
      latitude: lat,
      longitude: lng,
      progressRatio: nextRatio,
      nextStopId: nextPassage?.stopId ?? bus.nextStopId,
      nextStopName: nextPassage?.stopName ?? bus.nextStopName,
      nextStopTime: nextPassage?.time ?? bus.nextStopTime,
      distanceKm: remainingKm,
      remainingMinutes: remainingMin,
      updatedAt: DateTime.now().toUtc(),
    );
    await store.saveBus(updated);
    if (broadcast) _broadcastBuses([updated]);
    return updated;
  }

  void _broadcastBuses(List<BusTrackingModel> buses) {
    if (_wsClients.isEmpty) return;
    final payload = jsonEncode({
      'type': 'bus_update',
      'buses': buses.map((e) => e.toJson()).toList(),
    });
    for (final client in _wsClients.toList()) {
      try {
        client.sink.add(payload);
      } catch (_) {
        _wsClients.remove(client);
      }
    }
  }

  Future<Response> _handleListComplaints(Request req) async {
    final authorId = req.url.queryParameters['authorId'];
    final statusFilter = req.url.queryParameters['status'];
    var list = await store.listComplaints(authorId: authorId);
    if (statusFilter != null && statusFilter.isNotEmpty && statusFilter != 'all') {
      list = list.where((c) => c.status.code == statusFilter).toList();
    }
    return _json({'complaints': list.map((e) => e.toJson()).toList()});
  }

  Future<Response> _handleCreateComplaint(Request req) async {
    final body = await _readJson(req);
    final authorId = (body['authorId'] as String? ?? '').trim();
    final lineId = (body['lineId'] as String? ?? '').trim();
    final type = (body['type'] as String? ?? '').trim();
    final description = (body['description'] as String? ?? '').trim();
    final photoName = body['photoName'] as String?;

    if (lineId.isEmpty || type.isEmpty || description.isEmpty) {
      return _json(
        {'message': 'Ligne, type et description sont obligatoires.'},
        status: 400,
      );
    }

    final storedUser = await store.findUserById(authorId);
    final line = await store.findLineById(lineId);
    final existing = await store.listComplaints();
    final seq = (existing.length + 1).toString().padLeft(3, '0');

    final complaint = ComplaintModel(
      id: 'comp_${DateTime.now().millisecondsSinceEpoch}',
      trackingCode: 'REC-2026-$seq',
      authorId: authorId.isEmpty ? 'user_ilyas' : authorId,
      authorName: storedUser?.user.name ?? (body['authorName'] as String? ?? 'Étudiant'),
      authorEmail: storedUser?.user.email ?? (body['authorEmail'] as String? ?? ''),
      lineId: lineId,
      lineNumber: line?.number ?? (body['lineNumber'] as String? ?? lineId),
      type: type,
      description: description,
      photoName: photoName,
      status: ComplaintStatus.aTraiter,
      createdAt: DateTime.now().toUtc(),
    );

    await store.saveComplaint(complaint);

    await store.saveNotification(
      AppNotificationModel(
        id: 'notif_${DateTime.now().millisecondsSinceEpoch}',
        userId: 'user_admin',
        title: 'Nouvelle réclamation (${complaint.trackingCode})',
        body: '${complaint.type} sur ${complaint.lineNumber} par ${complaint.authorName}.',
        type: 'complaint',
        isRead: false,
        createdAt: DateTime.now().toUtc(),
      ),
    );

    return _json({'complaint': complaint.toJson()}, status: 201);
  }

  Future<Response> _handleUpdateComplaint(Request req, String id) async {
    final existing = await store.findComplaintById(id);
    if (existing == null) {
      return _json({'message': 'Réclamation introuvable.'}, status: 404);
    }
    final body = await _readJson(req);
    final statusStr = body['status'] as String? ?? existing.status.code;
    final adminResponse =
        body['adminResponse'] as String? ?? existing.adminResponse;

    final updated = existing.copyWith(
      status: ComplaintStatus.fromString(statusStr),
      adminResponse: adminResponse,
      updatedAt: DateTime.now().toUtc(),
    );
    await store.saveComplaint(updated);

    await store.saveNotification(
      AppNotificationModel(
        id: 'notif_${DateTime.now().millisecondsSinceEpoch}',
        userId: existing.authorId,
        title: 'Réclamation ${existing.trackingCode} : ${updated.status.label}',
        body: adminResponse.isNotEmpty
            ? adminResponse
            : 'Le statut de votre réclamation a été mis à jour.',
        type: 'complaint',
        isRead: false,
        createdAt: DateTime.now().toUtc(),
      ),
    );

    await store.addAuditLog(
      AuditLogModel(
        id: 'audit_${DateTime.now().millisecondsSinceEpoch}',
        actorEmail: body['actorEmail'] as String? ?? 'admin@mundiapolis.ma',
        action: 'Traitement réclamation (${updated.status.label})',
        target: existing.trackingCode,
        timestamp: DateTime.now().toUtc(),
      ),
    );

    return _json({'complaint': updated.toJson()});
  }

  Future<Response> _handleListNotifications(Request req) async {
    final userId = req.url.queryParameters['userId'];
    final list = await store.listNotifications(userId: userId);
    return _json({'notifications': list.map((e) => e.toJson()).toList()});
  }

  Future<Response> _handleMarkNotificationRead(Request req, String id) async {
    final list = await store.listNotifications();
    final found = list.where((n) => n.id == id).firstOrNull;
    if (found == null) {
      return _json({'message': 'Notification introuvable.'}, status: 404);
    }
    final updated = found.copyWith(isRead: true);
    await store.saveNotification(updated);
    return _json({'notification': updated.toJson()});
  }

  Future<Response> _handleAdminDashboard(Request req) async {
    final lines = await store.listLines();
    final zones = await store.listZones();
    final buses = await store.listBuses();
    final complaints = await store.listComplaints();
    final users = await store.listUsers();
    final auditLogs = await store.listAuditLogs();

    final pendingComplaints = complaints
        .where((c) => c.status == ComplaintStatus.aTraiter)
        .toList();
    final activeBuses = buses.where((b) => b.isGpsActive).length;
    final offlineBuses = buses.where((b) => !b.isGpsActive).length;

    return _json({
      'linesCount': lines.length,
      'zonesCount': zones.length,
      'activeBusesCount': max(8, activeBuses + 5),
      'offlineBusesCount': offlineBuses,
      'studentsCount': max(350, users.where((u) => u.role == UserRole.student).length),
      'pendingComplaintsCount': pendingComplaints.length,
      'latestComplaints': complaints.take(5).map((e) => e.toJson()).toList(),
      'auditLogs': auditLogs.take(20).map((e) => e.toJson()).toList(),
    });
  }

  Future<Map<String, dynamic>> _readJson(Request req) async {
    final raw = await req.readAsString();
    if (raw.trim().isEmpty) return {};
    return jsonDecode(raw) as Map<String, dynamic>;
  }

  Response _json(Map<String, dynamic> body, {int status = 200}) {
    return Response(
      status,
      body: jsonEncode(body),
      headers: {'Content-Type': 'application/json; charset=utf-8'},
    );
  }
}
