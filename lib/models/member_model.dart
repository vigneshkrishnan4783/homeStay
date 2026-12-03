class Member {
  final String id;
  final String businessId;
  final String uniqueId;
  final String name;
  final String phone;
  final String password;
  final String address;
  final String stayReason;
  final String hostelId;
  final String hostelName;
  final String roomNumber;
  final DateTime joinDate;
  final double monthlyRent;
  final String? photoUrl;
  final String? idProofType; // 'Aadhaar Card', 'PAN Card', 'Driving License'
  final String? idProofNumber;
  final String? idProofFrontUrl;
  final String? idProofBackUrl;
  final String? aadhaarNumber;
  final String? aadhaarDocUrl;
  final String? panNumber;
  final String? panDocUrl;
  final String? fcmToken;
  final String? authUid;
  final bool isActive;
  final bool isVerifiedByAdmin;
  final String? delayReason;
  final DateTime? delayUpdatedAt;
  final int manualPendingMonths;
  final double manualPendingAmount;

  const Member({
    required this.id,
    this.businessId = '',
    required this.uniqueId,
    required this.name,
    required this.phone,
    this.password = '',
    required this.address,
    this.stayReason = '',
    required this.hostelId,
    required this.hostelName,
    required this.roomNumber,
    required this.joinDate,
    required this.monthlyRent,
    this.photoUrl,
    this.idProofType,
    this.idProofNumber,
    this.idProofFrontUrl,
    this.idProofBackUrl,
    this.aadhaarNumber,
    this.aadhaarDocUrl,
    this.panNumber,
    this.panDocUrl,
    this.fcmToken,
    this.authUid,
    this.isActive = true,
    this.isVerifiedByAdmin = true,
    this.delayReason,
    this.delayUpdatedAt,
    this.manualPendingMonths = 0,
    this.manualPendingAmount = 0,
  });

  bool get hasCompleteKyc =>
      (photoUrl != null && photoUrl!.isNotEmpty) &&
      (idProofType != null && idProofType!.isNotEmpty) &&
      (idProofFrontUrl != null && idProofFrontUrl!.isNotEmpty) &&
      (idProofBackUrl != null && idProofBackUrl!.isNotEmpty) &&
      stayReason.trim().isNotEmpty;

  String get maskedIdNumber {
    final raw = (idProofNumber ?? aadhaarNumber ?? panNumber ?? '')
        .replaceAll(RegExp(r'\s+'), '');
    if (raw.length < 4) return 'XXXX-XXXX-XXXX';
    return 'XXXX-XXXX-${raw.substring(raw.length - 4)}';
  }

  String get maskedAadhaar {
    final raw = (aadhaarNumber ?? '').replaceAll(RegExp(r'\s+'), '');
    if (raw.length < 4) return 'XXXX-XXXX-XXXX';
    return 'XXXX-XXXX-${raw.substring(raw.length - 4)}';
  }

  String get maskedPan {
    final raw = (panNumber ?? '').trim();
    if (raw.length < 4) return 'XXXXXXXXXX';
    return '${raw.substring(0, 2)}XXXXX${raw.substring(raw.length - 2)}';
  }

  factory Member.fromMap(String id, Map<String, dynamic> map) {
    return Member(
      id: id,
      businessId: map['businessId'] as String? ?? '',
      uniqueId: map['uniqueId'] as String? ?? '',
      name: map['name'] as String? ?? '',
      phone: map['phone'] as String? ?? '',
      password: map['password'] as String? ?? '',
      address: map['address'] as String? ?? '',
      stayReason: map['stayReason'] as String? ?? '',
      hostelId: map['hostelId'] as String? ?? '',
      hostelName: map['hostelName'] as String? ?? '',
      roomNumber: map['roomNumber'] as String? ?? '',
      joinDate:
          DateTime.tryParse(map['joinDate'] as String? ?? '') ?? DateTime.now(),
      monthlyRent: (map['monthlyRent'] as num?)?.toDouble() ?? 0,
      photoUrl: map['photoUrl'] as String?,
      idProofType: map['idProofType'] as String?,
      idProofNumber: map['idProofNumber'] as String?,
      idProofFrontUrl: map['idProofFrontUrl'] as String?,
      idProofBackUrl: map['idProofBackUrl'] as String?,
      aadhaarNumber: map['aadhaarNumber'] as String?,
      aadhaarDocUrl: map['aadhaarDocUrl'] as String?,
      panNumber: map['panNumber'] as String?,
      panDocUrl: map['panDocUrl'] as String?,
      fcmToken: map['fcmToken'] as String?,
      authUid: map['authUid'] as String?,
      isActive: map['isActive'] as bool? ?? true,
      isVerifiedByAdmin: map['isVerifiedByAdmin'] as bool? ?? true,
      delayReason: map['delayReason'] as String?,
      delayUpdatedAt: DateTime.tryParse(map['delayUpdatedAt'] as String? ?? ''),
      manualPendingMonths:
          (map['manualPendingMonths'] as num?)?.toInt() ?? 0,
      manualPendingAmount:
          (map['manualPendingAmount'] as num?)?.toDouble() ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'businessId': businessId,
      'uniqueId': uniqueId,
      'name': name,
      'phone': phone,
      'password': password,
      'address': address,
      'stayReason': stayReason,
      'hostelId': hostelId,
      'hostelName': hostelName,
      'roomNumber': roomNumber,
      'joinDate': joinDate.toIso8601String(),
      'monthlyRent': monthlyRent,
      'photoUrl': photoUrl,
      'idProofType': idProofType,
      'idProofNumber': idProofNumber,
      'idProofFrontUrl': idProofFrontUrl,
      'idProofBackUrl': idProofBackUrl,
      'aadhaarNumber': aadhaarNumber,
      'aadhaarDocUrl': aadhaarDocUrl,
      'panNumber': panNumber,
      'panDocUrl': panDocUrl,
      'fcmToken': fcmToken,
      'authUid': authUid,
      'isActive': isActive,
      'isVerifiedByAdmin': isVerifiedByAdmin,
      'delayReason': delayReason,
      'delayUpdatedAt': delayUpdatedAt?.toIso8601String(),
      'manualPendingMonths': manualPendingMonths,
      'manualPendingAmount': manualPendingAmount,
    };
  }

  Member copyWith({
    String? uniqueId,
    String? name,
    String? phone,
    String? password,
    String? address,
    String? stayReason,
    String? hostelId,
    String? hostelName,
    String? roomNumber,
    DateTime? joinDate,
    double? monthlyRent,
    String? photoUrl,
    String? idProofType,
    String? idProofNumber,
    String? idProofFrontUrl,
    String? idProofBackUrl,
    String? aadhaarNumber,
    String? aadhaarDocUrl,
    String? panNumber,
    String? panDocUrl,
    String? fcmToken,
    String? authUid,
    bool? isActive,
    bool? isVerifiedByAdmin,
    String? delayReason,
    DateTime? delayUpdatedAt,
    int? manualPendingMonths,
    double? manualPendingAmount,
  }) {
    return Member(
      id: id,
      businessId: businessId,
      uniqueId: uniqueId ?? this.uniqueId,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      password: password ?? this.password,
      address: address ?? this.address,
      stayReason: stayReason ?? this.stayReason,
      hostelId: hostelId ?? this.hostelId,
      hostelName: hostelName ?? this.hostelName,
      roomNumber: roomNumber ?? this.roomNumber,
      joinDate: joinDate ?? this.joinDate,
      monthlyRent: monthlyRent ?? this.monthlyRent,
      photoUrl: photoUrl ?? this.photoUrl,
      idProofType: idProofType ?? this.idProofType,
      idProofNumber: idProofNumber ?? this.idProofNumber,
      idProofFrontUrl: idProofFrontUrl ?? this.idProofFrontUrl,
      idProofBackUrl: idProofBackUrl ?? this.idProofBackUrl,
      aadhaarNumber: aadhaarNumber ?? this.aadhaarNumber,
      aadhaarDocUrl: aadhaarDocUrl ?? this.aadhaarDocUrl,
      panNumber: panNumber ?? this.panNumber,
      panDocUrl: panDocUrl ?? this.panDocUrl,
      fcmToken: fcmToken ?? this.fcmToken,
      authUid: authUid ?? this.authUid,
      isActive: isActive ?? this.isActive,
      isVerifiedByAdmin: isVerifiedByAdmin ?? this.isVerifiedByAdmin,
      delayReason: delayReason ?? this.delayReason,
      delayUpdatedAt: delayUpdatedAt ?? this.delayUpdatedAt,
      manualPendingMonths: manualPendingMonths ?? this.manualPendingMonths,
      manualPendingAmount: manualPendingAmount ?? this.manualPendingAmount,
    );
  }
}
