import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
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

  bool get permissionGranted => _permissionGranted;
  String? get cachedToken => _cachedToken;

  /// Requests notification permission once across Android, iOS, and Web,
  /// and retrieves the FCM device/web push token.
  Future<String?> requestPermissionAndGetToken({
    required bool firebaseReady,
  }) async {
    if (!firebaseReady) {
      // Demo fallback token when Firebase keys are not yet pasted
      _permissionGranted = true;
      _cachedToken ??=
          'demo-fcm-${kIsWeb ? 'web' : 'mobile'}-${DateTime.now().millisecondsSinceEpoch}';
      return _cachedToken;
    }

    try {
      final messaging = FirebaseMessaging.instance;
      final settings = await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      );

      _permissionGranted =
          settings.authorizationStatus == AuthorizationStatus.authorized ||
              settings.authorizationStatus == AuthorizationStatus.provisional;

      if (_permissionGranted) {
        _cachedToken = await messaging.getToken();
      }
      return _cachedToken;
    } catch (e) {
      debugPrint('Notification permission error: $e');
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
          title: 'Rent Due Tomorrow - Nakshatra Homestay',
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
          title: 'Rent Due Today - Nakshatra Homestay',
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
