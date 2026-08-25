import 'package:flutter/material.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:provider/provider.dart';

import '../../config/constants.dart';
import '../../models/review.dart';
import '../../providers/auth_provider.dart';
import '../../services/firestore_service.dart';
import '../../utils/error_mapper.dart';
import '../../utils/validators.dart';

/// Write / edit a review for a book (one review per user per book).
class AddReviewScreen extends StatefulWidget {
  const AddReviewScreen({
    super.key,
    required this.bookId,
    this.existing,
  });

  final String bookId;
  final Review? existing;

  @override
  State<AddReviewScreen> createState() => _AddReviewScreenState();
}

class _AddReviewScreenState extends State<AddReviewScreen> {
  final _formKey = GlobalKey<FormState>();
  final _textController = TextEditingController();
  double _rating = 5;
  bool _submitting = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    if (existing != null) {
      _rating = existing.rating.toDouble();
      _textController.text = existing.reviewText;
    }
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final fs = context.read<FirestoreService>();
    final uid = auth.firebaseUser?.uid;
    if (uid == null) {
      Navigator.of(context).pushNamed(AppRoutes.login);
      return;
    }
    setState(() => _submitting = true);
    try {
      if (_isEdit) {
        final updated = widget.existing!.copyWith(
          rating: _rating.toInt(),
          reviewText: _textController.text.trim(),
          updatedAt: DateTime.now(),
        );
        await fs.updateReview(updated);
      } else {
        final review = Review(
          id: Review.docId(widget.bookId, uid),
          bookId: widget.bookId,
          userId: uid,
          userName: auth.user?.name ??
              auth.firebaseUser?.displayName ??
              'Book Lover',
          userPhotoURL: auth.user?.photoURL ?? '',
          rating: _rating.toInt(),
          reviewText: _textController.text.trim(),
          createdAt: DateTime.now(),
        );
        await fs.addReview(review);
      }
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isEdit
              ? 'Your review has been updated.'
              : 'Thank you! Your review has been posted.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(ErrorMapper.message(e))));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? AppStrings.editReview : AppStrings.writeReview),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Column(
                  children: [
                    Text(
                      'Rate this book',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 12),
                    RatingBar.builder(
                      initialRating: _rating,
                      minRating: 1,
                      direction: Axis.horizontal,
                      allowHalfRating: false,
                      itemCount: 5,
                      itemSize: 40,
                      glowColor: Colors.amber.withValues(alpha: 0.4),
                      itemBuilder: (context, _) => const Icon(
                        Icons.star,
                        color: Colors.amber,
                      ),
                      onRatingUpdate: (v) => setState(() => _rating = v),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${_rating.toInt()} / 5',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              TextFormField(
                controller: _textController,
                maxLines: 6,
                maxLength: 500,
                validator: Validators.reviewText,
                decoration: const InputDecoration(
                  labelText: 'Your review',
                  hintText: 'Share your thoughts about this book...',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _submitting ? null : _submit,
                child: _submitting
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        _isEdit ? AppStrings.update : 'Submit Review',
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
