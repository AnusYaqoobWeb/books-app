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

/// Profile header, navigation tiles and admin panel entry.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.profile),
        actions: [
          IconButton(
            onPressed: () => Navigator.of(context).pushNamed(AppRoutes.settings),
            icon: const Icon(Icons.settings_outlined),
            tooltip: AppStrings.settings,
          ),
        ],
      ),
      body: Consumer<AuthProvider>(
        builder: (context, auth, _) {
          if (!auth.isLoggedIn) {
            return _SignedOutView();
          }
          if (!auth.profileLoaded) {
            return const Center(child: CircularProgressIndicator());
          }
          return _SignedInView();
        },
      ),
    );
  }
}

class _SignedOutView extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Spacer(),
        Container(
          width: 110,
          height: 110,
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.08),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.person_outline,
            size: 52,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'You\'re signed out',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        const Text(
          'Sign in to track orders, save wishlists and more.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.grey),
        ),
        const Spacer(),
        Padding(
          padding: const EdgeInsets.all(24),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () =>
                  Navigator.of(context).pushNamed(AppRoutes.login),
              child: const Text(AppStrings.login),
            ),
          ),
        ),
      ],
    );
  }
}

class _SignedInView extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    final name = user?.name ?? auth.firebaseUser?.displayName ?? 'Book Lover';
    final email = user?.email ?? auth.firebaseUser?.email ?? '';

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _UserHeader(name: name, email: email),
        const SizedBox(height: 20),
        _menuTile(
          context,
          icon: Icons.receipt_long_outlined,
          title: AppStrings.myOrders,
          route: AppRoutes.myOrders,
        ),
        _menuTile(
          context,
          icon: Icons.location_on_outlined,
          title: AppStrings.myAddresses,
          route: AppRoutes.addresses,
        ),
        _menuTile(
          context,
          icon: Icons.credit_card,
          title: AppStrings.paymentMethods,
          route: AppRoutes.payments,
        ),
        _menuTile(
          context,
          icon: Icons.favorite_outline,
          title: AppStrings.wishlist,
          route: AppRoutes.wishlist,
        ),
        _menuTile(
          context,
          icon: Icons.notifications_outlined,
          title: AppStrings.notifications,
          route: AppRoutes.notifications,
        ),
        _menuTile(
          context,
          icon: Icons.edit_outlined,
          title: AppStrings.editProfile,
          route: AppRoutes.editProfile,
        ),
        if (auth.isAdmin)
          _menuTile(
            context,
            icon: Icons.admin_panel_settings_outlined,
            title: AppStrings.adminPanel,
            route: AppRoutes.adminDashboard,
            highlight: true,
          ),
        const SizedBox(height: 24),
        Center(
          child: Text(
            'Version ${AppStrings.version.split(' ').last}',
            style: TextStyle(
              fontSize: 12,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }

  Widget _menuTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String route,
    bool highlight = false,
  }) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: highlight
            ? AppColors.accent.withValues(alpha: 0.15)
            : theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        child: ListTile(
          minTileHeight: 56,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: theme.dividerColor),
          ),
          leading: Icon(
            icon,
            color: highlight ? AppColors.accentDark : AppColors.primary,
          ),
          title: Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.of(context).pushNamed(route),
        ),
      ),
    );
  }
}

class _UserHeader extends StatelessWidget {
  const _UserHeader({required this.name, required this.email});

  final String name;
  final String email;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final photoURL = auth.user?.photoURL ?? auth.firebaseUser?.photoURL ?? '';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, AppColors.primaryDark],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => _pickAvatar(context),
            child: Stack(
              children: [
                CircleAvatar(
                  radius: 34,
                  backgroundColor: Colors.white.withValues(alpha: 0.15),
                  backgroundImage: photoURL.isEmpty
                      ? null
                      : CachedNetworkImageProvider(photoURL),
                  child: photoURL.isEmpty
                      ? Text(
                          Formatters.initialOf(name),
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        )
                      : null,
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    padding: const EdgeInsets.all(5),
                    decoration: const BoxDecoration(
                      color: AppColors.accent,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.camera_alt,
                      size: 13,
                      color: Colors.black87,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
                if (!auth.isEmailVerified)
                  const SizedBox(height: 6),
                if (!auth.isEmailVerified)
                  InkWell(
                    onTap: () => auth.resendVerificationEmail(),
                    child: const Text(
                      'Verify email →',
                      style: TextStyle(
                        color: AppColors.accent,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickAvatar(BuildContext context) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 80,
    );
    if (picked == null) return;
    if (!context.mounted) return;
    final auth = context.read<AuthProvider>();
    final cloudinary = context.read<CloudinaryService>();
    final uid = auth.firebaseUser?.uid;
    if (uid == null) return;
    try {
      final url = await cloudinary.uploadImage(File(picked.path));
      await auth.updateProfile(photoURL: url);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile photo updated.')),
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
}