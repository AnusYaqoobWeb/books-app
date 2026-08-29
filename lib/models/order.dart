import '../config/constants.dart';
import 'address.dart';
import 'payment_method.dart';

/// A single line item inside an order.
class OrderItem {
  final String bookId;
  final String title;
  final String author;
  final String coverImageUrl;
  final int quantity;
  final double price;
  final double originalPrice;

  const OrderItem({
    required this.bookId,
    required this.title,
    required this.author,
    required this.coverImageUrl,
    required this.quantity,
    required this.price,
    this.originalPrice = 0,
  });

  factory OrderItem.fromMap(Map<String, dynamic> map) {
    return OrderItem(
      bookId: map['bookId'] as String? ?? '',
      title: map['title'] as String? ?? '',
      author: map['author'] as String? ?? '',
      coverImageUrl: map['coverImageUrl'] as String? ?? '',
      quantity: (map['quantity'] as num?)?.toInt() ?? 1,
      price: (map['price'] as num?)?.toDouble() ?? 0,
      originalPrice: (map['originalPrice'] as num?)?.toDouble() ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'bookId': bookId,
      'title': title,
      'author': author,
      'coverImageUrl': coverImageUrl,
      'quantity': quantity,
      'price': price,
      'originalPrice': originalPrice,
    };
  }

  double get lineTotal => price * quantity;
}

/// Order model, mirrors the `orders/{orderId}` document.
class Order {
  final String id;
  final String userId;
  final String customerName;
  final String customerEmail;
  final String customerPhone;
  final List<OrderItem> items;
  final double totalAmount;
  final Address shippingAddress;
  final PaymentMethod paymentMethod;
  final String status; // see OrderStatus
  final String trackingId;
  final DateTime? orderDate;
  final DateTime? updatedAt;

  // Payment processing type: 'card' | 'cod'. Defaults to 'card' so that old
  // order documents without this field continue to read as Card orders.
  final String paymentType;

  const Order({
    required this.id,
    required this.userId,
    required this.items,
    required this.totalAmount,
    required this.shippingAddress,
    required this.paymentMethod,
    required this.status,
    required this.trackingId,
    this.customerName = '',
    this.customerEmail = '',
    this.customerPhone = '',
    this.orderDate,
    this.updatedAt,
    this.paymentType = 'card',
  });

  Order copyWith({
    String? status,
    String? customerName,
    String? customerEmail,
    String? customerPhone,
    DateTime? updatedAt,
    String? paymentType,
  }) {
    return Order(
      id: id,
      userId: userId,
      items: items,
      totalAmount: totalAmount,
      shippingAddress: shippingAddress,
      paymentMethod: paymentMethod,
      status: status ?? this.status,
      trackingId: trackingId,
      customerName: customerName ?? this.customerName,
      customerEmail: customerEmail ?? this.customerEmail,
      customerPhone: customerPhone ?? this.customerPhone,
      orderDate: orderDate,
      updatedAt: updatedAt ?? this.updatedAt,
      paymentType: paymentType ?? this.paymentType,
    );
  }

  factory Order.fromMap(String id, Map<String, dynamic> map) {
    return Order(
      id: id,
      userId: map['userId'] as String? ?? '',
      items: _parseItems(map['items']),
      totalAmount: (map['totalAmount'] as num?)?.toDouble() ??
          (map['total'] as num?)?.toDouble() ??
          0,
      shippingAddress: Address.fromMap(
        Map<String, dynamic>.from((map['shippingAddress'] as Map?) ?? {}),
      ),
      paymentMethod: PaymentMethod.fromMap(
        Map<String, dynamic>.from((map['paymentMethod'] as Map?) ?? {}),
      ),
      status: map['status'] as String? ?? OrderStatus.pending,
      trackingId: map['trackingId'] as String? ?? '',
      customerName: map['customerName'] as String? ?? '',
      customerEmail: map['customerEmail'] as String? ?? '',
      customerPhone: map['customerPhone'] as String? ?? '',
      orderDate: _parseDate(map['orderDate']),
      updatedAt: _parseDate(map['updatedAt']),
      paymentType: map['paymentType'] as String? ?? 'card',
    );
  }

  // ---------------------------------------------------------------------------
  // Parsers are defensive on purpose. A single malformed order document must
  // not crash the entire orders stream — bad documents are skipped in the
  // service layer (see FirestoreService streamUserOrders).
  // ---------------------------------------------------------------------------
  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    // Firestore `Timestamp` exposes `toDate()`. Call via dynamic so we don't
    // need to import cloud_firestore here (keeps models SDK-free/testable).
    try {
      return (value as dynamic).toDate() as DateTime?;
    } catch (_) {
      return null;
    }
  }

  static List<OrderItem> _parseItems(dynamic raw) {
    if (raw is! List) return const <OrderItem>[];
    final items = <OrderItem>[];
    for (final e in raw) {
      if (e is! Map) {
        // Skip malformed / null entries rather than crashing the stream.
        continue;
      }
      try {
        items.add(OrderItem.fromMap(Map<String, dynamic>.from(e)));
      } catch (_) {
        // Skip an individual item that can't be parsed.
        continue;
      }
    }
    return items;
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'items': items.map((e) => e.toMap()).toList(),
      'totalAmount': totalAmount,
      'shippingAddress': shippingAddress.toMap(),
      'paymentMethod': paymentMethod.toMap(),
      'status': status,
      'trackingId': trackingId,
      'customerName': customerName,
      'customerEmail': customerEmail,
      'customerPhone': customerPhone,
      'orderDate': orderDate ?? DateTime.now(),
      'updatedAt': updatedAt ?? DateTime.now(),
      'paymentType': paymentType,
    };
  }

  int get itemCount => items.fold(0, (acc, i) => acc + i.quantity);

  /// Active = anything that has not reached a terminal state yet
  /// (delivered / cancelled). This keeps pending, confirmed, shipped and
  /// any other non-terminal status (e.g. processing, preparing) in the
  /// "Active Orders" section and is a strict complement of [isPast].
  bool get isActive => !isPast;

  bool get isPast => OrderStatus.past.contains(status);

  bool get isCancellable => status == 'pending';

  bool get isCod => paymentType == PaymentType.cod;
}