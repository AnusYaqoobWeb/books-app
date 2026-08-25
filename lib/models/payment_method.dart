/// Saved payment card model stored in the user document.
class PaymentMethod {
  final String id;
  final String type; // 'visa' | 'mastercard' | 'amex' | 'card'
  final String last4;
  final String expiry; // MM/YY
  final bool isDefault;

  const PaymentMethod({
    required this.id,
    required this.type,
    required this.last4,
    required this.expiry,
    this.isDefault = false,
  });

  PaymentMethod copyWith({
    String? id,
    String? type,
    String? last4,
    String? expiry,
    bool? isDefault,
  }) {
    return PaymentMethod(
      id: id ?? this.id,
      type: type ?? this.type,
      last4: last4 ?? this.last4,
      expiry: expiry ?? this.expiry,
      isDefault: isDefault ?? this.isDefault,
    );
  }

  factory PaymentMethod.fromMap(Map<String, dynamic> map) {
    return PaymentMethod(
      id: map['id'] as String? ?? '',
      type: map['type'] as String? ?? 'card',
      last4: map['last4'] as String? ?? '',
      expiry: map['expiry'] as String? ?? '',
      isDefault: map['isDefault'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type,
      'last4': last4,
      'expiry': expiry,
      'isDefault': isDefault,
    };
  }

  String get displayName => '$type •••• $last4';
}