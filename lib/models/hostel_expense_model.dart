class HostelExpense {
  final String id;
  final String businessId;
  final String hostelId;
  final String monthKey; // 'yyyy-MM' e.g. '2026-12'
  final double waterBill;
  final double electricityBill;
  final double maintenanceCost;
  final double buildingRent;
  final double otherExpense;
  final DateTime updatedAt;

  const HostelExpense({
    required this.id,
    this.businessId = '',
    required this.hostelId,
    required this.monthKey,
    this.waterBill = 0,
    this.electricityBill = 0,
    this.maintenanceCost = 0,
    this.buildingRent = 0,
    this.otherExpense = 0,
    required this.updatedAt,
  });

  double get totalExpenses =>
      waterBill + electricityBill + maintenanceCost + buildingRent + otherExpense;

  factory HostelExpense.fromMap(String id, Map<String, dynamic> map) {
    return HostelExpense(
      id: id,
      businessId: map['businessId'] as String? ?? '',
      hostelId: map['hostelId'] as String? ?? '',
      monthKey: map['monthKey'] as String? ?? '',
      waterBill: (map['waterBill'] as num?)?.toDouble() ?? 0,
      electricityBill: (map['electricityBill'] as num?)?.toDouble() ?? 0,
      maintenanceCost: (map['maintenanceCost'] as num?)?.toDouble() ?? 0,
      buildingRent: (map['buildingRent'] as num?)?.toDouble() ?? 0,
      otherExpense: (map['otherExpense'] as num?)?.toDouble() ?? 0,
      updatedAt:
          DateTime.tryParse(map['updatedAt'] as String? ?? '') ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'businessId': businessId,
      'hostelId': hostelId,
      'monthKey': monthKey,
      'waterBill': waterBill,
      'electricityBill': electricityBill,
      'maintenanceCost': maintenanceCost,
      'buildingRent': buildingRent,
      'otherExpense': otherExpense,
      'updatedAt': updatedAt.toIso8601String(),
    };
  }
}
