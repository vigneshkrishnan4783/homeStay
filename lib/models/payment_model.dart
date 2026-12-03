class RentPayment {
  final String id;
  final String businessId;
  final String memberId;
  final String memberName;
  final String hostelId;
  final double amount;
  final int cycleIndex; // 1 = 1st month from joinDate, 2 = 2nd month, etc.
  final String cycleLabel;
  final DateTime paidAt;
  final String gateway; // 'Razorpay', 'UPI', 'Cash'
  final String transactionId;
  final String status; // 'pending_verification' | 'paid'

  bool get isVerified => status == 'paid';

  const RentPayment({
    required this.id,
    this.businessId = '',
    required this.memberId,
    required this.memberName,
    required this.hostelId,
    required this.amount,
    required this.cycleIndex,
    required this.cycleLabel,
    required this.paidAt,
    required this.gateway,
    required this.transactionId,
    this.status = 'paid',
  });

  factory RentPayment.fromMap(String id, Map<String, dynamic> map) {
    return RentPayment(
      id: id,
      businessId: map['businessId'] as String? ?? '',
      memberId: map['memberId'] as String? ?? '',
      memberName: map['memberName'] as String? ?? '',
      hostelId: map['hostelId'] as String? ?? '',
      amount: (map['amount'] as num?)?.toDouble() ?? 0,
      cycleIndex: (map['cycleIndex'] as num?)?.toInt() ?? 1,
      cycleLabel: map['cycleLabel'] as String? ?? '',
      paidAt:
          DateTime.tryParse(map['paidAt'] as String? ?? '') ?? DateTime.now(),
      gateway: map['gateway'] as String? ?? 'Razorpay',
      transactionId: map['transactionId'] as String? ?? '',
      status: map['status'] as String? ?? 'paid',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'businessId': businessId,
      'memberId': memberId,
      'memberName': memberName,
      'hostelId': hostelId,
      'amount': amount,
      'cycleIndex': cycleIndex,
      'cycleLabel': cycleLabel,
      'paidAt': paidAt.toIso8601String(),
      'gateway': gateway,
      'transactionId': transactionId,
      'status': status,
    };
  }
}
