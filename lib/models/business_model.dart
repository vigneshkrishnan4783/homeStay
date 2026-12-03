enum SubscriptionPlan {
  free, // Up to 15 members, AdMob enabled
  growthMonthly, // ₹2,500/mo, Unlimited members, AdMob enabled
  proAdFreeMonthly, // ₹3,500/mo, Unlimited members, Ad-Free
  proAdFreeSixMonth, // 6-Month Ad-Free, Unlimited members
}

class BusinessTenant {
  final String id;
  final String businessName;
  final String ownerName;
  final String ownerPhone;
  final String ownerPassword;
  final String joinCode; // e.g. NAK-4821
  final String? licenseDocUrl;
  final SubscriptionPlan plan;
  final double totalPaidToPlatform;
  final DateTime createdAt;
  final DateTime? subscriptionExpiresAt;
  final bool isActive;
  final String themeKey;
  final String languageCode; // 'en', 'ta', 'ml'
  final String iconKey;

  static const int freeMemberLimit = 15;

  const BusinessTenant({
    required this.id,
    required this.businessName,
    required this.ownerName,
    required this.ownerPhone,
    required this.ownerPassword,
    required this.joinCode,
    this.licenseDocUrl,
    this.plan = SubscriptionPlan.free,
    this.totalPaidToPlatform = 0,
    required this.createdAt,
    this.subscriptionExpiresAt,
    this.isActive = true,
    this.themeKey = 'midnightGold',
    this.languageCode = 'en',
    this.iconKey = 'apartment',
  });

  bool get isFreePlan => plan == SubscriptionPlan.free;
  bool get adsEnabled =>
      plan == SubscriptionPlan.free || plan == SubscriptionPlan.growthMonthly;
  int get memberLimit => isFreePlan ? freeMemberLimit : 999999;

  String get planLabel => switch (plan) {
        SubscriptionPlan.free => 'Free Starter (Max 15 Members)',
        SubscriptionPlan.growthMonthly => 'Growth (₹2,500/mo • Unlimited)',
        SubscriptionPlan.proAdFreeMonthly =>
          'Pro Ad-Free (₹3,500/mo • No Ads)',
        SubscriptionPlan.proAdFreeSixMonth =>
          '6-Month Pro Ad-Free (No Ads)',
      };

  factory BusinessTenant.fromMap(String id, Map<String, dynamic> map) {
    final planStr = map['plan'] as String? ?? 'free';
    return BusinessTenant(
      id: id,
      businessName: map['businessName'] as String? ?? '',
      ownerName: map['ownerName'] as String? ?? '',
      ownerPhone: map['ownerPhone'] as String? ?? '',
      ownerPassword: map['ownerPassword'] as String? ?? '',
      joinCode: map['joinCode'] as String? ?? '',
      licenseDocUrl: map['licenseDocUrl'] as String?,
      plan: SubscriptionPlan.values.firstWhere(
        (e) => e.name == planStr,
        orElse: () => SubscriptionPlan.free,
      ),
      totalPaidToPlatform:
          (map['totalPaidToPlatform'] as num?)?.toDouble() ?? 0,
      createdAt:
          DateTime.tryParse(map['createdAt'] as String? ?? '') ?? DateTime.now(),
      subscriptionExpiresAt:
          DateTime.tryParse(map['subscriptionExpiresAt'] as String? ?? ''),
      isActive: map['isActive'] as bool? ?? true,
      themeKey: map['themeKey'] as String? ?? 'midnightGold',
      languageCode: map['languageCode'] as String? ?? 'en',
      iconKey: map['iconKey'] as String? ?? 'apartment',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'businessName': businessName,
      'ownerName': ownerName,
      'ownerPhone': ownerPhone,
      'ownerPassword': ownerPassword,
      'joinCode': joinCode,
      'licenseDocUrl': licenseDocUrl,
      'plan': plan.name,
      'totalPaidToPlatform': totalPaidToPlatform,
      'createdAt': createdAt.toIso8601String(),
      'subscriptionExpiresAt': subscriptionExpiresAt?.toIso8601String(),
      'isActive': isActive,
      'themeKey': themeKey,
      'languageCode': languageCode,
      'iconKey': iconKey,
    };
  }

  BusinessTenant copyWith({
    String? businessName,
    String? ownerName,
    String? ownerPhone,
    String? ownerPassword,
    String? licenseDocUrl,
    SubscriptionPlan? plan,
    double? totalPaidToPlatform,
    DateTime? subscriptionExpiresAt,
    bool? isActive,
    String? themeKey,
    String? languageCode,
    String? iconKey,
  }) {
    return BusinessTenant(
      id: id,
      businessName: businessName ?? this.businessName,
      ownerName: ownerName ?? this.ownerName,
      ownerPhone: ownerPhone ?? this.ownerPhone,
      ownerPassword: ownerPassword ?? this.ownerPassword,
      joinCode: joinCode,
      licenseDocUrl: licenseDocUrl ?? this.licenseDocUrl,
      plan: plan ?? this.plan,
      totalPaidToPlatform: totalPaidToPlatform ?? this.totalPaidToPlatform,
      createdAt: createdAt,
      subscriptionExpiresAt:
          subscriptionExpiresAt ?? this.subscriptionExpiresAt,
      isActive: isActive ?? this.isActive,
      themeKey: themeKey ?? this.themeKey,
      languageCode: languageCode ?? this.languageCode,
      iconKey: iconKey ?? this.iconKey,
    );
  }
}

class PlatformSupportRequest {
  final String id;
  final String businessId;
  final String businessName;
  final String ownerName;
  final String ownerPhone;
  final String requestedPlan;
  final String message;
  final String status; // 'pending' | 'approved' | 'resolved'
  final DateTime createdAt;

  const PlatformSupportRequest({
    required this.id,
    required this.businessId,
    required this.businessName,
    required this.ownerName,
    required this.ownerPhone,
    required this.requestedPlan,
    required this.message,
    this.status = 'pending',
    required this.createdAt,
  });

  factory PlatformSupportRequest.fromMap(String id, Map<String, dynamic> map) {
    return PlatformSupportRequest(
      id: id,
      businessId: map['businessId'] as String? ?? '',
      businessName: map['businessName'] as String? ?? '',
      ownerName: map['ownerName'] as String? ?? '',
      ownerPhone: map['ownerPhone'] as String? ?? '',
      requestedPlan: map['requestedPlan'] as String? ?? '',
      message: map['message'] as String? ?? '',
      status: map['status'] as String? ?? 'pending',
      createdAt:
          DateTime.tryParse(map['createdAt'] as String? ?? '') ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'businessId': businessId,
      'businessName': businessName,
      'ownerName': ownerName,
      'ownerPhone': ownerPhone,
      'requestedPlan': requestedPlan,
      'message': message,
      'status': status,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}
