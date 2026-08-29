import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/constants.dart';
import '../../models/order.dart' as app_order;
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/firestore_service.dart';
import '../../utils/formatters.dart';
import 'admin_guard.dart';

/// Admin user management: real-time Firestore user list with
/// status filters, search, and detailed user management actions.
class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  String _query = '';
  String _statusFilter = 'all';

  @override
  Widget build(BuildContext context) {
    return AdminGuard(
      child: Scaffold(
        appBar: AppBar(title: const Text('Manage Users')),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: TextField(
                onChanged: (v) => setState(() => _query = v.toLowerCase()),
                decoration: InputDecoration(
                  hintText: 'Search by name, email or phone\u2026',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          onPressed: () => setState(() => _query = ''),
                          icon: const Icon(Icons.close),
                        )
                      : null,
                ),
              ),
            ),
            _filterChips(),
            Expanded(child: _userList()),
          ],
        ),
      ),
    );
  }

  Widget _filterChips() {
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          _chip('all', 'All'),
          _chip('active', 'Active'),
          _chip('suspended', 'Suspended'),
          _chip('banned', 'Banned'),
          _chip('admins', 'Admins'),
        ],
      ),
    );
  }

  Widget _chip(String value, String label) {
    final selected = _statusFilter == value;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(
          label,
          style: TextStyle(
            color: selected
                ? Colors.white
                : isDark
                    ? Colors.white
                    : AppColors.textPrimary,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
        selected: selected,
        onSelected: (_) => setState(() => _statusFilter = value),
        selectedColor: isDark
            ? Theme.of(context).colorScheme.primary
            : AppColors.primary,
        checkmarkColor: Colors.white,
        backgroundColor:
            isDark ? const Color(0xFF2A2A2A) : null,
        side: isDark
            ? BorderSide(
                color: selected
                    ? Theme.of(context).colorScheme.primary
                    : AppColors.outlineDark)
            : null,
      ),
    );
  }

  Widget _userList() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection(Collections.users)
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline,
                      size: 48, color: AppColors.error),
                  const SizedBox(height: 12),
                  Text(
                    'Failed to load users. Check permissions.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ],
              ),
            ),
          );
        }
        final docs = snap.data?.docs ?? [];
        if (docs.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.group_outlined,
                    size: 64, color: AppColors.textSecondary),
                const SizedBox(height: 16),
                Text(
                  'No users yet',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Users will appear here after they register.',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              ],
            ),
          );
        }

        var users = docs
            .map((d) => AppUser.fromMap(d.id, d.data()))
            .toList();

        // Search filter
        if (_query.isNotEmpty) {
          users = users
              .where((u) =>
                  u.name.toLowerCase().contains(_query) ||
                  u.email.toLowerCase().contains(_query) ||
                  u.phone.toLowerCase().contains(_query))
              .toList();
        }

        // Status filter
        if (_statusFilter == 'active') {
          users = users.where((u) => u.isActive && !u.isAdmin).toList();
        } else if (_statusFilter == 'suspended') {
          users = users.where((u) => u.isSuspended).toList();
        } else if (_statusFilter == 'banned') {
          users = users.where((u) => u.isBanned).toList();
        } else if (_statusFilter == 'admins') {
          users = users.where((u) => u.isAdmin).toList();
        }

        if (users.isEmpty) {
          return const Center(child: Text('No matching users found.'));
        }

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: users.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, i) => _UserTile(
            user: users[i],
            onTap: () => _showUserDetails(users[i]),
          ),
        );
      },
    );
  }

  void _showUserDetails(AppUser user) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _UserDetailsSheet(user: user),
    );
  }
}

// =============================================================================
// User Tile
// =============================================================================

class _UserTile extends StatelessWidget {
  const _UserTile({required this.user, required this.onTap});

  final AppUser user;
  final VoidCallback onTap;

  Color _statusColor(BuildContext context) {
    if (user.isAdmin) return AppColors.accent;
    if (user.isBanned) return AppColors.error;
    if (user.isSuspended) return AppColors.warning;
    return AppColors.success;
  }

  String _statusLabel() {
    if (user.isAdmin) return 'Admin';
    if (user.isBanned) return 'Banned';
    if (user.isSuspended) return 'Suspended';
    return 'Active';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final statusColor = _statusColor(context);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: theme.dividerColor),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: AppColors.primary.withValues(alpha: 0.1),
              backgroundImage: user.photoURL.isNotEmpty
                  ? NetworkImage(user.photoURL)
                  : null,
              child: user.photoURL.isEmpty
                  ? Text(
                      Formatters.initialOf(user.name),
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          user.name.isNotEmpty ? user.name : 'Unknown',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _StatusBadge(
                        color: statusColor,
                        label: _statusLabel(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    user.email,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  if (user.createdAt != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      'Joined ${Formatters.date(user.createdAt!)}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Icon(
              Icons.chevron_right,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// Status Badge
// =============================================================================

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

// =============================================================================
// User Details Sheet
// =============================================================================

class _UserDetailsSheet extends StatefulWidget {
  const _UserDetailsSheet({required this.user});

  final AppUser user;

  @override
  State<_UserDetailsSheet> createState() => _UserDetailsSheetState();
}

class _UserDetailsSheetState extends State<_UserDetailsSheet> {
  late Stream<AppUser?> _userStream;
  List<app_order.Order> _orders = [];
  bool _ordersLoaded = false;

  AppUser get _user => widget.user;
  bool get _isSelf =>
      context.read<AuthProvider>().user?.uid == _user.uid;

  @override
  void initState() {
    super.initState();
    _userStream =
        context.read<FirestoreService>().streamUser(_user.uid);
    _loadOrderStats();
  }

  Future<void> _loadOrderStats() async {
    final fs = context.read<FirestoreService>();
    final orders = await fs
        .streamUserOrders(_user.uid)
        .first;
    if (mounted) {
      setState(() {
        _orders = orders;
        _ordersLoaded = true;
      });
    }
  }

  int _countByStatus(String status) =>
      _orders.where((o) => o.status == status).length;

  double _totalSpent() => _orders
      .where((o) => o.status != OrderStatus.cancelled)
      .fold(0.0, (a, b) => a + b.totalAmount);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return StreamBuilder<AppUser?>(
          stream: _userStream,
          builder: (context, snapshot) {
            final user = snapshot.data ?? _user;

            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: Column(
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: theme.dividerColor,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'User Details',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: ListView(
                      controller: scrollController,
                      children: [
                        // Profile section
                        _sectionHeader(theme, 'PROFILE'),
                        const SizedBox(height: 8),
                        _profileCard(theme, user),
                        const SizedBox(height: 20),

                        // Account status
                        _sectionHeader(theme, 'ACCOUNT STATUS'),
                        const SizedBox(height: 8),
                        _statusCard(theme, user),
                        const SizedBox(height: 20),

                        // Activity summary
                        _sectionHeader(theme, 'ACCOUNT ACTIVITY'),
                        const SizedBox(height: 8),
                        _activityCard(theme, user),
                        const SizedBox(height: 20),

                        // Actions
                        if (!_isSelf && !user.isAdmin) ...[
                          _sectionHeader(theme, 'ACTIONS'),
                          const SizedBox(height: 8),
                          _actionsCard(theme, user),
                          const SizedBox(height: 20),
                        ],
                        if (_isSelf) ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.accent.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.info_outline,
                                    size: 18, color: AppColors.accentDark),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'This is your account. User management actions are not available for your own account.',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: AppColors.accentDark,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        if (user.isAdmin && !_isSelf) ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.accent.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.shield_outlined,
                                    size: 18, color: AppColors.accentDark),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Admin accounts are protected from standard user management actions.',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: AppColors.accentDark,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _sectionHeader(ThemeData theme, String title) {
    return Text(
      title,
      style: theme.textTheme.labelSmall?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
        fontWeight: FontWeight.w600,
        letterSpacing: 1,
      ),
    );
  }

  Widget _profileCard(ThemeData theme, AppUser user) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        children: [
          CircleAvatar(
            radius: 32,
            backgroundColor: AppColors.primary.withValues(alpha: 0.1),
            backgroundImage: user.photoURL.isNotEmpty
                ? NetworkImage(user.photoURL)
                : null,
            child: user.photoURL.isEmpty
                ? Text(
                    Formatters.initialOf(user.name),
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                      fontSize: 20,
                    ),
                  )
                : null,
          ),
          const SizedBox(height: 12),
          Text(
            user.name.isNotEmpty ? user.name : 'Unknown',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            user.email,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          if (user.phone.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              user.phone,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          if (user.createdAt != null) ...[
            const SizedBox(height: 4),
            Text(
              'Joined ${Formatters.date(user.createdAt!)}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontSize: 11,
              ),
            ),
          ],
          if (user.isAdmin) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.accent.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'Admin',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.accentDark,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _statusCard(ThemeData theme, AppUser user) {
    final statusColor = user.isBanned
        ? AppColors.error
        : user.isSuspended
            ? AppColors.warning
            : AppColors.success;
    final statusLabel = user.isBanned
        ? 'Banned'
        : user.isSuspended
            ? 'Suspended'
            : 'Active';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.circle, size: 12, color: statusColor),
              const SizedBox(width: 8),
              Text(
                statusLabel,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: statusColor,
                ),
              ),
            ],
          ),
          if (user.statusChangedAt != null) ...[
            const SizedBox(height: 8),
            Text(
              'Changed ${Formatters.dateTime(user.statusChangedAt!)}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontSize: 11,
              ),
            ),
          ],
          if (user.statusReason != null &&
              user.statusReason!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest
                    .withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Reason: ${user.statusReason}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontSize: 11,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _activityCard(ThemeData theme, AppUser user) {
    if (!_ordersLoaded) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: theme.dividerColor),
        ),
        child: const Center(
          child: Padding(
            padding: EdgeInsets.all(8),
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }

    final total = _orders.length;
    final completed = _countByStatus(OrderStatus.delivered);
    final pending = _countByStatus(OrderStatus.pending) +
        _countByStatus(OrderStatus.confirmed) +
        _countByStatus(OrderStatus.shipped);
    final cancelled = _countByStatus(OrderStatus.cancelled);
    final spent = _totalSpent();
    final highCancellation =
        total > 2 && cancelled / total > 0.5;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _statItem(theme, 'Total', '$total'),
              const SizedBox(width: 16),
              _statItem(theme, 'Completed', '$completed'),
              const SizedBox(width: 16),
              _statItem(theme, 'Pending', '$pending'),
              const SizedBox(width: 16),
              _statItem(theme, 'Cancelled', '$cancelled'),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Total Spent: ${Formatters.price(spent)}',
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          if (highCancellation) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.warning.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.warning_amber_rounded,
                      size: 16, color: AppColors.warning),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'High cancellation activity',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.accentDark,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => _viewOrders(user),
              icon: const Icon(Icons.receipt_long_outlined, size: 18),
              label: const Text('View Orders'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statItem(ThemeData theme, String label, String value) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontSize: 10,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _actionsCard(ThemeData theme, AppUser user) {
    final isSuspended = user.isSuspended;
    final isBanned = user.isBanned;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        children: [
          if (isBanned || isSuspended)
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _confirmStatusChange(
                  user,
                  AppUser.statusActive,
                  'Reactivate Account',
                  'This will restore full access for this user.',
                  'Reactivate',
                ),
                icon: const Icon(Icons.check_circle_outline, size: 18),
                label: const Text('Reactivate Account'),
              ),
            ),
          if (isBanned || isSuspended) const SizedBox(height: 8),
          if (!isBanned)
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _showSuspendDialog(user),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.warning,
                  side: const BorderSide(color: AppColors.warning),
                ),
                icon: const Icon(Icons.pause_circle_outline, size: 18),
                label: const Text('Suspend Account'),
              ),
            ),
          if (!isBanned) const SizedBox(height: 8),
          if (!isSuspended)
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _showBanDialog(user),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.error,
                  side: const BorderSide(color: AppColors.error),
                ),
                icon: const Icon(Icons.block, size: 18),
                label: const Text('Ban Account'),
              ),
            ),
          if (!isSuspended) const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => _confirmDelete(user),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.error,
                side: const BorderSide(color: AppColors.error),
              ),
              icon: const Icon(Icons.delete_outline, size: 18),
              label: const Text('Delete Account'),
            ),
          ),
        ],
      ),
    );
  }

  void _viewOrders(AppUser user) {
    Navigator.of(context).pop(); // Close details sheet
    Navigator.of(context).pushNamed(
      AppRoutes.adminOrders,
      arguments: {
        'userId': user.uid,
        'userName': user.name.isNotEmpty ? user.name : user.email,
      },
    );
  }

  // ---------------------------------------------------------------------------
  // Status change dialogs
  // ---------------------------------------------------------------------------

  void _showSuspendDialog(AppUser user) {
    final reasonCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Suspend User?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'This will temporarily prevent ${user.name.isNotEmpty ? user.name : user.email} from placing new orders.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: reasonCtrl,
              decoration: const InputDecoration(
                labelText: 'Reason (optional)',
                hintText: 'e.g. Repeated fake orders',
              ),
              maxLines: 2,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.warning,
            ),
            onPressed: () {
              Navigator.of(context).pop();
              _changeStatus(
                user,
                AppUser.statusSuspended,
                reasonCtrl.text.trim(),
              );
            },
            child: const Text('Suspend'),
          ),
        ],
      ),
    );
  }

  void _showBanDialog(AppUser user) {
    final reasonCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Ban User?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'This will prevent ${user.name.isNotEmpty ? user.name : user.email} from accessing the customer account.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: reasonCtrl,
              decoration: const InputDecoration(
                labelText: 'Reason (optional)',
                hintText: 'e.g. Repeated fake/cancelled orders',
              ),
              maxLines: 2,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.error,
            ),
            onPressed: () {
              Navigator.of(context).pop();
              _changeStatus(
                user,
                AppUser.statusBanned,
                reasonCtrl.text.trim(),
              );
            },
            child: const Text('Ban User'),
          ),
        ],
      ),
    );
  }

  void _confirmStatusChange(
    AppUser user,
    String newStatus,
    String title,
    String message,
    String actionLabel,
  ) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(context).pop();
              _changeStatus(user, newStatus, null);
            },
            child: Text(actionLabel),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(AppUser user) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Profile Data?'),
        content: Text(
          'This will remove ${user.name.isNotEmpty ? user.name : user.email}\'s '
          'Firestore profile. Existing order records will be retained for '
          'business records.\n\n'
          'Note: The Firebase Authentication account is not deleted by this '
          'action. Permanent account deletion requires a backend Cloud Function.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.error,
            ),
            onPressed: () {
              Navigator.of(context).pop();
              _deleteUser(user);
            },
            child: const Text('Delete Profile'),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Firestore operations
  // ---------------------------------------------------------------------------

  Future<void> _changeStatus(
    AppUser user,
    String newStatus,
    String? reason,
  ) async {
    final fs = context.read<FirestoreService>();
    final adminUid = context.read<AuthProvider>().user?.uid ?? '';
    final now = DateTime.now();

    try {
      await fs.updateUser(user.uid, {
        'accountStatus': newStatus,
        'statusChangedAt': Timestamp.fromDate(now),
        'statusChangedBy': adminUid,
        'statusReason': reason,
      });

      // Create audit log entry.
      final actionType = newStatus == AppUser.statusActive
          ? 'reactivate'
          : newStatus == AppUser.statusSuspended
              ? 'suspend'
              : 'ban';
      await fs.createAdminAction(
        actionType: actionType,
        targetUserId: user.uid,
        adminUserId: adminUid,
        reason: reason,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'User ${newStatus == AppUser.statusActive ? 'reactivated' : newStatus} successfully.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  Future<void> _deleteUser(AppUser user) async {
    final fs = context.read<FirestoreService>();
    final adminUid = context.read<AuthProvider>().user?.uid ?? '';
    try {
      await fs.createAdminAction(
        actionType: 'delete_profile',
        targetUserId: user.uid,
        adminUserId: adminUid,
      );
      await fs.deleteUserDoc(user.uid);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('User profile deleted.')),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }
}
