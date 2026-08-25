import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';

import '../config/constants.dart';
import 'firestore_service.dart';

/// Firebase Cloud Messaging integration.
///
/// - Requests permission and persists the FCM token on the user document.
/// - Foreground messages are written to the in-app `notifications`
///   collection and surfaced as a SnackBar.
/// - Background tap opens the Notifications screen via [navigatorKey].
class NotificationService {
  NotificationService({required FirestoreService firestore})
      : _firestore = firestore;

  final FirestoreService _firestore;

  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();
  static final GlobalKey<ScaffoldMessengerState> messengerKey =
      GlobalKey<ScaffoldMessengerState>();

  String? _userId;
  bool _notificationsEnabled = true;
  StreamSubscription<RemoteMessage>? _foregroundSub;
  StreamSubscription<RemoteMessage>? _tapSub;

  /// Called by AuthProvider whenever the signed-in user changes.
  void attachUser(String? userId) {
    _userId = userId;
    if (userId != null) init();
  }

  void setNotificationsEnabled(bool enabled) {
    _notificationsEnabled = enabled;
  }

  /// Requests permission, registers the device token and wires the
  /// foreground / background message handlers. Safe to call repeatedly.
  Future<void> init() async {
    final userId = _userId;
    if (userId == null) return;
    try {
      final settings = await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      if (settings.authorizationStatus == AuthorizationStatus.denied) return;

      final token = await _messaging.getToken();
      if (token != null && _notificationsEnabled) {
        await _firestore.saveFcmToken(userId, token);
      }

      // Cancel existing listeners before re-subscribing to prevent leaks.
      _foregroundSub?.cancel();
      _tapSub?.cancel();
      _foregroundSub = FirebaseMessaging.onMessage.listen(_handleForeground);
      _tapSub = FirebaseMessaging.onMessageOpenedApp.listen(_handleTap);
    } catch (_) {
      // FCM setup failure must never crash the app.
    }
  }

  FirebaseMessaging get _messaging => FirebaseMessaging.instance;

  Future<void> _handleForeground(RemoteMessage message) async {
    final uid = _userId;
    if (uid == null) return;
    final title = message.notification?.title ?? 'Notification';
    final body = message.notification?.body ?? '';
    try {
      await _firestore.addNotification(
        userId: uid,
        title: title,
        body: body,
        type: 'push',
      );
      messengerKey.currentState?.showSnackBar(
        SnackBar(content: Text('$title\n$body')),
      );
    } catch (_) {}
  }

  void _handleTap(RemoteMessage message) {
    navigatorKey.currentState?.pushNamed(AppRoutes.notifications);
  }

  /// Saves a notification into the user's in-app inbox
  /// (used for order status updates and delivery reminders).
  Future<void> notifyUser(
    String userId, {
    required String title,
    required String body,
  }) async {
    try {
      await _firestore.addNotification(
        userId: userId,
        title: title,
        body: body,
        type: 'order',
      );
    } catch (_) {}
  }
}