import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/constants.dart';
import '../services/notification_service.dart';

/// App-wide settings: dark mode, notification preference and the
/// current user id (used by [NotificationService]).
class ThemeProvider extends ChangeNotifier {
  ThemeProvider({
    required SharedPreferences prefs,
    NotificationService? notifications,
  })  : _prefs = prefs,
        _notifications = notifications {
    _darkMode = _prefs.getBool(AppConfig.themeModeKey) ?? false;
    _notificationsEnabled =
        _prefs.getBool(AppConfig.notificationsEnabledKey) ?? true;
  }

  final SharedPreferences _prefs;
  final NotificationService? _notifications;

  bool _darkMode = false;
  bool _notificationsEnabled = true;
  String? _userId;

  bool get isDarkMode => _darkMode;
  bool get notificationsEnabled => _notificationsEnabled;
  String? get userId => _userId;

  ThemeMode get themeMode => _darkMode ? ThemeMode.dark : ThemeMode.light;

  void setUserId(String? uid) {
    _userId = uid;
    _notifications?.attachUser(uid);
  }

  Future<void> toggleDarkMode(bool value) async {
    _darkMode = value;
    notifyListeners();
    await _prefs.setBool(AppConfig.themeModeKey, value);
  }

  Future<void> toggleNotifications(bool value) async {
    _notificationsEnabled = value;
    notifyListeners();
    _notifications?.setNotificationsEnabled(value);
    await _prefs.setBool(AppConfig.notificationsEnabledKey, value);
  }
}