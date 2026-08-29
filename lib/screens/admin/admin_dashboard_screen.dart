import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/constants.dart';
import '../../services/firestore_service.dart';
import '../../utils/formatters.dart';
import 'admin_guard.dart';

/// Admin dashboard: live stat cards + quick actions.
class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AdminGuard(
      child: Scaffold(
        appBar: AppBar(title: const Text('Admin Dashboard')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _statsGrid(context),
            const SizedBox(height: 24),
            Text(
              'Quick actions',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 12),
            _actionCard(
              context,
              icon: Icons.add_box_outlined,
              title: 'Add Book',
              subtitle: 'Upload a cover and publish a new title',
              onTap: () => Navigator.of(context).pushNamed(AppRoutes.addBook),
            ),
            _actionCard(
              context,
              icon: Icons.menu_book_outlined,
              title: 'Manage Books',
              subtitle: 'Edit, flag bestsellers and delete titles',
              onTap: () => Navigator.of(context).pushNamed(AppRoutes.adminBooks),
            ),
            _actionCard(
              context,
              icon: Icons.people_outline,
              title: AppStrings.manageAuthors,
              subtitle: 'Add, edit or remove authors',
              onTap: () => Navigator.of(context).pushNamed(AppRoutes.adminAuthors),
            ),
            _actionCard(
              context,
              icon: Icons.category_outlined,
              title: 'Manage Categories',
              subtitle: 'Add, edit or remove genre categories',
              onTap: () =>
                  Navigator.of(context).pushNamed(AppRoutes.adminCategories),
            ),
            _actionCard(
              context,
              icon: Icons.receipt_long_outlined,
              title: 'Manage Orders',
              subtitle: 'Update statuses and search by order ID',
              onTap: () =>
                  Navigator.of(context).pushNamed(AppRoutes.adminOrders),
            ),
            _actionCard(
              context,
              icon: Icons.group_outlined,
              title: 'Manage Users',
              subtitle: 'View registered users and their details',
              onTap: () =>
                  Navigator.of(context).pushNamed(AppRoutes.adminUsers),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  Widget _statsGrid(BuildContext context) {
    final fs = context.read<FirestoreService>();
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.35,
      children: [
        _statCard(
          icon: Icons.menu_book,
          color: AppColors.primary,
          label: 'Total Books',
          stream: fs.streamBookCount(),
        ),
        _statCard(
          icon: Icons.group,
          color: AppColors.statusConfirmed,
          label: 'Total Users',
          stream: fs.streamUserCount(),
        ),
        _statCard(
          icon: Icons.receipt_long,
          color: AppColors.statusShipped,
          label: 'Total Orders',
          stream: fs.streamOrderCount(),
        ),
        _statCard(
          icon: Icons.payments_outlined,
          color: AppColors.success,
          label: 'Total Revenue',
          stream: fs.streamTotalRevenue(),
          currency: true,
        ),
      ],
    );
  }

  Widget _statCard({
    required IconData icon,
    required Color color,
    required String label,
    required Stream<num> stream,
    bool currency = false,
  }) {
    return StreamBuilder<num>(
      stream: stream,
      builder: (context, snap) {
        final String value;
        if (snap.hasError) {
          value = '—';
        } else if (!snap.hasData) {
          value = '…';
        } else {
          value = currency
              ? Formatters.priceCompact(snap.data!.toDouble())
              : '${snap.data}';
        }
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Theme.of(context).dividerColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 20, color: color),
              ),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              Text(
                label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _actionCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        child: ListTile(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: theme.dividerColor),
          ),
          leading: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: AppColors.primary),
          ),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Text(subtitle),
          trailing: const Icon(Icons.chevron_right),
          onTap: onTap,
        ),
      ),
    );
  }

}