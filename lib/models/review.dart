/// A book review, mirrors the `reviews/{reviewId}` Firestore document.
/// Document id is `${bookId}_${userId}` (one review per user per book).
class Review {
  final String id;
  final String bookId;
  final String userId;
  final String userName;
  final String userPhotoURL;
  final int rating; // 1-5
  final String reviewText;
  final int likes;
  final List<String> likedBy;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const Review({
    required this.id,
    required this.bookId,
    required this.userId,
    required this.userName,
    this.userPhotoURL = '',
    required this.rating,
    required this.reviewText,
    this.likes = 0,
    this.likedBy = const [],
    this.createdAt,
    this.updatedAt,
  });

  Review copyWith({
    int? rating,
    String? reviewText,
    int? likes,
    List<String>? likedBy,
    DateTime? updatedAt,
  }) {
    return Review(
      id: id,
      bookId: bookId,
      userId: userId,
      userName: userName,
      userPhotoURL: userPhotoURL,
      rating: rating ?? this.rating,
      reviewText: reviewText ?? this.reviewText,
      likes: likes ?? this.likes,
      likedBy: likedBy ?? this.likedBy,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Returns a copy with updated display profile (name / photo) only.
  /// Used to show the user's current profile instead of the stale snapshot.
  Review copyWithProfile({required String userName, required String userPhotoURL}) {
    return Review(
      id: id,
      bookId: bookId,
      userId: userId,
      userName: userName,
      userPhotoURL: userPhotoURL,
      rating: rating,
      reviewText: reviewText,
      likes: likes,
      likedBy: likedBy,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  factory Review.fromMap(String id, Map<String, dynamic> map) {
    return Review(
      id: id,
      bookId: map['bookId'] as String? ?? '',
      userId: map['userId'] as String? ?? '',
      userName: map['userName'] as String? ?? '',
      userPhotoURL: map['userPhotoURL'] as String? ?? '',
      rating: (map['rating'] as num?)?.toInt() ?? 5,
      reviewText: map['reviewText'] as String? ?? '',
      likes: (map['likes'] as num?)?.toInt() ?? 0,
      likedBy: ((map['likedBy'] as List?) ?? const [])
          .map((e) => e.toString())
          .toList(),
      createdAt: (map['createdAt'] as dynamic)?.toDate(),
      updatedAt: (map['updatedAt'] as dynamic)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'bookId': bookId,
      'userId': userId,
      'userName': userName,
      'userPhotoURL': userPhotoURL,
      'rating': rating,
      'reviewText': reviewText,
      'likes': likes,
      'likedBy': likedBy,
      'createdAt': createdAt ?? DateTime.now(),
      'updatedAt': updatedAt ?? DateTime.now(),
    };
  }

  bool isLikedBy(String uid) => likedBy.contains(uid);

  static String docId(String bookId, String userId) => '${bookId}_$userId';
}

/// Returns the star rating distribution for a list of [Review]s.
/// Map: star-count -> number of reviews.
Map<int, int> ratingDistribution(List<Review> reviews) {
  final dist = {1: 0, 2: 0, 3: 0, 4: 0, 5: 0};
  for (final r in reviews) {
    dist[r.rating.clamp(1, 5)] = (dist[r.rating.clamp(1, 5)] ?? 0) + 1;
  }
  return dist;
}

/// Recomputes the average rating + review count for a book.
({double avg, int count}) bookRatingFrom(List<Review> reviews) {
  if (reviews.isEmpty) return (avg: 0, count: 0);
  final sum = reviews.fold<int>(0, (acc, r) => acc + r.rating);
  return (avg: sum / reviews.length, count: reviews.length);
}