import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/constants.dart';
import '../../models/order.dart';
import '../../services/firestore_service.dart';
import '../../utils/formatters.dart';
import '../../widgets/status_badge.dart';
import 'admin_guard.dart';

/// Admin order management: status filter chips, search by ID,
/// dropdown status updates (with user notifications).
/// When [userId] is provided, shows only that user's orders.
class OrderManagementScreen extends StatefulWidget {
  const OrderManagementScreen({
    super.key,
    this.userId,
    this.userName,
  });

  /// If set, only orders belonging to this user are shown.
  final String? userId;

  /// Display name for the user whose orders are shown.
  final String? userName;

  @override
  State<OrderManagementScreen> createState() => _OrderManagementScreenState();
}

class _OrderManagementScreenState extends State<OrderManagementScreen> {
  String _statusFilter = 'all';
  String _query = '';

  bool get _isFiltered => widget.userId != null;

  @override
  Widget build(BuildContext context) {
    return AdminGuard(
      child: Scaffold(
        appBar: AppBar(
          title: Text(_isFiltered
              ? '${widget.userName ?? 'User'}\'s Orders'
              : 'Manage Orders'),
        ),
        body: Column(
          children: [
            _filterChips(),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: TextField(
                onChanged: (v) => setState(() => _query = v.toLowerCase()),
                decoration: InputDecoration(
                  hintText: 'Search by order ID, customer name, email…',
                  prefixIcon: const Icon(Icons.search),
                ),
              ),
            ),
            Expanded(
              child: StreamBuilder<List<Order>>(
                stream: _isFiltered
                    ? context
                        .read<FirestoreService>()
                        .streamUserOrders(widget.userId!)
                    : context.read<FirestoreService>().streamAllOrders(),
                builder: (context, snap) {
                  if (!snap.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  var orders = snap.data ?? const <Order>[];
                  if (_statusFilter != 'all') {
                    orders = orders
                        .where((o) => o.status == _statusFilter)
                        .toList();
                  }
                  if (_query.isNotEmpty) {
                    orders = orders.where((o) {
                      return o.id.toLowerCase().contains(_query) ||
                          o.customerName.toLowerCase().contains(_query) ||
                          o.customerEmail.toLowerCase().contains(_query) ||
                          o.customerPhone.toLowerCase().contains(_query);
                    }).toList();
                  }
                  if (orders.isEmpty) {
                    return Center(
                      child: Text(
                        'No orders found.',
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: orders.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, i) => _AdminOrderCard(
                      order: orders[i],
                      onStatusChanged: (status) async {
                        final fs = context.read<FirestoreService>();
                        try {
                          await fs.updateOrderStatus(orders[i].id, status);
                          await fs.addNotification(
                            userId: orders[i].userId,
                            title: 'Order ${OrderStatus.labels[status]}',
                            body:
                                'Your order #${orders[i].id.substring(0, 8).toUpperCase()} '
                                'is now ${OrderStatus.labels[status]?.toLowerCase()}.',
                            type: 'order',
                          );
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Order status updated to '
                                  '${OrderStatus.labels[status]}.',
                                ),
                              ),
                            );
                          }
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(e.toString())),
                            );
                          }
                        }
                      },
                      onDelete: () async {
                        final fs = context.read<FirestoreService>();
                        try {
                          await fs.deleteOrder(orders[i].id);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Order #${orders[i].id.substring(0, 8).toUpperCase()} '
                                  'deleted.',
                                ),
                              ),
                            );
                          }
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(e.toString())),
                            );
                          }
                        }
                      },
                    ),
                  );
                },
              ),
            ),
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
          for (final status in OrderStatus.all)
            _chip(status, OrderStatus.labels[status] ?? status),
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
        selectedColor: isDark ? Theme.of(context).colorScheme.primary : null,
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
}

class _AdminOrderCard extends StatelessWidget {
  const _AdminOrderCard({
    required this.order,
    required this.onStatusChanged,
    required this.onDelete,
  });

  final Order order;
  final ValueChanged<String> onStatusChanged;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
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
              Expanded(
                child: Text(
                  '#${order.id.substring(0, 8).toUpperCase()}',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              StatusBadge(status: order.status),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${order.itemCount} items · ${Formatters.price(order.totalAmount)} '
            '· ${Formatters.date(order.orderDate ?? DateTime.now())}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          if (order.customerName.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'Customer: ${order.customerName}'
              '${order.customerEmail.isNotEmpty ? ' · ${order.customerEmail}' : ''}'
              '${order.customerPhone.isNotEmpty ? ' · ${order.customerPhone}' : ''}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 4),
          Text(
            'Ship to: ${order.shippingAddress.oneLine}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 4),
          Text(
            'Payment: ${order.isCod ? PaymentType.labels[PaymentType.cod]! : 'Card'}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Status: ${OrderStatus.labels[order.status] ?? order.status}',
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Update status',
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    onPressed: () => _editStatus(context, order),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    tooltip: 'Delete order',
                    icon: const Icon(Icons.delete_outline, size: 18),
                    color: AppColors.error,
                    onPressed: () => _confirmDelete(context, order),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
     );
  }

  void _editStatus(BuildContext context, Order order) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Update order status'),
        content: DropdownButton<String>(
          isExpanded: true,
          value: OrderStatus.all.contains(order.status)
              ? order.status
              : OrderStatus.pending,
          underline: const SizedBox.shrink(),
          items: [
            for (final status in OrderStatus.all)
              DropdownMenuItem(
                value: status,
                child: Text(OrderStatus.labels[status] ?? status),
              ),
          ],
          onChanged: (status) {
            if (status == null || status == order.status) return;
            Navigator.of(context).pop();
            onStatusChanged(status);
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text(AppStrings.cancel),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext context, Order order) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete order?'),
        content: const Text(
          'This will permanently remove the order record. '
          'This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text(AppStrings.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.error,
            ),
            onPressed: () {
              Navigator.of(context).pop();
              onDelete();
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}