class LoyaltyMember {
  final int id;
  final String memberNumber;
  final String cardBarcode;
  final int currentPoints;
  final int lifetimePoints;
  final String? cardStatus;
  final String? customerName;
  final String? customerPhone;
  final double? discountPercent;
  final String? tierName;

  LoyaltyMember({
    required this.id,
    required this.memberNumber,
    required this.cardBarcode,
    required this.currentPoints,
    required this.lifetimePoints,
    required this.cardStatus,
    required this.customerName,
    required this.customerPhone,
    required this.discountPercent,
    required this.tierName,
  });

  factory LoyaltyMember.fromJson(Map<String, dynamic> json) {
    final customer = (json['customer'] as Map?)?.cast<String, dynamic>();
    final tier = (json['tier'] as Map?)?.cast<String, dynamic>();
    return LoyaltyMember(
      id: (json['id'] ?? 0) as int,
      memberNumber: (json['member_number'] ?? '').toString(),
      cardBarcode: (json['card_barcode'] ?? '').toString(),
      currentPoints: (json['current_points'] ?? 0) as int,
      lifetimePoints: (json['lifetime_points'] ?? 0) as int,
      cardStatus: json['card_status']?.toString(),
      customerName: customer?['name']?.toString(),
      customerPhone: customer?['phone']?.toString(),
      discountPercent: (tier?['discount_percent'] as num?)?.toDouble(),
      tierName: tier?['name']?.toString(),
    );
  }
}
