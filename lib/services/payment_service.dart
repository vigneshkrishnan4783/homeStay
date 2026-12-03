import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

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
  /// Replace with your free Razorpay Test Key ID from dashboard.razorpay.com
  /// (e.g. `rzp_test_1DP5mmOlF5G5ag`).
  static const String razorpayTestKey = 'YOUR_RAZORPAY_TEST_KEY';

  static bool get hasLiveRazorpayKey =>
      razorpayTestKey != 'YOUR_RAZORPAY_TEST_KEY' &&
      razorpayTestKey.startsWith('rzp_');

  /// Starts Razorpay checkout on mobile if configured, or opens an interactive
  /// Razorpay Test Mode / UPI checkout sheet for Web & Demo.
  static Future<PaymentResult> startCheckout({
    required BuildContext context,
    required double amount,
    required String memberName,
    required String phone,
    required String description,
  }) async {
    if (!kIsWeb && hasLiveRazorpayKey) {
      return _launchNativeRazorpay(
        amount: amount,
        memberName: memberName,
        phone: phone,
        description: description,
      );
    }

    // Interactive Razorpay / UPI Test Checkout Dialog (works on Web, Android & iOS)
    return _showTestCheckoutDialog(
      context: context,
      amount: amount,
      memberName: memberName,
      phone: phone,
      description: description,
    );
  }

  static Future<PaymentResult> _launchNativeRazorpay({
    required double amount,
    required String memberName,
    required String phone,
    required String description,
  }) async {
    final razorpay = Razorpay();
    var completed = false;
    PaymentResult? result;

    void handleSuccess(PaymentSuccessResponse response) {
      if (completed) return;
      completed = true;
      result = PaymentResult(
        success: true,
        transactionId: response.paymentId ??
            'rzp_${DateTime.now().millisecondsSinceEpoch}',
        gateway: 'Razorpay',
      );
      razorpay.clear();
    }

    void handleError(PaymentFailureResponse response) {
      if (completed) return;
      completed = true;
      result = PaymentResult(
        success: false,
        transactionId: '',
        gateway: 'Razorpay',
        errorMessage: response.message ?? 'Payment failed',
      );
      razorpay.clear();
    }

    void handleExternalWallet(ExternalWalletResponse response) {
      // Handled via success/error callbacks
    }

    razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, handleSuccess);
    razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, handleError);
    razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, handleExternalWallet);

    final options = {
      'key': razorpayTestKey,
      'amount': (amount * 100).round(), // in paise
      'name': 'Nakshatra Homestay',
      'description': description,
      'prefill': {
        'contact': phone,
        'name': memberName,
      },
      'theme': {'color': '#0F172A'},
    };

    razorpay.open(options);

    // Wait until callback fires
    while (!completed) {
      await Future<void>.delayed(const Duration(milliseconds: 200));
    }
    return result!;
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
                        Text('$memberName • $phone',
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
