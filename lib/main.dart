import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/theme/app_theme.dart';
import 'firebase_options.dart';
import 'screens/admin/admin_shell.dart';
import 'screens/login_screen.dart';
import 'screens/member/member_shell.dart';
import 'services/app_state.dart';
import 'services/network_service.dart';

final GlobalKey<ScaffoldMessengerState> rootScaffoldMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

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
  final networkService = NetworkService.instance;
  networkService.onQualityAlert = (quality, message) {
    final bg =
        quality == NetworkQuality.offline ? AppTheme.danger : AppTheme.warning;
    rootScaffoldMessengerKey.currentState?.showSnackBar(
      SnackBar(
        backgroundColor: bg,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 4),
        content: Row(
          children: [
            Icon(
              quality == NetworkQuality.offline
                  ? Icons.wifi_off
                  : Icons.warning_amber_rounded,
              color: Colors.white,
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    );
  };
  networkService.startMonitoring();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: appState),
        ChangeNotifierProvider.value(value: networkService),
      ],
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
      title: 'Nakshatra PG & Hostel',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: rootScaffoldMessengerKey,
      theme: AppTheme.lightTheme,
      builder: (context, child) {
        final net = context.watch<NetworkService>();
        return Column(
          children: [
            if (net.quality != NetworkQuality.online)
              Material(
                color: net.quality == NetworkQuality.offline
                    ? AppTheme.danger
                    : AppTheme.warning,
                child: SafeArea(
                  bottom: false,
                  child: Container(
                    width: double.infinity,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          net.quality == NetworkQuality.offline
                              ? Icons.cloud_off
                              : Icons.network_check,
                          color: Colors.white,
                          size: 16,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          net.quality == NetworkQuality.offline
                              ? 'OFFLINE MODE • Cached data available'
                              : 'WEAK NETWORK (${net.lastLatencyMs}ms) • Running with local cache',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            Expanded(child: child ?? const SizedBox.shrink()),
          ],
        );
      },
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
