import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../config/constants.dart';
import '../../providers/auth_provider.dart';
import '../../services/cloudinary_service.dart';
import '../../utils/error_mapper.dart';
import '../../utils/formatters.dart';
import '../../utils/validators.dart';

/// Enterprise-level edit profile screen.
///
/// Allows the user to:
/// - View / change profile photo (via Cloudinary upload)
/// - Edit display name
/// - Edit phone number (persisted to Firestore `users/{uid}`)
/// - Change password (with Firebase re-authentication)
/// - Sign out
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  // ── Profile form ──────────────────────────────────────────────────
  final _profileKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late final TextEditingController _email;
  String _initialName = '';
  String _initialPhone = '';

  // ── Password form ─────────────────────────────────────────────────
  final _passwordKey = GlobalKey<FormState>();
  final _currentPassword = TextEditingController();
  final _newPassword = TextEditingController();
  final _confirmPassword = TextEditingController();

  // ── Visibility toggles (per-field) ────────────────────────────────
  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;

  // ── Loading states ────────────────────────────────────────────────
  bool _savingProfile = false;
  bool _changingPassword = false;
  bool _uploadingPhoto = false;

  @override
  void initState() {
    super.initState();
    final auth = context.read<AuthProvider>();
    _name = TextEditingController(text: auth.user?.name ?? '');
    _phone = TextEditingController(text: auth.user?.phone ?? '');
    _email = TextEditingController(text: auth.user?.email ?? '');
    _initialName = _name.text.trim();
    _initialPhone = _phone.text.trim();
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _email.dispose();
    _currentPassword.dispose();
    _newPassword.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  bool get _hasProfileChanges =>
      _name.text.trim() != _initialName ||
      _phone.text.trim() != _initialPhone;

  // ── Profile photo ─────────────────────────────────────────────────

  Future<void> _pickAndUploadPhoto() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 80,
    );
    if (picked == null || !mounted) return;

    setState(() => _uploadingPhoto = true);
    try {
      final cloudinary = context.read<CloudinaryService>();
      final auth = context.read<AuthProvider>();
      final url = await cloudinary.uploadImage(File(picked.path));
      await auth.updateProfile(photoURL: url);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile photo updated.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ErrorMapper.message(e))),
      );
    } finally {
      if (mounted) setState(() => _uploadingPhoto = false);
    }
  }

  // ── Save profile ──────────────────────────────────────────────────

  Future<void> _saveProfile() async {
    if (!_profileKey.currentState!.validate()) return;
    if (!_hasProfileChanges) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No changes to save.')),
      );
      return;
    }

    final auth = context.read<AuthProvider>();
    setState(() => _savingProfile = true);
    try {
      await auth.updateProfile(
        name: _name.text,
        phone: _phone.text,
      );
      _initialName = _name.text.trim();
      _initialPhone = _phone.text.trim();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile updated successfully.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ErrorMapper.message(e))),
      );
    } finally {
      if (mounted) setState(() => _savingProfile = false);
    }
  }

  // ── Change password ───────────────────────────────────────────────

  Future<void> _changePassword() async {
    if (!_passwordKey.currentState!.validate()) return;

    final auth = context.read<AuthProvider>();
    setState(() => _changingPassword = true);
    try {
      await auth.reauthenticateAndChangePassword(
        currentPassword: _currentPassword.text,
        newPassword: _newPassword.text,
      );
      _currentPassword.clear();
      _newPassword.clear();
      _confirmPassword.clear();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password changed successfully.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ErrorMapper.message(e))),
      );
    } finally {
      if (mounted) setState(() => _changingPassword = false);
    }
  }

  // ── Sign out ──────────────────────────────────────────────────────

  Future<void> _signOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign Out'),
        content: const Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text(AppStrings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text(AppStrings.logout),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await context.read<AuthProvider>().signOut();
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil(
      AppRoutes.home,
      (route) => false,
    );
  }

  // ── Build ─────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.editProfile),
      ),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            // ── Avatar ──────────────────────────────────────────────
            _buildAvatarSection(theme),
            const SizedBox(height: 24),

            // ── Personal Information ────────────────────────────────
            _buildSectionHeader(
              theme,
              icon: Icons.person_outline,
              title: 'Personal Information',
            ),
            const SizedBox(height: 12),
            _buildProfileForm(theme),
            const SizedBox(height: 28),

            // ── Change Password ─────────────────────────────────────
            _buildSectionHeader(
              theme,
              icon: Icons.lock_outline,
              title: 'Change Password',
            ),
            const SizedBox(height: 4),
            Text(
              'Leave blank if you don\'t want to change your password.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            _buildPasswordForm(theme),
            const SizedBox(height: 28),

            // ── Account Actions ─────────────────────────────────────
            _buildSectionHeader(
              theme,
              icon: Icons.settings_outlined,
              title: 'Account',
            ),
            const SizedBox(height: 12),
            _buildAccountActions(theme),
            const SizedBox(height: 16),
            _buildSignOutButton(theme),
          ],
        ),
      ),
    );
  }

  // ── Avatar section ────────────────────────────────────────────────

  Widget _buildAvatarSection(ThemeData theme) {
    return Consumer<AuthProvider>(
      builder: (context, auth, _) {
        final photoURL =
            auth.user?.photoURL ?? auth.firebaseUser?.photoURL ?? '';
        final name = auth.user?.name ?? auth.firebaseUser?.displayName ?? '';

        return Center(
          child: Column(
            children: [
              GestureDetector(
                onTap: _uploadingPhoto ? null : _pickAndUploadPhoto,
                child: Stack(
                  children: [
                    CircleAvatar(
                      radius: 48,
                      backgroundColor:
                          AppColors.primary.withValues(alpha: 0.1),
                      backgroundImage: photoURL.isEmpty
                          ? null
                          : CachedNetworkImageProvider(photoURL),
                      child: photoURL.isEmpty
                          ? Text(
                              Formatters.initialOf(name),
                              style: const TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            )
                          : null,
                    ),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: const BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                        ),
                        child: _uploadingPhoto
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(
                                Icons.camera_alt,
                                size: 16,
                                color: Colors.white,
                              ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: _uploadingPhoto ? null : _pickAndUploadPhoto,
                child: const Text('Change Photo'),
              ),
            ],
          ),
        );
      },
    );
  }

  // ── Section header ────────────────────────────────────────────────

  Widget _buildSectionHeader(
    ThemeData theme, {
    required IconData icon,
    required String title,
  }) {
    return Row(
      children: [
        Icon(icon, size: 20, color: AppColors.primary),
        const SizedBox(width: 8),
        Text(
          title,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }

  // ── Profile form ──────────────────────────────────────────────────

  Widget _buildProfileForm(ThemeData theme) {
    return Form(
      key: _profileKey,
      child: Column(
        children: [
          _field(
            controller: _name,
            label: 'Full Name',
            hint: 'Your display name',
            icon: Icons.person_outline,
            validator: Validators.name,
            keyboardType: TextInputType.name,
          ),
          const SizedBox(height: 12),
          _field(
            controller: _phone,
            label: 'Phone Number',
            hint: '+92 3XX XXXXXXX',
            icon: Icons.phone_outlined,
            validator: Validators.phone,
            keyboardType: TextInputType.phone,
          ),
          const SizedBox(height: 12),
          _field(
            controller: _email,
            label: 'Email',
            icon: Icons.mail_outline,
            enabled: false,
            helperText: 'Email cannot be changed',
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton(
              onPressed: _savingProfile || !_hasProfileChanges
                  ? null
                  : _saveProfile,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                disabledBackgroundColor:
                    AppColors.primary.withValues(alpha: 0.4),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _savingProfile
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: Colors.white,
                      ),
                    )
                  : const Text(
                      AppStrings.save,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Password form ─────────────────────────────────────────────────

  Widget _buildPasswordForm(ThemeData theme) {
    return Form(
      key: _passwordKey,
      child: Column(
        children: [
          _field(
            controller: _currentPassword,
            label: 'Current Password',
            icon: Icons.lock_outline,
            obscure: _obscureCurrent,
            validator: Validators.password,
            keyboardType: TextInputType.visiblePassword,
            suffixIcon: IconButton(
              onPressed: () =>
                  setState(() => _obscureCurrent = !_obscureCurrent),
              icon: Icon(
                _obscureCurrent ? Icons.visibility_off : Icons.visibility,
                size: 20,
              ),
            ),
          ),
          const SizedBox(height: 12),
          _field(
            controller: _newPassword,
            label: 'New Password',
            icon: Icons.lock_reset,
            obscure: _obscureNew,
            validator: Validators.password,
            keyboardType: TextInputType.visiblePassword,
            suffixIcon: IconButton(
              onPressed: () =>
                  setState(() => _obscureNew = !_obscureNew),
              icon: Icon(
                _obscureNew ? Icons.visibility_off : Icons.visibility,
                size: 20,
              ),
            ),
          ),
          const SizedBox(height: 12),
          _field(
            controller: _confirmPassword,
            label: 'Confirm New Password',
            icon: Icons.lock_outline,
            obscure: _obscureConfirm,
            validator: (v) =>
                Validators.confirmPassword(v, _newPassword.text),
            keyboardType: TextInputType.visiblePassword,
            textInputAction: TextInputAction.done,
            suffixIcon: IconButton(
              onPressed: () =>
                  setState(() => _obscureConfirm = !_obscureConfirm),
              icon: Icon(
                _obscureConfirm ? Icons.visibility_off : Icons.visibility,
                size: 20,
              ),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: OutlinedButton(
              onPressed: _changingPassword ? null : _changePassword,
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: AppColors.primary),
                foregroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _changingPassword
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: AppColors.primary,
                      ),
                    )
                  : const Text(
                      'Update Password',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Account actions ───────────────────────────────────────────────

  Widget _buildAccountActions(ThemeData theme) {
    return Column(
      children: [
        _actionTile(
          context,
          icon: Icons.receipt_long_outlined,
          title: AppStrings.myOrders,
          route: AppRoutes.myOrders,
        ),
        const SizedBox(height: 8),
        _actionTile(
          context,
          icon: Icons.location_on_outlined,
          title: AppStrings.myAddresses,
          route: AppRoutes.addresses,
        ),
        const SizedBox(height: 8),
        _actionTile(
          context,
          icon: Icons.notifications_outlined,
          title: AppStrings.notifications,
          route: AppRoutes.notifications,
        ),
      ],
    );
  }

  Widget _actionTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String route,
  }) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.of(context).pushNamed(route),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: theme.dividerColor),
          ),
          child: Row(
            children: [
              Icon(icon, size: 20, color: AppColors.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Icon(
                Icons.chevron_right,
                size: 20,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Sign out ──────────────────────────────────────────────────────

  Widget _buildSignOutButton(ThemeData theme) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: OutlinedButton.icon(
        onPressed: _signOut,
        icon: const Icon(Icons.logout, size: 20),
        label: const Text(
          AppStrings.logout,
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.error,
          side: BorderSide(color: AppColors.error.withValues(alpha: 0.4)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  // ── Reusable field ────────────────────────────────────────────────

  Widget _field({
    required TextEditingController controller,
    required String label,
    String? hint,
    required IconData icon,
    bool enabled = true,
    bool obscure = false,
    String? helperText,
    String? Function(String?)? validator,
    TextInputType? keyboardType,
    TextInputAction? textInputAction,
    Widget? suffixIcon,
  }) {
    return TextFormField(
      controller: controller,
      enabled: enabled,
      obscureText: obscure,
      validator: validator,
      keyboardType: keyboardType,
      textInputAction: textInputAction ?? TextInputAction.next,
      style: const TextStyle(fontSize: 14, height: 1.4),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon, size: 20),
        suffixIcon: suffixIcon,
        helperText: helperText,
        helperStyle: TextStyle(
          fontSize: 12,
          color: enabled ? AppColors.textSecondary : AppColors.textSecondary,
        ),
        filled: true,
        fillColor: enabled
            ? Theme.of(context)
                .colorScheme
                .surfaceContainerHighest
                .withValues(alpha: 0.3)
            : Theme.of(context).colorScheme.surfaceContainerHighest
                .withValues(alpha: 0.15),
        isDense: true,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:
              const BorderSide(color: AppColors.primary, width: 1.5),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: Theme.of(context)
                .colorScheme
                .outlineVariant
                .withValues(alpha: 0.5),
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:
              const BorderSide(color: AppColors.error, width: 1.5),
        ),
      ),
    );
  }
}
