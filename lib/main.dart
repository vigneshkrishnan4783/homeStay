import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart' hide AppState;
import 'package:provider/provider.dart';
import 'core/theme/app_theme.dart';
import 'firebase_options.dart';
import 'screens/admin/admin_shell.dart';
import 'screens/login_screen.dart';
import 'screens/member/member_shell.dart';
import 'screens/super_admin/super_admin_shell.dart';
import 'services/app_state.dart';
import 'services/network_service.dart';
import 'services/notification_service.dart';

final GlobalKey<ScaffoldMessengerState> rootScaffoldMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final appState = AppState();
  // Restore local login session immediately (<10ms, no network) so F5 refresh stays on Home Page
  await appState.restoreSessionImmediately().timeout(
        const Duration(milliseconds: 500),
        onTimeout: () {},
      );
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

  // Render UI immediately — zero blocking calls before runApp
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: appState),
        ChangeNotifierProvider.value(value: networkService),
      ],
      child: const NakshatraHomestayApp(),
    ),
  );

  _bootServices(appState, networkService);
}

Future<void> _bootServices(
    AppState appState, NetworkService networkService) async {
  bool firebaseInitialized = false;
  if (DefaultFirebaseOptions.isConfigured) {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      ).timeout(const Duration(seconds: 4));
      firebaseInitialized = true;
    } catch (e) {
      debugPrint('Firebase init error: $e');
    }
  }
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    try {
      await MobileAds.instance.initialize();
    } catch (_) {}
  }
  await appState.initialize(firebaseInitialized: firebaseInitialized);
  NotificationService.instance.onForegroundNotification = (title, body) {
    rootScaffoldMessengerKey.currentState?.showSnackBar(
      SnackBar(
        backgroundColor: AppTheme.primary,
        behavior: SnackBarBehavior.floating,
        content: Text('$title: $body'),
      ),
    );
  };
  NotificationService.instance.initializePushListeners(
    onToken: (token) {
      final m = appState.currentMember;
      if (m != null) {
        appState.saveMemberFcmToken(m.id, token);
      }
    },
  );
  networkService.startMonitoring();
}

class NakshatraHomestayApp extends StatelessWidget {
  const NakshatraHomestayApp({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    return MaterialApp(
      title: 'StayDesk PG',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: rootScaffoldMessengerKey,
      theme: AppTheme.themeFor(appState.activeThemeKey),
      home: Consumer<AppState>(
        builder: (context, state, _) {
          switch (state.role) {
            case UserRole.superAdmin:
              return const SuperAdminShell();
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
