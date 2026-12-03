import 'dart:math';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class OtpSendResult {
  final bool isRealSms;
  final ConfirmationResult? webConfirmation;
  final String? verificationId;
  final String? fallbackCode;
  final String statusMessage;

  const OtpSendResult({
    required this.isRealSms,
    this.webConfirmation,
    this.verificationId,
    this.fallbackCode,
    required this.statusMessage,
  });
}

class OtpService {
  /// Sends an OTP to `+91<tenDigitPhone>` using Firebase Phone Auth.
  /// If Phone Auth is not enabled in Firebase Console yet, falls back gracefully
  /// and returns a fallback code so testing is never blocked.
  static Future<OtpSendResult> sendOtp(String tenDigitPhone) async {
    final fullPhone = '+91${tenDigitPhone.trim()}';
    try {
      if (kIsWeb) {
        final confirmation =
            await FirebaseAuth.instance.signInWithPhoneNumber(fullPhone);
        return OtpSendResult(
          isRealSms: true,
          webConfirmation: confirmation,
          statusMessage: 'SMS OTP sent to $fullPhone',
        );
      } else {
        String? verId;
        await FirebaseAuth.instance.verifyPhoneNumber(
          phoneNumber: fullPhone,
          timeout: const Duration(seconds: 20),
          verificationCompleted: (_) {},
          verificationFailed: (e) => throw e,
          codeSent: (vId, _) => verId = vId,
          codeAutoRetrievalTimeout: (vId) => verId = vId,
        );
        if (verId != null) {
          return OtpSendResult(
            isRealSms: true,
            verificationId: verId,
            statusMessage: 'SMS OTP sent to $fullPhone',
          );
        }
      }
    } catch (e) {
      debugPrint('Firebase Phone Auth fallback ($e)');
    }

    final code = (100000 + Random().nextInt(900000)).toString();
    return OtpSendResult(
      isRealSms: false,
      fallbackCode: code,
      statusMessage:
          'Enable "Phone" in Firebase Authentication for real SMS. Demo OTP for $fullPhone: $code',
    );
  }

  static Future<bool> verifyOtp({
    required OtpSendResult sent,
    required String enteredCode,
  }) async {
    final code = enteredCode.trim();
    if (sent.isRealSms) {
      try {
        if (kIsWeb && sent.webConfirmation != null) {
          await sent.webConfirmation!.confirm(code);
          return true;
        }
        if (sent.verificationId != null) {
          final cred = PhoneAuthProvider.credential(
            verificationId: sent.verificationId!,
            smsCode: code,
          );
          await FirebaseAuth.instance.signInWithCredential(cred);
          return true;
        }
      } catch (_) {
        return false;
      }
    }
    return sent.fallbackCode != null && code == sent.fallbackCode;
  }
}
