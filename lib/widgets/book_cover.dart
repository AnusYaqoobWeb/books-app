import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../config/constants.dart';
import '../models/book.dart';

/// Renders a book cover with a Hero animation, placeholder and error state.
class BookCover extends StatelessWidget {
  const BookCover({
    super.key,
    required this.book,
    this.width,
    this.height,
    this.hero = false,
    this.borderRadius = 10,
  });

  final Book book;
  final double? width;
  final double? height;
  final bool hero;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    // TRACE STEP 5: the exact coverImageUrl handed to the image widget.
    debugPrint('[BookCover] displaying coverImageUrl: ${book.coverImageUrl}');
    final isValidUrl = book.coverImageUrl.startsWith('https://');
    final image = !isValidUrl
        ? _placeholder()
        : ClipRRect(
            borderRadius: BorderRadius.circular(borderRadius),
            child: CachedNetworkImage(
              imageUrl: book.coverImageUrl,
              width: width,
              height: height,
              fit: BoxFit.cover,
              placeholder: (_, _) => _placeholder(),
              errorWidget: (_, _, _) => _placeholder(),
            ),
          );

    if (!hero) return image;
    return Hero(tag: 'book-cover-${book.id}', child: image);
  }

  Widget _placeholder() {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.primary.withValues(alpha: 0.85),
            AppColors.primaryDark,
          ],
        ),
      ),
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.auto_stories, color: Colors.white70, size: 32),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              book.title,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}