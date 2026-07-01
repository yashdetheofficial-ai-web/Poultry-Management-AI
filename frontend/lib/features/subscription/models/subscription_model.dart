class SubscriptionModel {
  final String id;
  final String userId;
  final String planName;
  final double amount;
  final String status;
  final String? paymentId;
  final DateTime purchaseDate;
  final DateTime? expiryDate;
  final bool isLifetime;

  SubscriptionModel({
    required this.id,
    required this.userId,
    required this.planName,
    required this.amount,
    required this.status,
    this.paymentId,
    required this.purchaseDate,
    this.expiryDate,
    this.isLifetime = false,
  });

  factory SubscriptionModel.fromJson(Map<String, dynamic> json) {
    return SubscriptionModel(
      id: json['id'],
      userId: json['user_id'],
      planName: json['plan_name'],
      amount: (json['amount'] as num).toDouble(),
      status: json['status'],
      paymentId: json['payment_id'],
      purchaseDate: DateTime.parse(json['purchase_date']),
      expiryDate: json['expiry_date'] != null ? DateTime.parse(json['expiry_date']) : null,
      isLifetime: json['is_lifetime'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'plan_name': planName,
      'amount': amount,
      'status': status,
      'payment_id': paymentId,
      'purchase_date': purchaseDate.toIso8601String(),
      'expiry_date': expiryDate?.toIso8601String(),
      'is_lifetime': isLifetime,
    };
  }

  bool get isActive => status == 'active';
}
