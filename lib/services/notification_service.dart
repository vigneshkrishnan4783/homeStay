import 'package:flutter/foundation.dart';
import 'package:push/push.dart';
import '../core/utils/rent_calculator.dart';
import '../models/member_model.dart';
import '../models/payment_model.dart';

class ReminderAlert {
  final String memberId;
  final String memberName;
  final String phone;
  final String hostelName;
  final String title;
  final String body;
  final DateTime triggeredAt;
  final String type; // 'before_due' | 'due_today' | 'overdue'

  const ReminderAlert({
    required this.memberId,
    required this.memberName,
    required this.phone,
    required this.hostelName,
    required this.title,
    required this.body,
    required this.triggeredAt,
    required this.type,
  });
}

class NotificationService {
  static final NotificationService instance = NotificationService._();
  NotificationService._();

  String? _cachedToken;
  bool _permissionGranted = false;
  bool _listenersInitialized = false;

  bool get permissionGranted => _permissionGranted;
  String? get cachedToken => _cachedToken;

  void Function(String title, String body)? onForegroundNotification;

  /// Initializes `push` (^3.3.3) listeners for foreground, background,
  /// terminated tap, and token updates on Android / iOS.
  void initializePushListeners({
    void Function(String token)? onToken,
  }) {
    if (kIsWeb || _listenersInitialized) return;
    _listenersInitialized = true;

    Push.instance.addOnNewToken((token) {
      _cachedToken = token;
      debugPrint('Push registration token: $token');
      onToken?.call(token);
    });

    Push.instance.addOnMessage((message) {
      final title =
          message.notification?.title?.toString() ?? 'StayDesk PG';
      final body = message.notification?.body?.toString() ?? '';
      debugPrint('Push foreground message: $title - $body');
      onForegroundNotification?.call(title, body);
    });

    Push.instance.addOnBackgroundMessage((message) {
      debugPrint(
          'Push background message: ${message.notification?.title}');
    });

    Push.instance.addOnNotificationTap((data) {
      debugPrint('Push notification tapped: $data');
    });

    Push.instance.notificationTapWhichLaunchedAppFromTerminated.then((data) {
      if (data != null) {
        debugPrint('Push launched app from terminated: $data');
      }
    });
  }

  /// Requests push notification permission using `push` (^3.3.3) on Android/iOS
  /// and returns the device registration token.
  Future<String?> requestPermissionAndGetToken({
    required bool firebaseReady,
  }) async {
    if (kIsWeb) {
      _permissionGranted = true;
      _cachedToken ??=
          'web-session-${DateTime.now().millisecondsSinceEpoch}';
      return _cachedToken;
    }

    try {
      initializePushListeners();
      _permissionGranted = await Push.instance.requestPermission();
      if (_permissionGranted) {
        _cachedToken ??= await Push.instance.token;
      }
      return _cachedToken;
    } catch (e) {
      debugPrint('Push permission error: $e');
      return null;
    }
  }

  /// Evaluates all active members against [referenceDate] and returns
  /// reminder alerts for 1-day-before, due-today, and overdue members.
  List<ReminderAlert> evaluateDueReminders({
    required List<Member> members,
    required List<RentPayment> allPayments,
    DateTime? referenceDate,
  }) {
    final now = referenceDate ?? DateTime.now();
    final alerts = <ReminderAlert>[];

    for (final member in members.where((m) => m.isActive)) {
      final memberPayments =
          allPayments.where((p) => p.memberId == member.id).toList();
      final summary = RentCalculator.evaluate(
        member: member,
        memberPayments: memberPayments,
        referenceDate: now,
      );

      if (summary.isReminderDay) {
        alerts.add(ReminderAlert(
          memberId: member.id,
          memberName: member.name,
          phone: member.phone,
          hostelName: member.hostelName,
          title: 'Rent Due Tomorrow - StayDesk PG',
          body: summary.reminderMessage,
          triggeredAt: now,
          type: 'before_due',
        ));
      } else if (summary.isDueToday && summary.pendingMonths > 0) {
        alerts.add(ReminderAlert(
          memberId: member.id,
          memberName: member.name,
          phone: member.phone,
          hostelName: member.hostelName,
          title: 'Rent Due Today - StayDesk PG',
          body: summary.reminderMessage,
          triggeredAt: now,
          type: 'due_today',
        ));
      } else if (summary.isOverdue) {
        alerts.add(ReminderAlert(
          memberId: member.id,
          memberName: member.name,
          phone: member.phone,
          hostelName: member.hostelName,
          title: 'Overdue Rent (${summary.pendingMonths} Month(s))',
          body: summary.reminderMessage,
          triggeredAt: now,
          type: 'overdue',
        ));
      }
    }
    return alerts;
  }
}
