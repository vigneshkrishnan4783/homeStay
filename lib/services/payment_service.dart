import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PaymentResult {
  final bool success;
  final String transactionId;
  final String gateway;
  final String? errorMessage;

  const PaymentResult({
    required this.success,
    required this.transactionId,
    required this.gateway,
    this.errorMessage,
  });
}

class PaymentService {
  static String _razorpayKey = 'YOUR_RAZORPAY_TEST_KEY';

  static String get razorpayKey => _razorpayKey;

  static bool get hasLiveRazorpayKey =>
      _razorpayKey != 'YOUR_RAZORPAY_TEST_KEY' &&
      _razorpayKey.startsWith('rzp_');

  static Future<void> loadSavedKey() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('razorpay_key_id');
    if (saved != null && saved.trim().isNotEmpty) {
      _razorpayKey = saved.trim();
    }
  }

  static Future<void> saveRazorpayKey(String key) async {
    _razorpayKey = key.trim();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('razorpay_key_id', _razorpayKey);
  }

  /// Launches Razorpay Checkout on Web (checkout.js), Android/iOS (razorpay_flutter),
  /// or interactive Razorpay Test Mode Checkout when no key is configured yet.
  static Future<PaymentResult> startCheckout({
    required BuildContext context,
    required double amount,
    required String memberName,
    required String phone,
    required String description,
  }) async {
    await loadSavedKey();

    if (hasLiveRazorpayKey) {
      if (kIsWeb) {
        return _launchWebRazorpay(
          amount: amount,
          memberName: memberName,
          phone: phone,
          description: description,
        );
      } else {
        return _launchNativeRazorpay(
          amount: amount,
          memberName: memberName,
          phone: phone,
          description: description,
        );
      }
    }

    if (!context.mounted) {
      return const PaymentResult(
        success: false,
        transactionId: '',
        gateway: 'Razorpay',
        errorMessage: 'Context unavailable',
      );
    }

    return _showTestCheckoutDialog(
      context: context,
      amount: amount,
      memberName: memberName,
      phone: phone,
      description: description,
    );
  }

  static Future<PaymentResult> _launchWebRazorpay({
    required double amount,
    required String memberName,
    required String phone,
    required String description,
  }) async {
    final completer = Completer<PaymentResult>();
    try {
      final options = <String, dynamic>{
        'key': _razorpayKey,
        'amount': (amount * 100).round(),
        'currency': 'INR',
        'name': 'Nakshatra Homestay',
        'description': description,
        'prefill': {
          'name': memberName,
          'contact': '+91$phone',
        },
        'theme': {'color': '#0F172A'},
        'handler': ((JSAny response) {
          String paymentId = 'pay_rzp_${DateTime.now().millisecondsSinceEpoch}';
          try {
            final obj = response as JSObject;
            final idVal = obj.getProperty('razorpay_payment_id'.toJS);
            if (idVal != null) {
              paymentId = (idVal as JSString).toDart;
            }
          } catch (_) {}
          if (!completer.isCompleted) {
            completer.complete(PaymentResult(
              success: true,
              transactionId: paymentId,
              gateway: 'Razorpay',
            ));
          }
        }).toJS,
        'modal': {
          'ondismiss': (() {
            if (!completer.isCompleted) {
              completer.complete(const PaymentResult(
                success: false,
                transactionId: '',
                gateway: 'Razorpay',
                errorMessage: 'Payment cancelled',
              ));
            }
          }).toJS,
        },
      }.jsify();

      final rzpConstructor =
          globalContext.getProperty('Razorpay'.toJS) as JSFunction?;
      if (rzpConstructor == null) {
        return const PaymentResult(
          success: false,
          transactionId: '',
          gateway: 'Razorpay',
          errorMessage: 'Razorpay checkout.js not loaded',
        );
      }
      final instance = rzpConstructor.callAsConstructor<JSObject>(options);
      instance.callMethod('open'.toJS);
    } catch (e) {
      if (!completer.isCompleted) {
        completer.complete(PaymentResult(
          success: false,
          transactionId: '',
          gateway: 'Razorpay',
          errorMessage: e.toString(),
        ));
      }
    }
    return completer.future;
  }

  static Future<PaymentResult> _launchNativeRazorpay({
    required double amount,
    required String memberName,
    required String phone,
    required String description,
  }) async {
    final razorpay = Razorpay();
    final completer = Completer<PaymentResult>();

    razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, (PaymentSuccessResponse r) {
      if (!completer.isCompleted) {
        completer.complete(PaymentResult(
          success: true,
          transactionId:
              r.paymentId ?? 'rzp_${DateTime.now().millisecondsSinceEpoch}',
          gateway: 'Razorpay',
        ));
      }
      razorpay.clear();
    });

    razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, (PaymentFailureResponse r) {
      if (!completer.isCompleted) {
        completer.complete(PaymentResult(
          success: false,
          transactionId: '',
          gateway: 'Razorpay',
          errorMessage: r.message ?? 'Payment failed',
        ));
      }
      razorpay.clear();
    });

    razorpay.open({
      'key': _razorpayKey,
      'amount': (amount * 100).round(),
      'name': 'Nakshatra Homestay',
      'description': description,
      'prefill': {
        'contact': '+91$phone',
        'name': memberName,
      },
      'theme': {'color': '#0F172A'},
    });

    return completer.future;
  }

  static Future<PaymentResult> _showTestCheckoutDialog({
    required BuildContext context,
    required double amount,
    required String memberName,
    required String phone,
    required String description,
  }) async {
    String selectedMethod = 'UPI (GPay / PhonePe)';
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              title: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F172A),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.payment, color: Colors.amber),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Razorpay Checkout',
                            style: TextStyle(fontSize: 16)),
                        Text('Test Mode • Nakshatra Homestay',
                            style:
                                TextStyle(fontSize: 11, color: Colors.grey)),
                      ],
                    ),
                  ),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(description,
                            style: const TextStyle(
                                fontWeight: FontWeight.w600, fontSize: 13)),
                        const SizedBox(height: 6),
                        Text(
                          '₹${amount.toStringAsFixed(0)}',
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        Text('$memberName • +91 $phone',
                            style: const TextStyle(
                                fontSize: 12, color: Colors.grey)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text('Select Payment Method',
                      style:
                          TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                  const SizedBox(height: 8),
                  for (final method in [
                    'UPI (GPay / PhonePe)',
                    'Debit / Credit Card',
                    'NetBanking'
                  ])
                    RadioListTile<String>(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(method, style: const TextStyle(fontSize: 13)),
                      value: method,
                      groupValue: selectedMethod,
                      onChanged: (val) {
                        if (val != null) {
                          setState(() => selectedMethod = val);
                        }
                      },
                    ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Cancel'),
                ),
                ElevatedButton.icon(
                  onPressed: () => Navigator.pop(ctx, true),
                  icon: const Icon(Icons.lock_outline, size: 18),
                  label: Text('Pay ₹${amount.toStringAsFixed(0)}'),
                ),
              ],
            );
          },
        );
      },
    );

    if (confirmed == true) {
      return PaymentResult(
        success: true,
        transactionId:
            'pay_rzp_${DateTime.now().millisecondsSinceEpoch.toString().substring(5)}',
        gateway: 'Razorpay ($selectedMethod)',
      );
    }
    return const PaymentResult(
      success: false,
      transactionId: '',
      gateway: 'Razorpay',
      errorMessage: 'Payment cancelled by user',
    );
  }
}
