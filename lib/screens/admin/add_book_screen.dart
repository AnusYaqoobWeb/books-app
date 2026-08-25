import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../config/constants.dart';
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
  late final _genre = TextEditingController(text: widget.existing?.genre ?? '');
  late final _description =
      TextEditingController(text: widget.existing?.description ?? '');
  late final _price = TextEditingController(
    text: widget.existing == null ? '' : widget.existing!.price.toStringAsFixed(0),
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

  File? _coverFile;
  String _existingCoverUrl = '';
  bool _bestseller = false;
  bool _newArrival = false;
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
      _existingCoverUrl = existing.coverImageUrl;
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _author.dispose();
    _genre.dispose();
    _description.dispose();
    _price.dispose();
    _stock.dispose();
    _publishedDate.dispose();
    super.dispose();
  }

  Future<void> _pickCover() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 800,
      maxHeight: 1200,
      imageQuality: 80,
    );
    if (picked != null) {
      setState(() => _coverFile = File(picked.path));
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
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
        genre: _genre.text.trim(),
        description: _description.text.trim(),
        coverImageUrl: coverUrl,
        price: double.parse(_price.text.trim()),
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
              const SizedBox(height: 12),
              TextFormField(
                controller: _genre,
                validator: (v) => Validators.required(v, 'Genre'),
                decoration: const InputDecoration(labelText: 'Genre'),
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