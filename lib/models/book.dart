/// Book model, mirrors the `books/{bookId}` Firestore document.
class Book {
  final String id;
  final String title;
  final String author;
  final String genre;
  final String description;
  final String coverImageUrl;
  final double price;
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
    required this.genre,
    required this.description,
    required this.coverImageUrl,
    required this.price,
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

  Book copyWith({
    String? title,
    String? author,
    String? genre,
    String? description,
    String? coverImageUrl,
    double? price,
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
      genre: genre ?? this.genre,
      description: description ?? this.description,
      coverImageUrl: coverImageUrl ?? this.coverImageUrl,
      price: price ?? this.price,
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
      genre: map['genre'] as String? ?? '',
      description: map['description'] as String? ?? '',
      coverImageUrl: map['coverImageUrl'] as String? ?? '',
      price: (map['price'] as num?)?.toDouble() ?? 0,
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
      'genre': genre,
      'description': description,
      'coverImageUrl': coverImageUrl,
      'price': price,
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