import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../config/constants.dart';
import '../../models/author.dart';
import '../../services/cloudinary_service.dart';
import '../../services/firestore_service.dart';
import '../../utils/cloudinary_optimizer.dart';
import '../../utils/error_mapper.dart';
import '../admin/admin_guard.dart';

/// Admin screen for managing authors: list, add, edit, delete.
class ManageAuthorsScreen extends StatelessWidget {
  const ManageAuthorsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AdminGuard(
      child: Scaffold(
        appBar: AppBar(
          title: const Text(AppStrings.manageAuthors),
          centerTitle: false,
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => Navigator.of(context).pushNamed(AppRoutes.addAuthor),
          icon: const Icon(Icons.add),
          label: const Text(AppStrings.addAuthor),
        ),
        body: StreamBuilder<List<Author>>(
          stream: context.read<FirestoreService>().streamAllAuthors(),
          builder: (context, snap) {
            if (snap.hasError) {
              return Center(child: Text('Error: ${snap.error}'));
            }
            final authors = snap.data ?? const [];
            if (snap.connectionState == ConnectionState.waiting &&
                authors.isEmpty) {
              return const Center(child: CircularProgressIndicator());
            }
            if (authors.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.people_outline,
                        size: 56,
                        color: Theme.of(context)
                            .colorScheme
                            .onSurfaceVariant
                            .withValues(alpha: 0.5),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        AppStrings.noAuthors,
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                      ),
                    ],
                  ),
                ),
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
              itemCount: authors.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, i) =>
                  _AuthorTile(author: authors[i]),
            );
          },
        ),
      ),
    );
  }
}

class _AuthorTile extends StatelessWidget {
  const _AuthorTile({required this.author});

  final Author author;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final hasImage =
        author.imageUrl.isNotEmpty && author.imageUrl.startsWith('https://');
    final optimizedImageUrl = hasImage
        ? CloudinaryOptimizer.sized(author.imageUrl, 100)
        : '';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.6)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Author avatar
          CircleAvatar(
            radius: 26,
            backgroundColor: AppColors.primary.withValues(alpha: 0.1),
            backgroundImage: hasImage
                ? CachedNetworkImageProvider(optimizedImageUrl)
                : null,
            child: hasImage
                ? null
                : Text(
                    author.initials,
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
          ),
          const SizedBox(width: 12),

          // Author Details (Title, Bio, Badges)
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  author.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                if (author.bio.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    author.bio,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: cs.onSurfaceVariant,
                      fontSize: 12,
                    ),
                  ),
                ],
                const SizedBox(height: 5),
                // Responsive status badges (Wrap prevents horizontal overflow)
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    if (author.isPopular)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.accent.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.star_rounded,
                                size: 12, color: AppColors.accent),
                            const SizedBox(width: 3),
                            Text(
                              'Popular',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: AppColors.accent,
                                fontWeight: FontWeight.w700,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (hasImage)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.success.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.check_circle_outline,
                                size: 12, color: AppColors.success),
                            const SizedBox(width: 3),
                            Text(
                              'Image set',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: AppColors.success,
                                fontWeight: FontWeight.w600,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          // Actions - responsive: use Flexible to prevent overflow
          Flexible(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Flexible(
                  child: _ActionBtn(
                    icon: Icons.edit_outlined,
                    label: 'Edit',
                    color: AppColors.statusConfirmed,
                    onTap: () => Navigator.of(context).pushNamed(
                      AppRoutes.addAuthor,
                      arguments: author,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: _ActionBtn(
                    icon: Icons.delete_outline,
                    label: 'Delete',
                    color: AppColors.error,
                    onTap: () => _confirmDelete(context),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final fs = context.read<FirestoreService>();

    final bookCount = await fs.countBooksByAuthorId(author.id);
    if (bookCount > 0 && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppStrings.authorHasBooks),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    if (!context.mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete author?'),
        content: Text(
          '"${author.name}" will be permanently removed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text(AppStrings.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(AppStrings.delete),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      try {
        await fs.deleteAuthor(author.id);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('"${author.name}" deleted.')),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(ErrorMapper.message(e))),
          );
        }
      }
    }
  }
}

/// Add / Edit author screen.
class AddEditAuthorScreen extends StatefulWidget {
  const AddEditAuthorScreen({super.key, this.existing});

  final Author? existing;

  @override
  State<AddEditAuthorScreen> createState() => _AddEditAuthorScreenState();
}

class _AddEditAuthorScreenState extends State<AddEditAuthorScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _bioCtrl;
  File? _imageFile;
  String _existingImageUrl = '';
  bool _isPopular = false;
  bool _uploading = false;
  String _uploadStatus = '';

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.existing?.name ?? '');
    _bioCtrl = TextEditingController(text: widget.existing?.bio ?? '');
    _existingImageUrl = widget.existing?.imageUrl ?? '';
    _isPopular = widget.existing?.isPopular ?? false;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _bioCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 85,
    );
    if (picked != null) {
      setState(() => _imageFile = File(picked.path));
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _uploading = true;
      _uploadStatus = '';
    });
    final fs = context.read<FirestoreService>();
    final cloudinary = context.read<CloudinaryService>();
    try {
      String imageUrl = _existingImageUrl;
      if (_imageFile != null) {
        setState(() => _uploadStatus = 'Compressing image\u2026');
        final compressed = await cloudinary.ensureCompressed(_imageFile!);
        setState(() => _uploadStatus = 'Uploading image\u2026');
        imageUrl = await cloudinary.uploadImage(compressed);
      }

      final name = _nameCtrl.text.trim();
      final now = DateTime.now();

      if (_isEdit) {
        await fs.updateAuthor(widget.existing!.id, {
          'name': name,
          'bio': _bioCtrl.text.trim(),
          'imageUrl': imageUrl,
          'isPopular': _isPopular,
        });
      } else {
        final id = fs.newAuthorId();
        final author = Author(
          id: id,
          name: name,
          bio: _bioCtrl.text.trim(),
          imageUrl: imageUrl,
          isPopular: _isPopular,
          createdAt: now,
        );
        await fs.createAuthor(author);
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isEdit ? 'Author updated.' : 'Author created.'),
        ),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(ErrorMapper.message(e))));
    } finally {
      if (mounted) {
        setState(() {
          _uploading = false;
          _uploadStatus = '';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AdminGuard(
      child: Scaffold(
        appBar: AppBar(
          title: Text(_isEdit ? AppStrings.editAuthor : AppStrings.addAuthor),
        ),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              // Image picker
              Center(
                child: GestureDetector(
                  onTap: _uploading ? null : _pickImage,
                  child: Stack(
                    children: [
                      Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceContainerHighest,
                          shape: BoxShape.circle,
                          border: Border.all(color: theme.dividerColor),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: _imageFile != null
                            ? Image.file(_imageFile!, fit: BoxFit.cover)
                            : _existingImageUrl.isNotEmpty
                                ? CachedNetworkImage(
                                    imageUrl: CloudinaryOptimizer.sized(
                                        _existingImageUrl, 240),
                                    fit: BoxFit.cover,
                                    placeholder: (_, _) => const Center(
                                      child: SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      ),
                                    ),
                                    errorWidget: (_, _, _) => Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.person_outline,
                                          size: 36,
                                          color: theme
                                              .colorScheme.onSurfaceVariant,
                                        ),
                                        const SizedBox(height: 4),
                                        const Text(
                                          'Tap to upload',
                                          style: TextStyle(fontSize: 11),
                                        ),
                                      ],
                                    ),
                                  )
                                : Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.add_photo_alternate_outlined,
                                        size: 36,
                                        color:
                                            theme.colorScheme.onSurfaceVariant,
                                      ),
                                      const SizedBox(height: 4),
                                      const Text(
                                        'Tap to upload',
                                        style: TextStyle(fontSize: 11),
                                      ),
                                    ],
                                  ),
                      ),
                      if (_imageFile != null || _existingImageUrl.isNotEmpty)
                        Positioned(
                          top: 4,
                          right: 4,
                          child: GestureDetector(
                            onTap: () => setState(() {
                              _imageFile = null;
                              _existingImageUrl = '';
                            }),
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: const BoxDecoration(
                                color: Colors.black54,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.close,
                                size: 14,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              TextFormField(
                controller: _nameCtrl,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return 'Author name is required.';
                  }
                  return null;
                },
                decoration: const InputDecoration(
                  labelText: AppStrings.authorName,
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _bioCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: AppStrings.authorBio,
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 12),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(AppStrings.markAsPopular),
                subtitle: Text(
                  'Show this author in the Popular Authors section on the home screen.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                value: _isPopular,
                onChanged: (v) => setState(() => _isPopular = v),
              ),
              const SizedBox(height: 24),
              // Upload status
              if (_uploadStatus.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _uploadStatus,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: _uploading ? null : _submit,
                  child: _uploading
                      ? Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              _uploadStatus.isNotEmpty
                                  ? _uploadStatus
                                  : 'Please wait\u2026',
                              style: const TextStyle(color: Colors.white),
                            ),
                          ],
                        )
                      : Text(_isEdit ? AppStrings.update : 'Create'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActionBtn extends StatelessWidget {
  const _ActionBtn({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: color),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
