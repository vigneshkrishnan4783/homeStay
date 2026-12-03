enum ComplaintStatus { open, inProgress, resolved }

class ComplaintMessage {
  final String id;
  final String senderRole; // 'member' or 'admin'
  final String senderName;
  final String text;
  final DateTime sentAt;

  const ComplaintMessage({
    required this.id,
    required this.senderRole,
    required this.senderName,
    required this.text,
    required this.sentAt,
  });

  factory ComplaintMessage.fromMap(String id, Map<String, dynamic> map) {
    return ComplaintMessage(
      id: id,
      senderRole: map['senderRole'] as String? ?? 'member',
      senderName: map['senderName'] as String? ?? '',
      text: map['text'] as String? ?? '',
      sentAt:
          DateTime.tryParse(map['sentAt'] as String? ?? '') ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'senderRole': senderRole,
      'senderName': senderName,
      'text': text,
      'sentAt': sentAt.toIso8601String(),
    };
  }
}

class Complaint {
  final String id;
  final String businessId;
  final String memberId;
  final String memberName;
  final String hostelId;
  final String hostelName;
  final String roomNumber;
  final String category;
  final String title;
  final ComplaintStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<ComplaintMessage> messages;

  const Complaint({
    required this.id,
    this.businessId = '',
    required this.memberId,
    required this.memberName,
    required this.hostelId,
    required this.hostelName,
    required this.roomNumber,
    required this.category,
    required this.title,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.messages = const [],
  });

  factory Complaint.fromMap(String id, Map<String, dynamic> map,
      {List<ComplaintMessage> messages = const []}) {
    final statusStr = map['status'] as String? ?? 'open';
    return Complaint(
      id: id,
      businessId: map['businessId'] as String? ?? '',
      memberId: map['memberId'] as String? ?? '',
      memberName: map['memberName'] as String? ?? '',
      hostelId: map['hostelId'] as String? ?? '',
      hostelName: map['hostelName'] as String? ?? '',
      roomNumber: map['roomNumber'] as String? ?? '',
      category: map['category'] as String? ?? 'General',
      title: map['title'] as String? ?? '',
      status: ComplaintStatus.values.firstWhere(
        (e) => e.name == statusStr,
        orElse: () => ComplaintStatus.open,
      ),
      createdAt: DateTime.tryParse(map['createdAt'] as String? ?? '') ??
          DateTime.now(),
      updatedAt: DateTime.tryParse(map['updatedAt'] as String? ?? '') ??
          DateTime.now(),
      messages: messages,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'businessId': businessId,
      'memberId': memberId,
      'memberName': memberName,
      'hostelId': hostelId,
      'hostelName': hostelName,
      'roomNumber': roomNumber,
      'category': category,
      'title': title,
      'status': status.name,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  Complaint copyWith({
    ComplaintStatus? status,
    DateTime? updatedAt,
    List<ComplaintMessage>? messages,
  }) {
    return Complaint(
      id: id,
      businessId: businessId,
      memberId: memberId,
      memberName: memberName,
      hostelId: hostelId,
      hostelName: hostelName,
      roomNumber: roomNumber,
      category: category,
      title: title,
      status: status ?? this.status,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      messages: messages ?? this.messages,
    );
  }
}
