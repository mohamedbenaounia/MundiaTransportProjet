import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mundiapolis_transport_app/main.dart';
import 'package:mundiapolis_transport_app/services/transport_repository.dart';
import 'package:mundiapolis_transport_app/state/app_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Student flow: role selection, domain error, login, home, tracking, complaint',
      (tester) async {
    final state = AppState(
      repository: DartBackendRepository(
        baseUrl: 'http://127.0.0.1:59999',
        enableWebSocket: false,
      ),
    );

    await tester.pumpWidget(MundiapolisTransportApp(state: state));
    await tester.pumpAndSettle();

    // 1. Role Selection screen
    expect(find.text('Choisissez votre espace'), findsOneWidget);
    await tester.tap(find.text('Étudiant'));
    await tester.pumpAndSettle();

    // 2. Login screen + non-Mundiapolis domain error
    expect(find.text('Connexion'), findsOneWidget);
    await tester.enterText(
      find.byType(TextField).first,
      'mohammed.amine@gmail.com',
    );
    await tester.enterText(find.byType(TextField).last, '123456');
    await tester.tap(find.text('Se connecter'));
    await tester.pumpAndSettle();
    expect(find.text('Domaine non autorisé'), findsOneWidget);

    // 3. Valid student login using demo fill
    await tester.tap(find.text('Remplir démo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Se connecter'));
    await tester.pumpAndSettle();

    // 4. Student Home (Aller) shows Tanwir and 07:47
    expect(find.text('Espace étudiant'), findsOneWidget);
    expect(find.text('Transport N01 · Tanwir'), findsOneWidget);
    expect(find.text('07:47'), findsOneWidget);

    // 5. Switch to Absence de service (09h-17h) and Retour
    await tester.tap(find.text('09h-17h'));
    await tester.pumpAndSettle();
    expect(find.text('Pas de transport pour le moment'), findsOneWidget);

    await tester.tap(find.text('Retour'));
    await tester.pumpAndSettle();
    expect(find.text('Mon point de retour'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Trajets de retour'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Trajets de retour'), findsOneWidget);

    // 6. Navigate to Bus Tracking via Choisir
    await tester.scrollUntilVisible(
      find.text('Choisir').first,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Choisir').first);
    await tester.pumpAndSettle();
    expect(find.text('Suivi du bus'), findsOneWidget);
    expect(find.text('Tanwir (07:47)'), findsOneWidget);
  });

  testWidgets('Admin flow: login, dashboard KPIs, lines management, complaints',
      (tester) async {
    final state = AppState(
      repository: DartBackendRepository(
        baseUrl: 'http://127.0.0.1:59999',
        enableWebSocket: false,
      ),
    );

    await tester.pumpWidget(MundiapolisTransportApp(state: state));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Administration'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Remplir démo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Se connecter'));
    await tester.pumpAndSettle();

    expect(find.text('Espace Administration'), findsOneWidget);
    expect(find.text('Lignes de transport'), findsOneWidget);

    // Navigate to Lignes tab
    await tester.tap(find.text('Lignes'));
    await tester.pumpAndSettle();
    expect(find.text('Lignes par zone'), findsOneWidget);
    expect(find.text('Transport N01'), findsOneWidget);

    // Navigate to Réclamations tab
    await tester.tap(find.text('Réclamations'));
    await tester.pumpAndSettle();
    expect(find.text('Réception des réclamations'), findsOneWidget);
    expect(find.text('Consulter'), findsWidgets);
  });
}
