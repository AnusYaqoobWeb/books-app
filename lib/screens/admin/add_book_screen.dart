import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../config/constants.dart';
import '../../models/author.dart';
import '../../models/book.dart';
import '../../providers/book_provider.dart';
import '../../services/cloudinary_service.dart';
import '../../services/firestore_service.dart';
import '../../utils/error_mapper.dart';
import '../../utils/validators.dart';
import 'admin_guard.dart';

/// Add / edit a book: all fields + cover image upload to Storage.
class AddBookScreen extends StatefulWidget {
  const AddBookScreen({super.key, this.existing});

  final Book? existing;

  @override
  State<AddBookScreen> createState() => _AddBookScreenState();
}

class _AddBookScreenState extends State<AddBookScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.existing?.title ?? '');
  late final _author = TextEditingController(text: widget.existing?.author ?? '');
  late final _description =
      TextEditingController(text: widget.existing?.description ?? '');
  late final _price = TextEditingController(
    text: widget.existing == null ? '' : widget.existing!.price.toStringAsFixed(0),
  );
  late final _salePrice = TextEditingController(
    text: widget.existing?.salePrice == null
        ? ''
        : widget.existing!.salePrice!.toStringAsFixed(0),
  );
  late final _stock = TextEditingController(
    text: widget.existing == null ? '10' : '${widget.existing!.stockQuantity}',
  );
  late final _publishedDate = TextEditingController(
    text: widget.existing?.publishedDate == null
        ? ''
        : '${widget.existing!.publishedDate!.year}-'
            '${widget.existing!.publishedDate!.month.toString().padLeft(2, '0')}-'
            '${widget.existing!.publishedDate!.day.toString().padLeft(2, '0')}',
  );

  String? _selectedGenre;
  String? _selectedAuthorId;
  File? _coverFile;
  String _existingCoverUrl = '';
  bool _bestseller = false;
  bool _newArrival = false;
  bool _isOnSale = false;
  bool _uploading = false;
  String _uploadStatus = '';

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    if (existing != null) {
      _bestseller = existing.isBestseller;
      _newArrival = existing.isNewArrival;
      _isOnSale = existing.isOnSale;
      _existingCoverUrl = existing.coverImageUrl;
      _selectedGenre = existing.genre.isNotEmpty ? existing.genre : null;
      _selectedAuthorId =
          existing.authorId.isNotEmpty ? existing.authorId : null;
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _author.dispose();
    _description.dispose();
    _price.dispose();
    _salePrice.dispose();
    _stock.dispose();
    _publishedDate.dispose();
    super.dispose();
  }

  Future<void> _pickCover() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      maxHeight: 1536,
      imageQuality: 85,
    );
    if (picked != null) {
      setState(() => _coverFile = File(picked.path));
    }
  }

  void _showAuthorSelector() {
    final fs = context.read<FirestoreService>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _AuthorSelectorSheet(
        stream: fs.streamAllAuthors(),
        selectedAuthorId: _selectedAuthorId,
        onSelect: (authorId, authorName) {
          setState(() {
            _selectedAuthorId = authorId;
            _author.text = authorName;
          });
          Navigator.of(context).pop();
        },
      ),
    );
  }

  void _showCategorySelector() {
    final fs = context.read<FirestoreService>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _CategorySelectorSheet(
        stream: fs.streamCategories(),
        selectedGenre: _selectedGenre,
        existingGenre: widget.existing?.genre,
        onSelect: (genre) {
          setState(() => _selectedGenre = genre);
          Navigator.of(context).pop();
        },
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedGenre == null || _selectedGenre!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a genre.')),
      );
      return;
    }
    setState(() {
      _uploading = true;
      _uploadStatus = '';
    });
    try {
      final fs = context.read<FirestoreService>();
      final cloudinary = context.read<CloudinaryService>();
      final provider = context.read<BookProvider>();
      String coverUrl = _existingCoverUrl;
      if (_coverFile != null) {
        setState(() => _uploadStatus = 'Compressing image\u2026');
        final compressed = await cloudinary.ensureCompressed(_coverFile!);
        setState(() => _uploadStatus = 'Uploading cover\u2026');
        coverUrl = await cloudinary.uploadImage(compressed);
      }
      final now = DateTime.now();
      final book = Book(
        id: widget.existing?.id ?? fs.newBookId(),
        title: _title.text.trim(),
        author: _author.text.trim(),
        authorId: _selectedAuthorId ?? '',
        genre: _selectedGenre ?? '',
        description: _description.text.trim(),
        coverImageUrl: coverUrl,
        price: double.parse(_price.text.trim()),
        salePrice: _isOnSale ? double.tryParse(_salePrice.text.trim()) : null,
        isOnSale: _isOnSale,
        stockQuantity: int.tryParse(_stock.text.trim()) ?? 0,
        isBestseller: _bestseller,
        isNewArrival: _newArrival,
        publishedDate: _parseDate(_publishedDate.text),
        createdAt: widget.existing?.createdAt ?? now,
        updatedAt: _isEdit ? now : null,
      );
      if (_isEdit) {
        await fs.updateBook(book.id, book.toMap());
      } else {
        await fs.createBook(book);
      }
      await provider.loadAdminPage(refresh: true);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isEdit ? 'Book updated.' : 'Book published.'),
        ),
      );
      Navigator.of(context).pop();
    } catch (e, st) {
      debugPrint('[AddBook] ERROR: $e');
      debugPrint('[AddBook] STACK: $st');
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

  DateTime? _parseDate(String value) {
    final parts = value.trim().split('-');
    if (parts.length != 3) return null;
    final y = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final d = int.tryParse(parts[2]);
    if (y == null || m == null || d == null) return null;
    return DateTime(y, m, d);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AdminGuard(
      child: Scaffold(
        appBar: AppBar(
          title: Text(_isEdit ? 'Edit Book' : 'Add Book'),
        ),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              // Cover picker
              Center(
                child: GestureDetector(
                  onTap: _uploading ? null : _pickCover,
                  child: Stack(
                    children: [
                      Container(
                        width: 150,
                        height: 210,
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: theme.dividerColor),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: _coverFile != null
                            ? Image.file(_coverFile!, fit: BoxFit.cover)
                            : _existingCoverUrl.isNotEmpty
                                ? Image.network(
                                    _existingCoverUrl,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) =>
                                        const Icon(Icons.image_outlined,
                                            size: 44),
                                  )
                                : Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.add_photo_alternate_outlined,
                                        size: 44,
                                        color: theme.colorScheme.onSurfaceVariant,
                                      ),
                                      const SizedBox(height: 8),
                                      const Text(
                                        'Tap to upload cover',
                                        style: TextStyle(fontSize: 12.5),
                                      ),
                                    ],
                                  ),
                      ),
                      if (_coverFile != null)
                        Positioned(
                          top: 6,
                          right: 6,
                          child: GestureDetector(
                            onTap: () => setState(() => _coverFile = null),
                            child: Container(
                              padding: const EdgeInsets.all(5),
                              decoration: const BoxDecoration(
                                color: Colors.black54,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.close,
                                size: 16,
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
              TextFormField(
                controller: _title,
                validator: (v) => Validators.required(v, 'Title'),
                decoration: const InputDecoration(labelText: 'Title'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _author,
                validator: (v) => Validators.required(v, 'Author'),
                decoration: const InputDecoration(labelText: 'Author'),
              ),
              const SizedBox(height: 6),
              GestureDetector(
                onTap: _showAuthorSelector,
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Or select from existing authors',
                    suffixIcon: Icon(Icons.chevron_right),
                    helperText: '',
                  ),
                  child: Text(
                    _selectedAuthorId != null
                        ? 'Selected: ${_author.text}'
                        : 'Tap to choose an author',
                    style: TextStyle(
                      color: _selectedAuthorId != null
                          ? theme.colorScheme.onSurface
                          : theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              // Genre selector
              GestureDetector(
                onTap: _showCategorySelector,
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: 'Genre',
                    errorText: _selectedGenre == null && _formKey.currentState != null
                        ? null
                        : null,
                    suffixIcon: const Icon(Icons.chevron_right),
                  ),
                  child: Text(
                    _selectedGenre ?? 'Select genre',
                    style: TextStyle(
                      color: _selectedGenre != null
                          ? theme.colorScheme.onSurface
                          : theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _description,
                maxLines: 4,
                validator: (v) => Validators.required(v, 'Description'),
                decoration: const InputDecoration(
                  labelText: 'Description',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _price,
                      keyboardType: TextInputType.number,
                      validator: (v) {
                        final value = double.tryParse(v ?? '');
                        if (value == null || value <= 0) {
                          return 'Enter a valid price.';
                        }
                        return null;
                      },
                      decoration: const InputDecoration(
                        labelText: 'Price (PKR)',
                        prefixText: 'PKR ',
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _stock,
                      keyboardType: TextInputType.number,
                      validator: (v) {
                        final value = int.tryParse(v ?? '');
                        if (value == null || value < 0) {
                          return 'Enter valid stock.';
                        }
                        return null;
                      },
                      decoration: const InputDecoration(labelText: 'Stock'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _publishedDate,
                decoration: const InputDecoration(
                  labelText: 'Published date (YYYY-MM-DD)',
                  hintText: '2026-01-15',
                  helperText: 'Optional',
                ),
              ),
              const SizedBox(height: 12),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Put this book on sale'),
                value: _isOnSale,
                onChanged: (v) => setState(() {
                  _isOnSale = v;
                  if (!v) _salePrice.clear();
                }),
              ),
              if (_isOnSale) ...[
                TextFormField(
                  controller: _salePrice,
                  keyboardType: TextInputType.number,
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) {
                      return 'Enter a sale price.';
                    }
                    final saleValue = double.tryParse(v.trim());
                    if (saleValue == null || saleValue <= 0) {
                      return 'Enter a valid sale price.';
                    }
                    final originalValue = double.tryParse(_price.text.trim());
                    if (originalValue != null && saleValue >= originalValue) {
                      return 'Sale price must be less than original price.';
                    }
                    return null;
                  },
                  decoration: const InputDecoration(
                    labelText: 'Sale Price (PKR)',
                    prefixText: 'PKR ',
                  ),
                ),
                const SizedBox(height: 4),
                Builder(
                  builder: (context) {
                    final original = double.tryParse(_price.text.trim());
                    final sale = double.tryParse(_salePrice.text.trim());
                    if (original != null &&
                        sale != null &&
                        original > 0 &&
                        sale > 0 &&
                        sale < original) {
                      final discount =
                          (((original - sale) / original) * 100).round();
                      return Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          '$discount% OFF',
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      );
                    }
                    return const SizedBox.shrink();
                  },
                ),
                const SizedBox(height: 8),
              ],
              const SizedBox(height: 12),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Mark as Bestseller'),
                value: _bestseller,
                onChanged: (v) => setState(() => _bestseller = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Mark as New Arrival'),
                value: _newArrival,
                onChanged: (v) => setState(() => _newArrival = v),
              ),
              const SizedBox(height: 20),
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
                      : Text(_isEdit ? AppStrings.update : 'Publish Book'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bottom-sheet category selector with search.
class _CategorySelectorSheet extends StatefulWidget {
  const _CategorySelectorSheet({
    required this.stream,
    required this.selectedGenre,
    required this.existingGenre,
    required this.onSelect,
  });

  final Stream<List<Category>> stream;
  final String? selectedGenre;
  final String? existingGenre;
  final ValueChanged<String> onSelect;

  @override
  State<_CategorySelectorSheet> createState() => _CategorySelectorSheetState();
}

class _CategorySelectorSheetState extends State<_CategorySelectorSheet> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DraggableScrollableSheet(
      initialChildSize: 0.65,
      minChildSize: 0.4,
      maxChildSize: 0.9,
      expand: false,
      builder: (context, scrollController) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.dividerColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Select Genre',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _searchCtrl,
                onChanged: (v) => setState(() => _query = v.toLowerCase()),
                decoration: InputDecoration(
                  hintText: 'Search categories\u2026',
                  prefixIcon: const Icon(Icons.search, size: 20),
                  isDense: true,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: StreamBuilder<List<Category>>(
                  stream: widget.stream,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState ==
                        ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final categories = snapshot.data ?? const [];

                    // Handle missing genre from edit mode
                    final hasExistingGenre =
                        widget.existingGenre != null &&
                            widget.existingGenre!.isNotEmpty &&
                            !categories
                                .any((c) => c.name == widget.existingGenre);
                    final filtered = categories.where((c) {
                      if (_query.isEmpty) return true;
                      return c.name.toLowerCase().contains(_query);
                    }).toList();

                    if (categories.isEmpty) {
                      return Center(
                        child: Text(
                          'No categories available.\nCreate categories in Manage Categories.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      );
                    }

                    return ListView(
                      controller: scrollController,
                      shrinkWrap: true,
                      children: [
                        if (hasExistingGenre) ...[
                          _CategoryTile(
                            name: widget.existingGenre!,
                            displayName:
                                '${widget.existingGenre} (previous — unavailable)',
                            isSelected:
                                widget.selectedGenre == widget.existingGenre,
                            onTap: () =>
                                widget.onSelect(widget.existingGenre!),
                            unavailable: true,
                          ),
                          const SizedBox(height: 8),
                        ],
                        if (filtered.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 24),
                            child: Center(
                              child: Text(
                                'No categories found',
                                style: TextStyle(
                                  color:
                                      theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          )
                        else
                          ...filtered.map((c) => _CategoryTile(
                                name: c.name,
                                displayName: c.name,
                                isSelected:
                                    widget.selectedGenre == c.name,
                                onTap: () => widget.onSelect(c.name),
                              )),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// A single category option tile.
class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    required this.name,
    required this.displayName,
    required this.isSelected,
    required this.onTap,
    this.unavailable = false,
  });

  final String name;
  final String displayName;
  final bool isSelected;
  final VoidCallback onTap;
  final bool unavailable;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      leading: Icon(
        unavailable ? Icons.warning_amber_rounded : Icons.book_outlined,
        color: unavailable
            ? Colors.orange
            : isSelected
                ? theme.colorScheme.primary
                : theme.colorScheme.onSurfaceVariant,
        size: 22,
      ),
      title: Text(
        displayName,
        style: TextStyle(
          color: unavailable
              ? Colors.orange
              : isSelected
                  ? theme.colorScheme.primary
                  : theme.colorScheme.onSurface,
          fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
        ),
      ),
      trailing: isSelected
          ? Icon(Icons.check_circle, color: theme.colorScheme.primary)
          : null,
    );
  }
}

/// Bottom-sheet author selector with search.
class _AuthorSelectorSheet extends StatefulWidget {
  const _AuthorSelectorSheet({
    required this.stream,
    required this.selectedAuthorId,
    required this.onSelect,
  });

  final Stream<List<Author>> stream;
  final String? selectedAuthorId;
  final void Function(String authorId, String authorName) onSelect;

  @override
  State<_AuthorSelectorSheet> createState() => _AuthorSelectorSheetState();
}

class _AuthorSelectorSheetState extends State<_AuthorSelectorSheet> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DraggableScrollableSheet(
      initialChildSize: 0.65,
      minChildSize: 0.4,
      maxChildSize: 0.9,
      expand: false,
      builder: (context, scrollController) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.dividerColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Select Author',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _searchCtrl,
                onChanged: (v) => setState(() => _query = v.toLowerCase()),
                decoration: InputDecoration(
                  hintText: 'Search authors\u2026',
                  prefixIcon: const Icon(Icons.search, size: 20),
                  isDense: true,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: StreamBuilder<List<Author>>(
                  stream: widget.stream,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState ==
                        ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final authors = snapshot.data ?? const [];
                    final filtered = authors.where((a) {
                      if (_query.isEmpty) return true;
                      return a.name.toLowerCase().contains(_query);
                    }).toList();

                    if (authors.isEmpty) {
                      return Center(
                        child: Text(
                          'No authors available.\nCreate authors in Manage Authors.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      );
                    }

                    return ListView(
                      controller: scrollController,
                      shrinkWrap: true,
                      children: [
                        // "Clear selection" option
                        ListTile(
                          contentPadding:
                              const EdgeInsets.symmetric(horizontal: 4),
                          leading: Icon(
                            Icons.clear,
                            color: theme.colorScheme.onSurfaceVariant,
                            size: 22,
                          ),
                          title: Text(
                            'Clear selection',
                            style: TextStyle(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          onTap: () => widget.onSelect('', ''),
                        ),
                        if (filtered.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 24),
                            child: Center(
                              child: Text(
                                'No authors found',
                                style: TextStyle(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          )
                        else
                          ...filtered.map((a) {
                            final isSelected =
                                widget.selectedAuthorId == a.id;
                            return ListTile(
                              onTap: () =>
                                  widget.onSelect(a.id, a.name),
                              contentPadding:
                                  const EdgeInsets.symmetric(horizontal: 4),
                              leading: CircleAvatar(
                                radius: 18,
                                backgroundColor:
                                    AppColors.primary.withValues(alpha: 0.1),
                                backgroundImage: a.imageUrl.isNotEmpty &&
                                        a.imageUrl.startsWith('https://')
                                    ? CachedNetworkImageProvider(a.imageUrl)
                                    : null,
                                child: a.imageUrl.isEmpty ||
                                        !a.imageUrl.startsWith('https://')
                                    ? Text(
                                        a.initials,
                                        style: const TextStyle(
                                          color: AppColors.primary,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 12,
                                        ),
                                      )
                                    : null,
                              ),
                              title: Text(
                                a.name,
                                style: TextStyle(
                                  color: isSelected
                                      ? theme.colorScheme.primary
                                      : theme.colorScheme.onSurface,
                                  fontWeight: isSelected
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                ),
                              ),
                              subtitle: a.bio.isNotEmpty
                                  ? Text(
                                      a.bio,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: theme
                                            .colorScheme.onSurfaceVariant,
                                        fontSize: 12,
                                      ),
                                    )
                                  : null,
                              trailing: isSelected
                                  ? Icon(Icons.check_circle,
                                      color: theme.colorScheme.primary)
                                  : null,
                            );
                          }),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
