class LoyaltyTransaction {
  final int id;
  final String transactionType;
  final int points;
  final int balanceAfter;
  final String? description;
  final String? createdAt;

  LoyaltyTransaction({
    required this.id,
    required this.transactionType,
    required this.points,
    required this.balanceAfter,
    required this.description,
    required this.createdAt,
  });

  factory LoyaltyTransaction.fromJson(Map<String, dynamic> json) {
    return LoyaltyTransaction(
      id: (json['id'] ?? 0) as int,
      transactionType: (json['transaction_type'] ?? '').toString(),
      points: (json['points'] ?? 0) as int,
      balanceAfter: (json['balance_after'] ?? 0) as int,
      description: json['description']?.toString(),
      createdAt: json['created_at']?.toString(),
    );
  }
}
