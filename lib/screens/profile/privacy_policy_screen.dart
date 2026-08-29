import 'package:flutter/material.dart';

import '../../config/constants.dart';
import '../../utils/formatters.dart';

/// Professional Privacy Policy screen.
class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.privacyPolicy),
        elevation: 0,
        scrolledUnderElevation: 1,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header ──────────────────────────────────────────────
              Text(
                'Privacy Policy',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  height: 1.2,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Last updated: ${Formatters.dateMonthYear(DateTime.now())}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 24),

              // ── Section 1: Introduction ─────────────────────────────
              _PolicySection(
                theme: theme,
                number: '1',
                title: 'Introduction',
                content:
                    'This Privacy Policy describes how the BookStore application '
                    '("we", "our", or "the App") handles information when you use '
                    'our mobile bookstore application. By using the App, you agree '
                    'to the collection and use of information in accordance with this '
                    'policy.',
              ),

              // ── Section 2: Information We Collect ───────────────────
              _PolicySection(
                theme: theme,
                number: '2',
                title: 'Information We Collect',
                content:
                    'We collect only the information necessary to provide the '
                    'bookstore functionality:',
                children: [
                  _BulletPoint(
                    'Account Information: Email address, password (hashed by Firebase Auth), '
                    'and display name provided during registration.',
                  ),
                  _BulletPoint(
                    'Profile Information: Optional phone number, profile photo, and shipping '
                    'addresses you choose to add.',
                  ),
                  _BulletPoint(
                    'Order Information: Order history including items purchased, quantities, '
                    'prices, shipping addresses, payment method type (card/COD), and order status.',
                  ),
                  _BulletPoint(
                    'Cart & Wishlist Information: Books added to your cart or wishlist, '
                    'quantities, and saved preferences.',
                  ),
                  _BulletPoint(
                    'Reviews & Ratings: Reviews you submit (rating, text, timestamp) and '
                    'review likes, associated with your account.',
                  ),
                  _BulletPoint(
                    'Uploaded Images: Book cover images (admin), author images (admin), '
                    'and profile photos uploaded via Cloudinary.',
                  ),
                  _BulletPoint(
                    'Application Preferences: Theme mode (light/dark), notification preferences, '
                    'and recent searches stored locally.',
                  ),
                ],
              ),

              // ── Section 3: How We Use Information ───────────────────
              _PolicySection(
                theme: theme,
                number: '3',
                title: 'How We Use Information',
                content:
                    'The information we collect is used solely for the following purposes:',
                children: [
                  _BulletPoint(
                    'Account Authentication: Verifying your identity and securing your account '
                    'via Firebase Authentication.',
                  ),
                  _BulletPoint(
                    'Order Processing: Creating, fulfilling, and tracking your orders; '
                    'calculating totals, tax, and delivery fees.',
                  ),
                  _BulletPoint(
                    'Cart & Wishlist Management: Persisting your selections across sessions '
                    'and devices.',
                  ),
                  _BulletPoint(
                    'Reviews & Community: Displaying your reviews and ratings to help other '
                    'users make informed decisions.',
                  ),
                  _BulletPoint(
                    'Application Functionality: Providing core features such as search, '
                    'categories, author profiles, and personalized recommendations.',
                  ),
                  _BulletPoint(
                    'Reliability & Improvement: Monitoring crashes, performance, and usage '
                    'patterns to improve stability and user experience.',
                  ),
                ],
              ),

              // ── Section 4: Firebase ──────────────────────────────────
              _PolicySection(
                theme: theme,
                number: '4',
                title: 'Firebase',
                content:
                    'The App uses Google Firebase services for core backend functionality:',
                children: [
                  _BulletPoint(
                    'Firebase Authentication: Handles user registration, sign-in (email/password '
                    'and Google), password reset, and secure token management. Firebase stores '
                    'hashed passwords and authentication metadata.',
                  ),
                  _BulletPoint(
                    'Cloud Firestore: Stores user profiles, orders, carts, wishlists, reviews, '
                    'books, authors, categories, and application settings. Data is structured '
                    'per-user where applicable, with security rules restricting access.',
                  ),
                  _BulletPoint(
                    'Firebase Cloud Messaging (optional): Used for order status notifications '
                    'if you enable notification permissions.',
                  ),
                ],
              ),

              // ── Section 5: Cloudinary ────────────────────────────────
              _PolicySection(
                theme: theme,
                number: '5',
                title: 'Cloudinary',
                content:
                    'Cloudinary is used as the image management platform for the App:',
                children: [
                  _BulletPoint(
                    'Image Upload: Book covers, author images, and profile photos are uploaded '
                    'to Cloudinary via an unsigned upload preset. No API secret is stored in the '
                    'client.',
                  ),
                  _BulletPoint(
                    'Image Optimization: Cloudinary automatically delivers optimized images '
                    '(WebP/AVIF, appropriate dimensions, quality compression) via its CDN.',
                  ),
                  _BulletPoint(
                    'Storage: Uploaded images are stored on Cloudinary\'s infrastructure. The '
                    'App only stores the secure delivery URLs in Firestore.',
                  ),
                ],
              ),

              // ── Section 6: Data Security ────────────────────────────
              _PolicySection(
                theme: theme,
                number: '6',
                title: 'Data Security',
                content:
                    'We implement reasonable technical measures to protect your information:',
                footer:
                    'No internet-based service can guarantee absolute security. While we strive '
                    'to protect your data, you acknowledge that transmission and storage carry '
                    'inherent risks.',
                children: [
                  _BulletPoint(
                    'Authentication: Passwords are never stored in plaintext; Firebase Auth '
                    'handles secure hashing.',
                  ),
                  _BulletPoint(
                    'Transport Security: All network communication uses HTTPS/TLS.',
                  ),
                  _BulletPoint(
                    'Access Control: Firestore security rules restrict data access to the '
                    'authenticated user\'s own documents (carts, orders, wishlist, profile) '
                    'and admin-only collections.',
                  ),
                  _BulletPoint(
                    'Image Uploads: Cloudinary unsigned uploads are scoped to a specific preset '
                    'without exposing API secrets.',
                  ),
                ],
              ),

              // ── Section 7: Data Retention ───────────────────────────
              _PolicySection(
                theme: theme,
                number: '7',
                title: 'Data Retention',
                content:
                    'We retain your information for as long as your account is active and '
                    'as needed to provide the App\'s functionality:',
                children: [
                  _BulletPoint(
                    'Account Data: Retained while your account exists. Deleted when you use '
                    'the Delete Account function.',
                  ),
                  _BulletPoint(
                    'Orders: Retained indefinitely to maintain purchase history and support '
                    'returns/refunds unless you delete your account.',
                  ),
                  _BulletPoint(
                    'Cart & Wishlist: Retained while active; cleared upon order completion '
                    '(cart) or manual removal (wishlist).',
                  ),
                  _BulletPoint(
                    'Reviews: Retained while the associated book exists unless you delete your '
                    'review or account.',
                  ),
                  _BulletPoint(
                    'Uploaded Images: Stored on Cloudinary until manually deleted or account '
                    'deletion triggers cleanup.',
                  ),
                  _BulletPoint(
                    'Local Preferences: Theme mode, notification settings, and recent searches '
                    'persist in local device storage until cleared or app uninstall.',
                  ),
                ],
              ),

              // ── Section 8: Account Deletion ─────────────────────────
              _PolicySection(
                theme: theme,
                number: '8',
                title: 'Account Deletion',
                content:
                    'You may permanently delete your account at any time from Settings → '
                    'Delete Account. This action requires password confirmation for security.',
                footer:
                    'Note: Some data (orders, reviews) may be retained for legitimate business '
                    'purposes such as transaction records, fraud prevention, and legal compliance. '
                    'The Delete Account function removes your active account and personal profile '
                    'data as described above.',
                children: [
                  _BulletPoint(
                    'Firebase Auth: The user account is deleted from Firebase Authentication.',
                  ),
                  _BulletPoint(
                    'Firestore: Your user document (profile, addresses, payment methods, '
                    'wishlist) is deleted. Your cart document is cleared.',
                  ),
                  _BulletPoint(
                    'Orders: Order documents are NOT automatically deleted; they remain in '
                    'the system for business records but are no longer linked to an active '
                    'user account for display in My Orders.',
                  ),
                  _BulletPoint(
                    'Reviews: Your reviews remain published but are anonymized (display name '
                    'shows as "Deleted User" or similar).',
                  ),
                  _BulletPoint(
                    'Uploaded Images: Profile photos on Cloudinary are not automatically '
                    'deleted; you may request removal by contacting the administrator.',
                  ),
                ],
              ),

              // ── Section 9: Children's Privacy ───────────────────────
              _PolicySection(
                theme: theme,
                number: '9',
                title: 'Children\'s Privacy',
                content:
                    'The App is not directed to children under 13 (or the applicable age '
                    'of digital consent in your jurisdiction). We do not knowingly collect '
                    'personal information from children. If you are a parent or guardian and '
                    'believe your child has provided personal information, please contact the '
                    'application administrator to request deletion.',
                children: [],
              ),

              // ── Section 10: Changes to This Policy ──────────────────
              _PolicySection(
                theme: theme,
                number: '10',
                title: 'Changes to This Policy',
                content:
                    'We may update this Privacy Policy when the App\'s functionality changes '
                    'or to reflect improvements in data handling. The "Last updated" date at '
                    'the top of this page will be revised. Continued use of the App after '
                    'changes constitutes acceptance of the updated policy.',
                children: [],
              ),

              // ── Section 11: Contact ─────────────────────────────────
              _PolicySection(
                theme: theme,
                number: '11',
                title: 'Contact',
                content:
                    'For questions regarding this policy, please contact the application '
                    'administrator.',
                footer:
                    'This policy applies to the BookStore mobile application only. Third-party '
                    'services (Firebase, Cloudinary) have their own privacy policies.',
                children: [],
              ),

              const SizedBox(height: 16),
              Divider(color: theme.dividerColor.withValues(alpha: 0.5)),
              const SizedBox(height: 8),
              Center(
                child: Text(
                  'BookStore · ${AppStrings.version}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PolicySection extends StatelessWidget {
  const _PolicySection({
    required this.theme,
    required this.number,
    required this.title,
    required this.content,
    this.footer,
    this.children = const [],
  });

  final ThemeData theme;
  final String number;
  final String title;
  final String content;
  final String? footer;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              alignment: Alignment.center,
              child: Text(
                number,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  height: 1.3,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          content,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            height: 1.6,
          ),
        ),
        if (children.isNotEmpty) ...[
          const SizedBox(height: 10),
          ...children,
        ],
        if (footer != null) ...[
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.warning.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: AppColors.warning.withValues(alpha: 0.3),
              ),
            ),
            child: Text(
              footer!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.warning,
                height: 1.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
        const SizedBox(height: 24),
      ],
    );
  }
}

class _BulletPoint extends StatelessWidget {
  const _BulletPoint(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(left: 16, top: 6, bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 6),
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.6),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}