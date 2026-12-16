import 'dart:convert';

import 'package:mundiapolis_backend/mundiapolis_backend.dart';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

void main() {
  group('FirestoreMapper', () {
    test('round-trips complex JSON to Firestore REST format and back', () {
      final source = {
        'id': 'comp_1',
        'trackingCode': 'REC-2026-001',
        'count': 5,
        'distance': 2.4,
        'active': true,
        'tags': ['n01', 'tanwir'],
        'meta': {'zone': 'Azhar'},
      };
      final encoded = FirestoreMapper.toFirestoreDocument(source);
      expect(encoded['fields'], isA<Map<String, dynamic>>());
      final decoded = FirestoreMapper.fromFirestoreDocument(encoded);
      expect(decoded['id'], 'comp_1');
      expect(decoded['count'], 5);
      expect(decoded['distance'], 2.4);
      expect(decoded['active'], true);
      expect(decoded['tags'], ['n01', 'tanwir']);
      expect(decoded['meta'], {'zone': 'Azhar'});
    });
  });

  group('MundiapolisApiServer', () {
    late LocalTransportStore store;
    late MundiapolisApiServer api;
    late Handler handler;

    setUp(() async {
      store = LocalTransportStore();
      await store.init();
      api = MundiapolisApiServer(store);
      handler = api.handler;
    });

    tearDown(() {
      api.dispose();
    });

    Future<Map<String, dynamic>> callApi(
      String method,
      String path, {
      Map<String, dynamic>? body,
    }) async {
      final req = Request(
        method,
        Uri.parse('http://localhost$path'),
        body: body == null ? null : jsonEncode(body),
        headers: {'Content-Type': 'application/json'},
      );
      final res = await handler(req);
      final text = await res.readAsString();
      return {
        'status': res.statusCode,
        'body': text.isEmpty ? {} : jsonDecode(text),
      };
    }

    test('enforces @mundiapolis.ma domain and credentials on login', () async {
      final badDomain = await callApi('POST', '/api/auth/login', body: {
        'email': 'mohammed.amine@gmail.com',
        'password': '123456',
      });
      expect(badDomain['status'], 403);
      expect(badDomain['body']['code'], 'DOMAIN_NOT_ALLOWED');

      final badPass = await callApi('POST', '/api/auth/login', body: {
        'email': 'ilyas.sekhsoukhi@mundiapolis.ma',
        'password': 'wrong',
      });
      expect(badPass['status'], 401);
      expect(badPass['body']['code'], 'INVALID_CREDENTIALS');

      final ok = await callApi('POST', '/api/auth/login', body: {
        'email': 'ilyas.sekhsoukhi@mundiapolis.ma',
        'password': '123456',
        'role': 'student',
      });
      expect(ok['status'], 200);
      expect(ok['body']['user']['name'], 'Ilyas Sekhsoukhi');
    });

    test('admin can create line with zone, reject duplicates, add stop with chronology', () async {
      final dup = await callApi('POST', '/api/lines', body: {
        'number': 'Transport N01',
        'departureTime': '07:40',
        'departurePoint': 'Ain chock',
        'zoneId': 'zone_azhar',
      });
      expect(dup['status'], 409);

      final created = await callApi('POST', '/api/lines', body: {
        'number': 'Transport N04',
        'departureTime': '07:25',
        'departurePoint': 'Ain Chock',
        'destination': 'Mundiapolis',
        'zoneId': 'zone_azhar',
      });
      expect(created['status'], 201);
      final lineId = created['body']['line']['id'] as String;

      // Chronology violation (07:10 < 07:25)
      final badChrono = await callApi('POST', '/api/lines/$lineId/stops', body: {
        'name': 'Ouedna',
        'time': '07:10',
        'insertAfterOrder': 1,
      });
      expect(badChrono['status'], 400);
      expect(badChrono['body']['code'], 'CHRONOLOGY_ERROR');

      // Valid stop insertion
      final addedStop = await callApi('POST', '/api/lines/$lineId/stops', body: {
        'name': 'Ouedna',
        'time': '07:38',
        'insertAfterOrder': 1,
        'isShared': true,
      });
      expect(addedStop['status'], 201);
      final passages = addedStop['body']['passages'] as List;
      expect(passages.length, 3);
      expect(passages[1]['stopName'], 'Ouedna');
    });

    test('student complaint submission and admin resolution flow', () async {
      final created = await callApi('POST', '/api/complaints', body: {
        'authorId': 'user_ilyas',
        'lineId': 'line_n01',
        'type': 'Retard de transport',
        'description': 'Retard de 10 minutes à Tanwir.',
      });
      expect(created['status'], 201);
      final compId = created['body']['complaint']['id'] as String;
      expect(created['body']['complaint']['trackingCode'], startsWith('REC-2026-'));

      final updated = await callApi('PATCH', '/api/complaints/$compId', body: {
        'status': 'resolue',
        'adminResponse': 'Le planning a été ajusté.',
      });
      expect(updated['status'], 200);
      expect(updated['body']['complaint']['status'], 'resolue');
      expect(updated['body']['complaint']['adminResponse'], 'Le planning a été ajusté.');
    });

    test('bus tracking step and GPS toggle work', () async {
      final step = await callApi('POST', '/api/buses/line_n01/simulate-step');
      expect(step['status'], 200);
      expect(step['body']['bus']['isGpsActive'], true);

      final gpsOff = await callApi('PUT', '/api/buses/line_n01/gps', body: {
        'isGpsActive': false,
      });
      expect(gpsOff['status'], 200);
      expect(gpsOff['body']['bus']['isGpsActive'], false);
    });
  });
}
