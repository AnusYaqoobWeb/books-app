import 'book.dart';

/// A single line item inside the cart.
class CartItem {
  final String bookId;
  final String title;
  final String coverImageUrl;
  final int quantity;
  final double priceAtTime;

  const CartItem({
    required this.bookId,
    required this.title,
    required this.coverImageUrl,
    required this.quantity,
    required this.priceAtTime,
  });

  CartItem copyWith({int? quantity}) {
    return CartItem(
      bookId: bookId,
      title: title,
      coverImageUrl: coverImageUrl,
      quantity: quantity ?? this.quantity,
      priceAtTime: priceAtTime,
    );
  }

  factory CartItem.fromMap(Map<String, dynamic> map) {
    return CartItem(
      bookId: map['bookId'] as String? ?? '',
      title: map['title'] as String? ?? '',
      coverImageUrl: map['coverImageUrl'] as String? ?? '',
      quantity: (map['quantity'] as num?)?.toInt() ?? 1,
      priceAtTime: (map['priceAtTime'] as num?)?.toDouble() ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'bookId': bookId,
      'title': title,
      'coverImageUrl': coverImageUrl,
      'quantity': quantity,
      'priceAtTime': priceAtTime,
    };
  }

  double get lineTotal => priceAtTime * quantity;

  factory CartItem.fromBook(Book book, {int quantity = 1}) {
    return CartItem(
      bookId: book.id,
      title: book.title,
      coverImageUrl: book.coverImageUrl,
      quantity: quantity,
      priceAtTime: book.effectivePrice,
    );
  }
}

/// Cart model, mirrors the `carts/{userId}` document.
class Cart {
  final String userId;
  final List<CartItem> items;
  final double totalAmount;
  final DateTime? updatedAt;

  const Cart({
    required this.userId,
    required this.items,
    this.totalAmount = 0,
    this.updatedAt,
  });

  factory Cart.fromMap(String userId, Map<String, dynamic> map) {
    return Cart(
      userId: userId,
      items: ((map['items'] as List?) ?? const [])
          .map((e) => CartItem.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList(),
      totalAmount: (map['totalAmount'] as num?)?.toDouble() ?? 0,
      updatedAt: (map['updatedAt'] as dynamic)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'items': items.map((e) => e.toMap()).toList(),
      'totalAmount': totalAmount,
      'updatedAt': updatedAt ?? DateTime.now(),
    };
  }

  int get itemCount => items.fold(0, (acc, i) => acc + i.quantity);

  double get subtotal => items.fold(0, (acc, i) => acc + i.lineTotal);

  bool get isEmpty => items.isEmpty;
}