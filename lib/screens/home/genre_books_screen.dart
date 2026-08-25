import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/constants.dart';
import '../../providers/book_provider.dart';
import '../../widgets/book_card.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/shimmer_widgets.dart';

/// Grid of books filtered by a genre with load-more pagination.
class GenreBooksScreen extends StatefulWidget {
  const GenreBooksScreen({super.key, required this.genre});

  final String genre;

  @override
  State<GenreBooksScreen> createState() => _GenreBooksScreenState();
}

class _GenreBooksScreenState extends State<GenreBooksScreen> {
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<BookProvider>().loadGenrePage(widget.genre, refresh: true);
    });
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 300) {
      context.read<BookProvider>().loadGenrePage(widget.genre);
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.genre)),
      body: Consumer<BookProvider>(
        builder: (context, provider, _) {
          final books = provider.booksForGenre(widget.genre);
          final loading = provider.isLoadingGenre(widget.genre);

          if (books.isEmpty && loading) {
            return const ShimmerBookGrid();
          }
          if (books.isEmpty && !loading) {
            return EmptyState(
              icon: Icons.menu_book,
              title: 'No books in this genre',
              body: 'Check back soon — new titles are added regularly.',
              actionLabel: AppStrings.browseBooks,
              onAction: () => Navigator.of(context).pop(),
            );
          }
          return GridView.builder(
            controller: _scrollController,
            padding: const EdgeInsets.all(16),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 16,
              crossAxisSpacing: 14,
              childAspectRatio: 0.48,
            ),
            itemCount: books.length + (loading ? 2 : 0),
            itemBuilder: (context, i) {
              if (i >= books.length) {
                return const Center(
                  child: CircularProgressIndicator(),
                );
              }
              final book = books[i];
              return BookCard(
                book: book,
                hero: true,
                onTap: () => Navigator.of(context).pushNamed(
                  AppRoutes.bookDetail,
                  arguments: book.id,
                ),
              );
            },
          );
        },
      ),
    );
  }
}