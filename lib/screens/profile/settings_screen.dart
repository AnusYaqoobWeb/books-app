import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/constants.dart';
import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';
import '../../utils/error_mapper.dart';

/// Settings: dark mode, notification preference, about, privacy,
/// logout and delete account.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late bool _isDarkMode;
  late bool _notificationsEnabled;
  late bool _initialDarkMode;
  late bool _initialNotificationsEnabled;

  @override
  void initState() {
    super.initState();
    final theme = context.read<ThemeProvider>();
    _isDarkMode = theme.isDarkMode;
    _notificationsEnabled = theme.notificationsEnabled;
    _initialDarkMode = _isDarkMode;
    _initialNotificationsEnabled = _notificationsEnabled;
  }

  bool get _hasChanges =>
      _isDarkMode != _initialDarkMode ||
      _notificationsEnabled != _initialNotificationsEnabled;

  Future<void> _save() async {
    final theme = context.read<ThemeProvider>();
    if (_isDarkMode != _initialDarkMode) {
      await theme.toggleDarkMode(_isDarkMode);
    }
    if (_notificationsEnabled != _initialNotificationsEnabled) {
      await theme.toggleNotifications(_notificationsEnabled);
    }
    _initialDarkMode = _isDarkMode;
    _initialNotificationsEnabled = _notificationsEnabled;
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Settings saved.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.settings),
        elevation: 0,
        scrolledUnderElevation: 1,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            // ── Appearance Section ────────────────────────────────────
            _buildSectionHeader(theme, Icons.palette_outlined, 'Appearance'),
            const SizedBox(height: 10),
            _SettingCard(
              theme: theme,
              icon: Icons.dark_mode_outlined,
              title: AppStrings.darkMode,
              subtitle: 'Appearance preference',
              trailing: Switch(
                value: _isDarkMode,
                onChanged: (v) => setState(() => _isDarkMode = v),
                activeThumbColor: AppColors.primary,
              ),
            ),
            const SizedBox(height: 20),

            // ── Notifications Section ─────────────────────────────────
            _buildSectionHeader(theme, Icons.notifications_active_outlined, 'Notifications'),
            const SizedBox(height: 10),
            _SettingCard(
              theme: theme,
              icon: Icons.notifications_outlined,
              title: AppStrings.notifPrefs,
              subtitle: 'Order updates and delivery reminders',
              trailing: Switch(
                value: _notificationsEnabled,
                onChanged: (v) => setState(() => _notificationsEnabled = v),
                activeThumbColor: AppColors.primary,
              ),
            ),

            // ── Save Button (when changes) ────────────────────────────
            if (_hasChanges) ...[
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton(
                  onPressed: _save,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                  child: const Text(
                    AppStrings.save,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],

            const SizedBox(height: 24),

            // ── About Section ────────────────────────────────────────
            _buildSectionHeader(theme, Icons.info_outline, 'About'),
            const SizedBox(height: 10),
            _SettingCard(
              theme: theme,
              icon: Icons.info_outline,
              title: AppStrings.aboutApp,
              subtitle: 'Application information',
              trailing: const Icon(
                Icons.chevron_right,
                size: 20,
                color: AppColors.textSecondary,
              ),
              onTap: () => Navigator.of(context).pushNamed(AppRoutes.aboutApp),
            ),
            const SizedBox(height: 10),
            _SettingCard(
              theme: theme,
              icon: Icons.privacy_tip_outlined,
              title: AppStrings.privacyPolicy,
              subtitle: 'Privacy information',
              trailing: const Icon(
                Icons.chevron_right,
                size: 20,
                color: AppColors.textSecondary,
              ),
              onTap: () => Navigator.of(context).pushNamed(AppRoutes.privacyPolicy),
            ),

            const SizedBox(height: 24),

            // ── Account Section ──────────────────────────────────────
            _buildSectionHeader(theme, Icons.account_circle_outlined, 'Account'),
            const SizedBox(height: 10),
            _SettingCard(
              theme: theme,
              icon: Icons.logout,
              title: AppStrings.logout,
              subtitle: 'Sign out of your account',
              trailing: const Icon(
                Icons.chevron_right,
                size: 20,
                color: AppColors.textSecondary,
              ),
              onTap: () => _logout(context),
            ),
            const SizedBox(height: 10),
            _SettingCard(
              theme: theme,
              icon: Icons.delete_forever_outlined,
              title: AppStrings.deleteAccount,
              subtitle: 'Permanently delete your account and data',
              iconColor: AppColors.error,
              titleColor: AppColors.error,
              trailing: const Icon(
                Icons.chevron_right,
                size: 20,
                color: AppColors.error,
              ),
              onTap: () => _deleteAccount(context),
            ),

            const SizedBox(height: 24),

            // ── App Version Footer ───────────────────────────────────
            Center(
              child: Text(
                AppStrings.version,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(ThemeData theme, IconData icon, String title) {
    return Row(
      children: [
        Icon(icon, size: 20, color: AppColors.primary),
        const SizedBox(width: 8),
        Text(
          title,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
            letterSpacing: 0.2,
          ),
        ),
      ],
    );
  }

  Future<void> _logout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sign Out?'),
        content: const Text('You can sign back in anytime.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text(AppStrings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(AppStrings.logout),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await context.read<AuthProvider>().signOut();
      if (context.mounted) {
        Navigator.of(context).pushNamedAndRemoveUntil(
          AppRoutes.login,
          (route) => false,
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

  Future<void> _deleteAccount(BuildContext context) async {
    final passwordController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => _DeleteAccountDialog(passwordController: passwordController),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      final auth = context.read<AuthProvider>();
      await auth.deleteAccount(password: passwordController.text);
      if (context.mounted) {
        Navigator.of(context).pushNamedAndRemoveUntil(
          AppRoutes.login,
          (route) => false,
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(ErrorMapper.message(e))),
        );
      }
    } finally {
      passwordController.dispose();
    }
  }
}

class _SettingCard extends StatelessWidget {
  const _SettingCard({
    required this.theme,
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.iconColor,
    this.titleColor,
  });

  final ThemeData theme;
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color? iconColor;
  final Color? titleColor;

  @override
  Widget build(BuildContext context) {
    final effectiveIconColor = iconColor ?? AppColors.primary;
    final effectiveTitleColor = titleColor ?? theme.colorScheme.onSurface;
    final isInteractive = onTap != null;

    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: theme.dividerColor),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: effectiveIconColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 20, color: effectiveIconColor),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: effectiveTitleColor,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: 8),
                trailing!,
              ] else if (isInteractive) ...[
                const SizedBox(width: 8),
                Icon(
                  Icons.chevron_right,
                  size: 20,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _DeleteAccountItem extends StatelessWidget {
  const _DeleteAccountItem({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(left: 8, bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 5),
            width: 5,
            height: 5,
            decoration: BoxDecoration(
              color: AppColors.error.withValues(alpha: 0.7),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Responsive delete account dialog that handles keyboard correctly.
class _DeleteAccountDialog extends StatelessWidget {
  const _DeleteAccountDialog({required this.passwordController});

  final TextEditingController passwordController;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final viewInsets = MediaQuery.of(context).viewInsets;
    final availableHeight = MediaQuery.of(context).size.height - viewInsets.bottom;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: availableHeight * 0.9),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            // Dialog content (scrollable)
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      AppStrings.deleteAccount,
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: AppColors.error,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'This permanently deletes your account and all your personal data. '
                      'This action cannot be undone.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'The following will be deleted:',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _DeleteAccountItem(text: 'Firebase Authentication account'),
                    _DeleteAccountItem(text: 'Profile (name, phone, photo, addresses, payment methods)'),
                    _DeleteAccountItem(text: 'Wishlist and saved cart'),
                    _DeleteAccountItem(text: 'Access to order history in the app'),
                    const SizedBox(height: 16),
                    Text(
                      'Note: Order records and reviews are retained for business purposes '
                      'but anonymized. See Privacy Policy for details.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 12,
                        fontStyle: FontStyle.italic,
                        color: theme.colorScheme.onSurfaceVariant,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 20),
                    TextField(
                      controller: passwordController,
                      obscureText: true,
                      textInputAction: TextInputAction.done,
                      decoration: InputDecoration(
                        labelText: 'Enter password to confirm',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Action buttons (always visible at bottom)
            Container(
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                border: Border(
                  top: BorderSide(color: theme.dividerColor, width: 1),
                ),
              ),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Row(
                children: <Widget>[
                  const Spacer(),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    child: Text(
                      AppStrings.cancel,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.error,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 44),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: () => Navigator.of(context).pop(true),
                    child: const Text(
                      'Delete Account',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}