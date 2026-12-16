import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:mundiapolis_shared/mundiapolis_shared.dart';

import 'core/theme/app_theme.dart';
import 'firebase_options.dart';
import 'screens/admin/admin_shell.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/role_selection_screen.dart';
import 'screens/student/student_shell.dart';
import 'services/transport_repository.dart';
import 'state/app_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  TransportRepository repository;
  if (DefaultFirebaseOptions.isConfigured) {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    repository = FirebaseDirectRepository();
  } else {
    const backendUrl = String.fromEnvironment(
      'BACKEND_URL',
      defaultValue: 'http://localhost:8080',
    );
    repository = DartBackendRepository(baseUrl: backendUrl);
  }

  final appState = AppState(repository: repository);
  await appState.restoreSavedSession();

  runApp(MundiapolisTransportApp(state: appState));
}

class MundiapolisTransportApp extends StatelessWidget {
  const MundiapolisTransportApp({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mundiapolis Transport',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: AnimatedBuilder(
        animation: state,
        builder: (context, _) {
          final user = state.currentUser;
          if (user != null) {
            return user.role == UserRole.admin
                ? AdminShell(state: state)
                : StudentShell(state: state);
          }
          final space = state.selectedSpace;
          if (space != null) {
            return LoginScreen(state: state, role: space);
          }
          return RoleSelectionScreen(state: state);
        },
      ),
    );
  }
}
