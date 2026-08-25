import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/constants.dart';
import '../models/review.dart';
import '../providers/auth_provider.dart';
import '../services/firestore_service.dart';
import '../utils/formatters.dart';
import 'rating_stars.dart';

/// Single review row: avatar, name, date, stars, text, like + owner actions.
class ReviewCard extends StatelessWidget {
  const ReviewCard({
    super.key,
    required this.review,
    this.onEdit,
  });

  final Review review;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final uid = context.select<AuthProvider, String?>(
      (a) => a.firebaseUser?.uid,
    );
    final isMine = uid == review.userId;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _Avatar(review: review),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      review.userName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        RatingStars(rating: review.rating.toDouble(), size: 13),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            Formatters.relativeTime(
                              review.createdAt ?? DateTime.now(),
                            ),
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                        if (review.updatedAt != null) ...[
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              '(Edited)',
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              if (isMine) ...[
                const Icon(Icons.verified, size: 18, color: AppColors.success),
                const SizedBox(width: 4),
                _OwnerActions(review: review, onEdit: onEdit),
              ],
            ],
          ),
          const SizedBox(height: 10),
          Text(
            review.reviewText,
            style: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
          ),
          const SizedBox(height: 10),
          _LikeButton(review: review),
        ],
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.review});

  final Review review;

  @override
  Widget build(BuildContext context) {
    if (review.userPhotoURL.isEmpty) {
      return CircleAvatar(
        radius: 18,
        backgroundColor: AppColors.primary.withValues(alpha: 0.15),
        child: Text(
          Formatters.initialOf(review.userName),
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
      );
    }
    return CircleAvatar(
      radius: 18,
      backgroundImage: CachedNetworkImageProvider(review.userPhotoURL),
    );
  }
}

/// Edit / delete menu for the review owner.
class _OwnerActions extends StatelessWidget {
  const _OwnerActions({required this.review, this.onEdit});

  final Review review;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return PopupMenuButton<String>(
      icon: Icon(
        Icons.more_vert,
        size: 20,
        color: theme.colorScheme.onSurfaceVariant,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      onSelected: (value) async {
        if (value == 'edit') {
          onEdit?.call();
        } else if (value == 'delete') {
          await _confirmDelete(context);
        }
      },
      itemBuilder: (_) => [
        const PopupMenuItem(
          value: 'edit',
          child: Row(
            children: [
              Icon(Icons.edit_outlined, size: 18),
              SizedBox(width: 10),
              Text('Edit'),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'delete',
          child: Row(
            children: [
              Icon(Icons.delete_outline, size: 18, color: AppColors.error),
              const SizedBox(width: 10),
              Text('Delete', style: TextStyle(color: AppColors.error)),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Review?'),
        content: const Text('Are you sure you want to delete your review?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text(AppStrings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text(AppStrings.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await context.read<FirestoreService>().deleteReview(
            review.id,
            review.bookId,
          );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Review deleted.')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    }
  }
}

class _LikeButton extends StatelessWidget {
  const _LikeButton({required this.review});

  final Review review;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Consumer<AuthProvider>(
      builder: (context, auth, _) {
        final liked = review.isLikedBy(auth.firebaseUser?.uid ?? '');
        return InkWell(
          onTap: auth.isLoggedIn
              ? () async {
                  final fs = context.read<FirestoreService>();
                  try {
                    await fs.toggleReviewLike(
                        review.id, auth.firebaseUser!.uid);
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(e.toString())),
                      );
                    }
                  }
                }
              : () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Sign in to like reviews.')),
                  );
                },
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: liked
                  ? AppColors.error.withValues(alpha: 0.1)
                  : theme.colorScheme.surfaceContainerHighest
                      .withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  liked ? Icons.thumb_up : Icons.thumb_up_outlined,
                  size: 16,
                  color: liked
                      ? AppColors.error
                      : theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 5),
                Text(
                  '${review.likes}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: liked
                        ? AppColors.error
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
