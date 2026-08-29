/// Book model, mirrors the `books/{bookId}` Firestore document.
class Book {
  final String id;
  final String title;
  final String author;
  final String authorId;
  final String genre;
  final String description;
  final String coverImageUrl;
  final double price;
  final double? salePrice;
  final bool isOnSale;
  final double rating;
  final int reviewCount;
  final int ratingSum;
  final int stockQuantity;
  final bool isBestseller;
  final bool isNewArrival;
  final DateTime? publishedDate;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const Book({
    required this.id,
    required this.title,
    required this.author,
    this.authorId = '',
    required this.genre,
    required this.description,
    required this.coverImageUrl,
    required this.price,
    this.salePrice,
    this.isOnSale = false,
    this.rating = 0,
    this.reviewCount = 0,
    this.ratingSum = 0,
    this.stockQuantity = 0,
    this.isBestseller = false,
    this.isNewArrival = false,
    this.publishedDate,
    this.createdAt,
    this.updatedAt,
  });

  /// The price the customer actually pays: sale price when valid, otherwise
  /// the original price.
  double get effectivePrice =>
      isOnSale && salePrice != null && salePrice! > 0 && salePrice! < price
          ? salePrice!
          : price;

  /// True when the sale data is complete and consistent.
  bool get hasValidSale =>
      isOnSale &&
      salePrice != null &&
      salePrice! > 0 &&
      salePrice! < price;

  /// Discount percentage, e.g. 40 for "40% OFF". Returns 0 when no valid sale.
  int get discountPercentage {
    if (!hasValidSale) return 0;
    return (((price - salePrice!) / price) * 100).round();
  }

  Book copyWith({
    String? title,
    String? author,
    String? authorId,
    String? genre,
    String? description,
    String? coverImageUrl,
    double? price,
    double? salePrice,
    bool? isOnSale,
    double? rating,
    int? reviewCount,
    int? ratingSum,
    int? stockQuantity,
    bool? isBestseller,
    bool? isNewArrival,
    DateTime? publishedDate,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Book(
      id: id,
      title: title ?? this.title,
      author: author ?? this.author,
      authorId: authorId ?? this.authorId,
      genre: genre ?? this.genre,
      description: description ?? this.description,
      coverImageUrl: coverImageUrl ?? this.coverImageUrl,
      price: price ?? this.price,
      salePrice: salePrice ?? this.salePrice,
      isOnSale: isOnSale ?? this.isOnSale,
      rating: rating ?? this.rating,
      reviewCount: reviewCount ?? this.reviewCount,
      ratingSum: ratingSum ?? this.ratingSum,
      stockQuantity: stockQuantity ?? this.stockQuantity,
      isBestseller: isBestseller ?? this.isBestseller,
      isNewArrival: isNewArrival ?? this.isNewArrival,
      publishedDate: publishedDate ?? this.publishedDate,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory Book.fromMap(String id, Map<String, dynamic> map) {
    return Book(
      id: id,
      title: map['title'] as String? ?? '',
      author: map['author'] as String? ?? '',
      authorId: map['authorId'] as String? ?? '',
      genre: map['genre'] as String? ?? '',
      description: map['description'] as String? ?? '',
      coverImageUrl: map['coverImageUrl'] as String? ?? '',
      price: (map['price'] as num?)?.toDouble() ?? 0,
      salePrice: (map['salePrice'] as num?)?.toDouble(),
      isOnSale: map['isOnSale'] as bool? ?? false,
      rating: (map['rating'] as num?)?.toDouble() ?? 0,
      reviewCount: (map['reviewCount'] as num?)?.toInt() ?? 0,
      ratingSum: (map['ratingSum'] as num?)?.toInt() ?? 0,
      stockQuantity: (map['stockQuantity'] as num?)?.toInt() ?? 0,
      isBestseller: map['isBestseller'] as bool? ?? false,
      isNewArrival: map['isNewArrival'] as bool? ?? false,
      publishedDate: (map['publishedDate'] as dynamic)?.toDate(),
      createdAt: (map['createdAt'] as dynamic)?.toDate(),
      updatedAt: (map['updatedAt'] as dynamic)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'author': author,
      'authorId': authorId,
      'genre': genre,
      'description': description,
      'coverImageUrl': coverImageUrl,
      'price': price,
      'salePrice': salePrice,
      'isOnSale': isOnSale,
      'rating': rating,
      'reviewCount': reviewCount,
      'ratingSum': ratingSum,
      'stockQuantity': stockQuantity,
      'isBestseller': isBestseller,
      'isNewArrival': isNewArrival,
      'publishedDate': publishedDate ?? DateTime.now(),
      'createdAt': createdAt ?? DateTime.now(),
      'updatedAt': updatedAt ?? DateTime.now(),
    };
  }

  bool get inStock => stockQuantity > 0;
}