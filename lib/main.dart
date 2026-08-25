import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    // If Firebase fails to initialize (missing/bad config) the app cannot
    // start — log it loudly instead of failing silently later.
    debugPrint('Firebase initialization failed: $e');
    rethrow;
  }

  final prefs = await SharedPreferences.getInstance();

  runApp(BookstoreApp(prefs: prefs));
}