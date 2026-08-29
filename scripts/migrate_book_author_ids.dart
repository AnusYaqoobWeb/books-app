import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

/// One-time migration: populates the `authorId` field on existing books
/// by matching the book's `author` (name string) against the `authors`
/// collection document IDs.
///
/// Run once from the Dart/Flutter side where Firebase is initialized
/// and the current user is an admin.
Future<void> migrateBookAuthorIds() async {
  final db = FirebaseFirestore.instance;

  // 1. Build author name → document ID map.
  final authorSnap = await db.collection('authors').get();
  final nameToId = <String, String>{};
  for (final doc in authorSnap.docs) {
    nameToId[doc.data()['name'] as String? ?? ''] = doc.id;
  }
  debugPrint('[Migration] Loaded ${nameToId.length} authors: ${nameToId.keys.join(', ')}');

  // 2. Find books with missing authorId.
  final bookSnap = await db.collection('books').get();
  int updated = 0, skipped = 0, noMatch = 0;

  for (final bookDoc in bookSnap.docs) {
    final data = bookDoc.data();
    final existingAuthorId = data['authorId'] as String? ?? '';
    if (existingAuthorId.isNotEmpty) {
      skipped++;
      continue;
    }

    final authorName = data['author'] as String? ?? '';
    final matchedId = nameToId[authorName];
    if (matchedId == null) {
      debugPrint('[Migration] No author doc for "$authorName" (book ${bookDoc.id})');
      noMatch++;
      continue;
    }

    await bookDoc.reference.update({'authorId': matchedId});
    updated++;
    debugPrint('[Migration] Updated ${bookDoc.id}: author="$authorName" => authorId=$matchedId');
  }

  debugPrint('[Migration] Done. Updated=$updated, Skipped=$skipped, NoMatch=$noMatch');
}
