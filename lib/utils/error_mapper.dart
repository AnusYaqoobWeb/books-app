import 'package:firebase_auth/firebase_auth.dart';

import '../config/constants.dart';
import '../services/cloudinary_service.dart';

/// Maps Firebase error codes to friendly, human-readable messages.
class ErrorMapper {
  ErrorMapper._();

  static String message(Object error) {
    if (error is ImageUploadException) {
      return error.message;
    }
    if (error is FirebaseAuthException) {
      return _authMessage(error);
    }
    if (error is FirebaseException) {
      return _firestoreMessage(error);
    }
    if (error.toString().contains('SocketException') ||
        error.toString().contains('network-request-failed')) {
      return AppStrings.offline;
    }
    // Show the exception type + a short reason, but never a raw HTML body.
    final detail = error.toString().replaceAll(RegExp(r'<[^>]*>'), ' ');
    final clean = detail.replaceAll(RegExp(r'\s+'), ' ').trim();
    final short = clean.length > 160 ? '${clean.substring(0, 160)}…' : clean;
    return '${AppStrings.somethingWentWrong}\n(${error.runtimeType}: $short)';
  }

  static String _authMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
        return 'No account found with this email.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password.';
      case 'email-already-in-use':
        return 'An account already exists with this email.';
      case 'weak-password':
        return 'Password must be at least 6 characters.';
      case 'invalid-email':
        return 'Enter a valid email address.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      case 'network-request-failed':
        return AppStrings.offline;
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'operation-not-allowed':
        return 'This sign-in method is not enabled.';
      case 'requires-recent-login':
        return 'Please sign in again to continue.';
      case 'account-exists-with-different-credential':
        return 'An account already exists with this email. Try signing in with Google.';
      case 'invalid-verification-code':
        return 'Invalid verification code.';
      default:
        return e.message ?? AppStrings.somethingWentWrong;
    }
  }

  static String _firestoreMessage(FirebaseException e) {
    switch (e.code) {
      case 'permission-denied':
        return 'You don\'t have permission to do that.';
      case 'unavailable':
        return AppStrings.offline;
      case 'not-found':
        return 'The requested item was not found.';
      case 'already-exists':
        return 'That item already exists.';
      case 'cancelled':
        return 'The operation was cancelled.';
      case 'resource-exhausted':
        return 'Too many requests. Please try again later.';
      default:
        return e.message ?? AppStrings.somethingWentWrong;
    }
  }
}