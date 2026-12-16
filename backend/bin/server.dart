import 'dart:io';

import 'package:mundiapolis_backend/mundiapolis_backend.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;

Future<void> main(List<String> args) async {
  final port = int.tryParse(Platform.environment['PORT'] ?? '') ?? 8080;
  final projectId = Platform.environment['FIREBASE_PROJECT_ID'];
  final apiKey = Platform.environment['FIREBASE_API_KEY'];
  final bearerToken = Platform.environment['FIREBASE_BEARER_TOKEN'];

  final TransportStore store;
  if (projectId != null && projectId.trim().isNotEmpty) {
    stdout.writeln(
        'Using Cloud Firestore backend (projectId=$projectId)');
    store = FirestoreTransportStore(
      projectId: projectId.trim(),
      apiKey: apiKey,
      bearerToken: bearerToken,
    );
  } else {
    final dbFile = File(Platform.environment['DB_FILE'] ?? 'data/db.json');
    stdout.writeln(
        'Using Local JSON persistence (${dbFile.path}). Set FIREBASE_PROJECT_ID to connect to Cloud Firestore.');
    store = LocalTransportStore(storageFile: dbFile);
  }

  await store.init();

  final api = MundiapolisApiServer(store)..startTrackingSimulation();
  final server = await shelf_io.serve(api.handler, InternetAddress.anyIPv4, port);
  stdout.writeln(
      'Mundiapolis Transport Dart Backend listening on http://${server.address.host}:${server.port}');
}
