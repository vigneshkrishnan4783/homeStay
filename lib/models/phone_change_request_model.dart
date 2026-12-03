enum RequestStatus { pending, approved, rejected }

class PhoneChangeRequest {
  final String id;
  final String businessId;
  final String memberId;
  final String memberName;
  final String uniqueId;
  final String oldPhone;
  final String newPhone;
  final String reason;
  final RequestStatus status;
  final DateTime requestedAt;
  final DateTime? reviewedAt;

  const PhoneChangeRequest({
    required this.id,
    this.businessId = '',
    required this.memberId,
    required this.memberName,
    required this.uniqueId,
    required this.oldPhone,
    required this.newPhone,
    required this.reason,
    required this.status,
    required this.requestedAt,
    this.reviewedAt,
  });

  factory PhoneChangeRequest.fromMap(String id, Map<String, dynamic> map) {
    final statusStr = map['status'] as String? ?? 'pending';
    return PhoneChangeRequest(
      id: id,
      businessId: map['businessId'] as String? ?? '',
      memberId: map['memberId'] as String? ?? '',
      memberName: map['memberName'] as String? ?? '',
      uniqueId: map['uniqueId'] as String? ?? '',
      oldPhone: map['oldPhone'] as String? ?? '',
      newPhone: map['newPhone'] as String? ?? '',
      reason: map['reason'] as String? ?? '',
      status: RequestStatus.values.firstWhere(
        (e) => e.name == statusStr,
        orElse: () => RequestStatus.pending,
      ),
      requestedAt: DateTime.tryParse(map['requestedAt'] as String? ?? '') ??
          DateTime.now(),
      reviewedAt: DateTime.tryParse(map['reviewedAt'] as String? ?? ''),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'businessId': businessId,
      'memberId': memberId,
      'memberName': memberName,
      'uniqueId': uniqueId,
      'oldPhone': oldPhone,
      'newPhone': newPhone,
      'reason': reason,
      'status': status.name,
      'requestedAt': requestedAt.toIso8601String(),
      'reviewedAt': reviewedAt?.toIso8601String(),
    };
  }

  PhoneChangeRequest copyWith({
    RequestStatus? status,
    DateTime? reviewedAt,
  }) {
    return PhoneChangeRequest(
      id: id,
      businessId: businessId,
      memberId: memberId,
      memberName: memberName,
      uniqueId: uniqueId,
      oldPhone: oldPhone,
      newPhone: newPhone,
      reason: reason,
      status: status ?? this.status,
      requestedAt: requestedAt,
      reviewedAt: reviewedAt ?? this.reviewedAt,
    );
  }
}
