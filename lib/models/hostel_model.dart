class Hostel {
  final String id;
  final String businessId;
  final String name;
  final String location;
  final int totalRooms;
  final double defaultMonthlyRent;
  final DateTime createdAt;

  const Hostel({
    required this.id,
    this.businessId = '',
    required this.name,
    required this.location,
    required this.totalRooms,
    required this.defaultMonthlyRent,
    required this.createdAt,
  });

  factory Hostel.fromMap(String id, Map<String, dynamic> map) {
    return Hostel(
      id: id,
      businessId: map['businessId'] as String? ?? '',
      name: map['name'] as String? ?? '',
      location: map['location'] as String? ?? '',
      totalRooms: (map['totalRooms'] as num?)?.toInt() ?? 0,
      defaultMonthlyRent: (map['defaultMonthlyRent'] as num?)?.toDouble() ?? 0,
      createdAt: DateTime.tryParse(map['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'businessId': businessId,
      'name': name,
      'location': location,
      'totalRooms': totalRooms,
      'defaultMonthlyRent': defaultMonthlyRent,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  Hostel copyWith({
    String? name,
    String? location,
    int? totalRooms,
    double? defaultMonthlyRent,
  }) {
    return Hostel(
      id: id,
      businessId: businessId,
      name: name ?? this.name,
      location: location ?? this.location,
      totalRooms: totalRooms ?? this.totalRooms,
      defaultMonthlyRent: defaultMonthlyRent ?? this.defaultMonthlyRent,
      createdAt: createdAt,
    );
  }
}
