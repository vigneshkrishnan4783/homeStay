import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/theme/app_theme.dart';
import 'firebase_options.dart';
import 'screens/admin/admin_shell.dart';
import 'screens/login_screen.dart';
import 'screens/member/member_shell.dart';
import 'services/app_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  bool firebaseInitialized = false;
  if (DefaultFirebaseOptions.isConfigured) {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      ).timeout(const Duration(seconds: 5));
      firebaseInitialized = true;
    } catch (e) {
      debugPrint('Firebase init error: $e');
    }
  }

  final appState = AppState();

  // Render UI immediately; load Firestore data in the background
  runApp(
    ChangeNotifierProvider.value(
      value: appState,
      child: const NakshatraHomestayApp(),
    ),
  );

  appState.initialize(firebaseInitialized: firebaseInitialized);
}

class NakshatraHomestayApp extends StatelessWidget {
  const NakshatraHomestayApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Nakshatra Homestay',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: Consumer<AppState>(
        builder: (context, state, _) {
          switch (state.role) {
            case UserRole.admin:
              return const AdminShell();
            case UserRole.member:
              return const MemberShell();
            case UserRole.none:
              return const LoginScreen();
          }
        },
      ),
    );
  }
}
