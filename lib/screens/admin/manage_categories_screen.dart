import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../config/constants.dart';
import '../../providers/auth_provider.dart' as app_auth;
import '../../services/cloudinary_service.dart';
import '../../services/firestore_service.dart';
import '../../utils/error_mapper.dart';
import '../../utils/icon_map.dart';
import 'admin_guard.dart';

/// Admin screen for managing categories: list, add, edit, delete
/// with Cloudinary image upload.
class ManageCategoriesScreen extends StatelessWidget {
  const ManageCategoriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AdminGuard(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Manage Categories'),
          centerTitle: false,
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _openAddSheet(context),
          icon: const Icon(Icons.add),
          label: const Text('Add Category'),
        ),
        body: StreamBuilder<List<Category>>(
          stream: context.read<FirestoreService>().streamCategories(),
          builder: (context, snap) {
            if (snap.hasError) {
              return Center(child: Text('Error: ${snap.error}'));
            }
            final categories = snap.data ?? const [];
            if (snap.connectionState == ConnectionState.waiting &&
                categories.isEmpty) {
              return const Center(child: CircularProgressIndicator());
            }
            if (categories.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.category_outlined,
                        size: 56,
                        color: Theme.of(context)
                            .colorScheme
                            .onSurfaceVariant
                            .withValues(alpha: 0.5),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No categories yet',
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
              itemCount: categories.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, i) =>
                  _CategoryTile(category: categories[i]),
            );
          },
        ),
      ),
    );
  }

  void _openAddSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => const _CategoryEditSheet(),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({required this.category});

  final Category category;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final iconData = IconMap.forName(category.iconName);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.dividerColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Category image or icon fallback
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: AppColors.primary.withValues(alpha: 0.08),
            ),
            clipBehavior: Clip.antiAlias,
            child: category.imageUrl.isNotEmpty
                ? CachedNetworkImage(
                    imageUrl: category.imageUrl,
                    fit: BoxFit.cover,
                    placeholder: (_, _) => Icon(
                      iconData,
                      size: 24,
                      color: AppColors.primary,
                    ),
                    errorWidget: (_, _, _) => Icon(
                      iconData,
                      size: 24,
                      color: AppColors.primary,
                    ),
                  )
                : Icon(iconData, size: 24, color: AppColors.primary),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  category.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${category.bookCount} book${category.bookCount == 1 ? '' : 's'}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: cs.onSurfaceVariant,
                  ),
                ),
                if (category.imageUrl.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Icon(Icons.check_circle, size: 12, color: AppColors.success),
                      const SizedBox(width: 4),
                      Text(
                        'Image set',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.success,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          // Edit button
          _ActionBtn(
            icon: Icons.edit_outlined,
            label: 'Edit',
            color: AppColors.statusConfirmed,
            onTap: () => _openEditSheet(context, category),
          ),
          const SizedBox(width: 6),
          // Delete button
          _ActionBtn(
            icon: Icons.delete_outline,
            label: 'Delete',
            color: AppColors.error,
            onTap: () => _confirmDelete(context, category),
          ),
        ],
      ),
    );
  }

  void _openEditSheet(BuildContext context, Category category) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _CategoryEditSheet(existing: category),
    );
  }

  Future<void> _confirmDelete(BuildContext context, Category category) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete category?'),
        content: Text(
          '"${category.name}" will be permanently removed. '
          'Books in this genre will not be deleted.',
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
        await context.read<FirestoreService>().deleteCategory(category.id);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('"${category.name}" deleted.')),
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

/// Bottom sheet for creating or editing a category with Cloudinary image upload.
class _CategoryEditSheet extends StatefulWidget {
  const _CategoryEditSheet({this.existing});

  final Category? existing;

  @override
  State<_CategoryEditSheet> createState() => _CategoryEditSheetState();
}

class _CategoryEditSheetState extends State<_CategoryEditSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _iconCtrl;
  File? _imageFile;
  String _existingImageUrl = '';
  bool _uploading = false;
  String _uploadStatus = '';

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.existing?.name ?? '');
    _iconCtrl = TextEditingController(text: widget.existing?.iconName ?? 'menu_book');
    _existingImageUrl = widget.existing?.imageUrl ?? '';
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _iconCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 800,
      maxHeight: 800,
      imageQuality: 80,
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
    debugPrint('[CategoryEdit] SUBMIT START — isEdit=$_isEdit');
    try {

      String imageUrl = _existingImageUrl;
      if (_imageFile != null) {
        setState(() => _uploadStatus = 'Compressing image\u2026');
        final compressed = await cloudinary.ensureCompressed(_imageFile!);
        setState(() => _uploadStatus = 'Uploading image\u2026');
        imageUrl = await cloudinary.uploadImage(compressed);
      }

      final name = _nameCtrl.text.trim();
      final iconName = _iconCtrl.text.trim().isNotEmpty
          ? _iconCtrl.text.trim()
          : 'menu_book';

      // Log auth state before write attempt
      final currentUser = FirebaseAuth.instance.currentUser;
      debugPrint('[CategoryEdit] Auth state before write:');
      debugPrint('  Firebase user: ${currentUser?.uid ?? "NONE"}');
      debugPrint('  Email: ${currentUser?.email ?? "N/A"}');
      debugPrint('  Is admin (provider): ${context.read<app_auth.AuthProvider>().isAdmin}');
      debugPrint('  Profile loaded: ${context.read<app_auth.AuthProvider>().profileLoaded}');

      // Duplicate-name check (skip when editing the same category).
      final duplicate = await fs.categoryNameExists(
        name,
        excludeId: _isEdit ? widget.existing!.id : null,
      );
      if (duplicate) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('A category with this name already exists.'),
          ),
        );
        return;
      }

      if (_isEdit) {
        debugPrint('[CategoryEdit] FIRESTORE UPDATE START → ${widget.existing!.id}');
        await fs.updateCategory(widget.existing!.id, {
          'name': name,
          'iconName': iconName,
          'imageUrl': imageUrl,
        });
        debugPrint('[CategoryEdit] FIRESTORE UPDATE SUCCESS → ${widget.existing!.id}');
      } else {
        final id = fs.newCategoryId();
        debugPrint('[CategoryEdit] FIRESTORE CREATE START → id=$id');
        final category = Category(
          id: id,
          name: name,
          iconName: iconName,
          imageUrl: imageUrl,
        );
        await fs.createCategory(category);
        debugPrint('[CategoryEdit] FIRESTORE CREATE SUCCESS → id=$id');
      }

      if (!mounted) return;
      debugPrint('[CategoryEdit] SUBMIT COMPLETE — showing success snackbar');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isEdit ? 'Category updated.' : 'Category created.'),
        ),
      );
      Navigator.of(context).pop();
    } catch (e, st) {
      debugPrint('[CategoryEdit] SUBMIT FAILED');
      debugPrint('[CategoryEdit] ERROR: $e');
      debugPrint('[CategoryEdit] STACK: $st');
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
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Drag handle
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Center(
                child: Text(
                  _isEdit ? 'Edit Category' : 'Add Category',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Image preview + upload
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
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: theme.dividerColor),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: _imageFile != null
                            ? Image.file(_imageFile!, fit: BoxFit.cover)
                            : _existingImageUrl.isNotEmpty
                                ? CachedNetworkImage(
                                    imageUrl: _existingImageUrl,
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
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.image_outlined,
                                          size: 36,
                                          color: theme.colorScheme.onSurfaceVariant,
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
                                        color: theme.colorScheme.onSurfaceVariant,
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
              const SizedBox(height: 20),

              // Name field
              TextFormField(
                controller: _nameCtrl,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Name is required.';
                  return null;
                },
                decoration: const InputDecoration(labelText: 'Category Name'),
              ),
              const SizedBox(height: 12),

              // Icon name field
              TextFormField(
                controller: _iconCtrl,
                decoration: const InputDecoration(
                  labelText: 'Icon Name',
                  hintText: 'e.g. menu_book, rocket_launch, favorite',
                  helperText: 'Material icon name. Leave default if unsure.',
                ),
              ),
              const SizedBox(height: 20),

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

              // Buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed:
                          _uploading ? null : () => Navigator.of(context).pop(),
                      child: const Text(AppStrings.cancel),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _uploading ? null : _submit,
                      child: _uploading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(_isEdit ? AppStrings.update : 'Create'),
                    ),
                  ),
                ],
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
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
