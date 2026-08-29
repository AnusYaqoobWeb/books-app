/// Author model, mirrors the `authors/{authorId}` Firestore document.
class Author {
  final String id;
  final String name;
  final String imageUrl;
  final String bio;
  final bool isPopular;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const Author({
    required this.id,
    required this.name,
    this.imageUrl = '',
    this.bio = '',
    this.isPopular = false,
    this.createdAt,
    this.updatedAt,
  });

  /// Returns the author's initials (up to 2 characters) for avatar fallback.
  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts[0][0].toUpperCase();
    return '${parts[0][0]}${parts.last[0]}'.toUpperCase();
  }

  Author copyWith({
    String? name,
    String? imageUrl,
    String? bio,
    bool? isPopular,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Author(
      id: id,
      name: name ?? this.name,
      imageUrl: imageUrl ?? this.imageUrl,
      bio: bio ?? this.bio,
      isPopular: isPopular ?? this.isPopular,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory Author.fromMap(String id, Map<String, dynamic> map) {
    return Author(
      id: id,
      name: map['name'] as String? ?? '',
      imageUrl: map['imageUrl'] as String? ?? '',
      bio: map['bio'] as String? ?? '',
      isPopular: map['isPopular'] as bool? ?? false,
      createdAt: (map['createdAt'] as dynamic)?.toDate(),
      updatedAt: (map['updatedAt'] as dynamic)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'imageUrl': imageUrl,
      'bio': bio,
      'isPopular': isPopular,
      'createdAt': createdAt ?? DateTime.now(),
      'updatedAt': updatedAt ?? DateTime.now(),
    };
  }
}
