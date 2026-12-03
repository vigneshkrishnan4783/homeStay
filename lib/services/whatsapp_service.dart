import 'package:url_launcher/url_launcher.dart';

class WhatsAppService {
  static String _normalizeIndianPhone(String phone) {
    final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length == 10) return '91$digits';
    return digits;
  }

  static Future<bool> openWhatsApp({
    required String phone,
    required String message,
  }) async {
    final normalized = _normalizeIndianPhone(phone);
    if (normalized.isEmpty) return false;
    final uri = Uri.parse(
      'https://wa.me/$normalized?text=${Uri.encodeComponent(message)}',
    );
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  static Future<bool> sendWelcomeMessage({
    required String memberPhone,
    required String memberName,
    required String hostelName,
    required String uniqueId,
  }) {
    final msg =
        'Welcome to Nakshatra Homestay, $memberName! 🏠\n'
        'Your stay at $hostelName is verified.\n'
        'Unique ID: $uniqueId\n'
        'You will receive monthly rent reminders here & in the app.';
    return openWhatsApp(phone: memberPhone, message: msg);
  }

  static Future<bool> sendRentReminder({
    required String memberPhone,
    required String memberName,
    required String message,
  }) {
    return openWhatsApp(
      phone: memberPhone,
      message: 'Nakshatra Homestay Rent Reminder:\nHi $memberName, $message',
    );
  }

  static Future<bool> sendDelayReasonToOwner({
    required String ownerPhone,
    required String memberName,
    required String hostelName,
    required String roomNumber,
    required double dueAmount,
    required String delayReason,
  }) {
    final msg =
        'Rent Delay Update - Nakshatra Homestay\n'
        'Member: $memberName ($hostelName, Room $roomNumber)\n'
        'Pending Amount: ₹${dueAmount.toStringAsFixed(0)}\n'
        'Reason for Delay: $delayReason';
    return openWhatsApp(phone: ownerPhone, message: msg);
  }

  static Future<bool> sendPaymentConfirmation({
    required String phone,
    required String memberName,
    required String hostelName,
    required double amount,
    required String transactionId,
    required String cycleLabel,
  }) {
    final msg =
        'Payment Confirmed - Nakshatra Homestay ✅\n'
        'Member: $memberName ($hostelName)\n'
        'Amount Paid: ₹${amount.toStringAsFixed(0)}\n'
        'Cycle: $cycleLabel\n'
        'Transaction ID: $transactionId';
    return openWhatsApp(phone: phone, message: msg);
  }
}
