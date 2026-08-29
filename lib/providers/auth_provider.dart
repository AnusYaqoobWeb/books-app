import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:flutter/foundation.dart';

import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../utils/error_mapper.dart';

/// Central auth + user-profile state.
///
/// Exposes the signed-in [FirebaseUser] plus the live `users/{uid}`
/// document (name, photo, wishlist, addresses, cards, isAdmin).
class AuthProvider extends ChangeNotifier {
  AuthProvider({
    required AuthService authService,
    required FirestoreService firestore,
  })  : _auth = authService,
        _firestore = firestore {
    _init();
  }

  final AuthService _auth;
  final FirestoreService _firestore;

  StreamSubscription<fb.User?>? _authSub;
  StreamSubscription<AppUser?>? _userSub;

  fb.User? _firebaseUser;
  AppUser? _user;
  bool _initializing = true;
  bool _profileLoaded = false;
  bool _sendingVerification = false;
  bool _deleting = false;

  fb.User? get firebaseUser => _firebaseUser;
  AppUser? get user => _user;
  bool get initializing => _initializing;
  bool get isLoggedIn => _firebaseUser != null;
  bool get isAdmin => _user?.isAdmin ?? false;
  bool get isEmailVerified => _firebaseUser?.emailVerified ?? false;
  bool get sendingVerification => _sendingVerification;
  bool get deleting => _deleting;

  /// Account status helpers — default to active for backward compatibility.
  String get accountStatus => _user?.accountStatus ?? AppUser.statusActive;
  bool get isAccountActive => _user?.isActive ?? true;
  bool get isAccountSuspended => _user?.isSuspended ?? false;
  bool get isAccountBanned => _user?.isBanned ?? false;
  String? get accountStatusReason => _user?.statusReason;

  /// True once the Firestore user document has been read at least once.
  /// Distinguishes "still loading profile" from "not logged in".
  bool get profileLoaded => _profileLoaded;

  List<String> get wishlist => _user?.wishlist ?? const [];

  bool isInWishlist(String bookId) => _user?.isInWishlist(bookId) ?? false;

  void _init() {
    _authSub = _auth.authStateChanges.listen((fbUser) {
      _firebaseUser = fbUser;
      _userSub?.cancel();
      if (fbUser != null) {
        _profileLoaded = false;
        _watchUserDoc(fbUser.uid);
      } else {
        _user = null;
        _profileLoaded = false;
      }
      _initializing = false;
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _userSub?.cancel();
    super.dispose();
  }

  void _watchUserDoc(String uid) {
    _userSub = _firestore.streamUser(uid).listen(
      (doc) {
        _user = doc;
        _profileLoaded = true;
        notifyListeners();
      },
      onError: (_) {
        // Firestore stream error (e.g. permission-denied, network).
        // Mark profile as loaded so the UI doesn't stay in
        // "loading" state forever.  The user will see an empty
        // profile and can retry.
        _profileLoaded = true;
        notifyListeners();
      },
    );
  }

  // ---------------------------------------------------------------------------
  // Auth actions
  // ---------------------------------------------------------------------------

  Future<void> signInWithEmail(String email, String password) async {
    await _auth.signInWithEmail(email, password);
  }

  Future<void> signUpWithEmail({
    required String name,
    required String email,
    required String password,
  }) async {
    final cred = await _auth.signUpWithEmail(
      name: name,
      email: email,
      password: password,
    );
    final uid = cred.user!.uid;

    // Create the Firestore user document.  This must succeed for the
    // app to work correctly.  If it fails (e.g. rules haven't been
    // deployed yet), we sign the user out so they don't end up in an
    // inconsistent state where Firebase Auth knows them but Firestore
    // doesn't.
    try {
      await _firestore.createUserDoc(
        AppUser(uid: uid, name: name.trim(), email: email.trim()),
      );
    } catch (e) {
      // If we can't create the Firestore profile, sign out the user
      // so they don't appear logged in with no profile data.
      await _auth.signOut();
      rethrow;
    }

    await _auth.sendEmailVerification();
  }

  Future<void> signInWithGoogle() async {
    final cred = await _auth.signInWithGoogle();
    final uid = cred.user!.uid;
    final existing = await _firestore.getUser(uid);
    if (existing == null) {
      try {
        await _firestore.createUserDoc(
          AppUser(
            uid: uid,
            name: cred.user!.displayName ?? 'Book Lover',
            email: cred.user!.email ?? '',
            photoURL: cred.user!.photoURL ?? '',
          ),
        );
      } catch (e) {
        await _auth.signOut();
        rethrow;
      }
    }
  }

  Future<void> signOut() => _auth.signOut();

  Future<void> resetPassword(String email) => _auth.resetPassword(email);

  Future<void> resendVerificationEmail() async {
    _sendingVerification = true;
    notifyListeners();
    try {
      await _auth.sendEmailVerification();
    } finally {
      _sendingVerification = false;
      notifyListeners();
    }
  }

  Future<void> updateProfile({
    String? name,
    String? phone,
    String? photoURL,
  }) async {
    final uid = _firebaseUser?.uid;
    if (uid == null) return;

    // Ensure the Firestore user document exists before updating.
    // If it was never created (e.g. signup failed mid-way), create it now.
    final existing = await _firestore.getUser(uid);
    if (existing == null) {
      await _firestore.createUserDoc(
        AppUser(
          uid: uid,
          name: _firebaseUser?.displayName ?? '',
          email: _firebaseUser?.email ?? '',
        ),
      );
    }

    final data = <String, dynamic>{
      if (name != null) 'name': name.trim(),
      if (phone != null) 'phone': phone.trim(),
      if (photoURL != null) 'photoURL': photoURL,
    };
    await _firestore.updateUser(uid, data);
    await _auth.updateProfile(displayName: name?.trim(), photoURL: photoURL);
  }

  Future<void> reauthenticateAndChangePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await _auth.reauthenticate(currentPassword);
    await _auth.changePassword(newPassword);
  }

  Future<void> deleteAccount({String? password}) async {
    _deleting = true;
    notifyListeners();
    try {
      final uid = _firebaseUser?.uid;
      if (password != null && password.isNotEmpty) {
        await _auth.reauthenticate(password);
      }
      await _auth.deleteAccount();
      if (uid != null) {
        await _firestore.deleteUserDoc(uid);
        await _firestore.clearCart(uid);
      }
    } finally {
      _deleting = false;
      notifyListeners();
    }
  }

  // ---------------------------------------------------------------------------
  // Wishlist
  // ---------------------------------------------------------------------------

  Future<void> toggleWishlist(String bookId) async {
    final uid = _firebaseUser?.uid;
    if (uid == null) return;
    try {
      await _firestore.toggleWishlist(uid, bookId);
    } catch (e) {
      throw ErrorMapper.message(e);
    }
  }
}
