class PaymentModel {
  final String id;
  final String userId;
  final String orderId;
  final String? paymentId;
  final String? signature;
  final double amount;
  final String status;
  final String gateway;
  final DateTime createdAt;

  PaymentModel({
    required this.id,
    required this.userId,
    required this.orderId,
    this.paymentId,
    this.signature,
    required this.amount,
    required this.status,
    required this.gateway,
    required this.createdAt,
  });

  factory PaymentModel.fromJson(Map<String, dynamic> json) {
    return PaymentModel(
      id: json['id'],
      userId: json['user_id'],
      orderId: json['order_id'],
      paymentId: json['payment_id'],
      signature: json['signature'],
      amount: (json['amount'] as num).toDouble(),
      status: json['status'],
      gateway: json['gateway'],
      createdAt: DateTime.parse(json['created_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'order_id': orderId,
      'payment_id': paymentId,
      'signature': signature,
      'amount': amount,
      'status': status,
      'gateway': gateway,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
