import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/constants.dart';
import '../../models/order.dart';
import '../../providers/auth_provider.dart';
import '../../providers/order_provider.dart';
import '../../services/firestore_service.dart';
import '../../utils/formatters.dart';
import '../../widgets/status_badge.dart';

/// Full order detail: status stepper, items, address, payment, tracking,
/// cancel button (pending only).
class OrderDetailScreen extends StatelessWidget {
  const OrderDetailScreen({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context) {
    final fs = context.read<FirestoreService>();
    return Scaffold(
      appBar: AppBar(title: const Text('Order Details')),
      body: StreamBuilder<Order?>(
        stream: fs.streamOrder(orderId),
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final order = snap.data!;
          return RefreshIndicator(
            onRefresh: () async => fs.fetchOrder(orderId),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _header(context, order),
                const SizedBox(height: 20),
                _StatusTracker(order: order),
                const SizedBox(height: 20),
                _itemsCard(context, order),
                const SizedBox(height: 12),
                _infoCard(
                  context,
                  icon: Icons.location_on_outlined,
                  title: 'Shipping Address',
                  body: order.shippingAddress.oneLine,
                ),
                const SizedBox(height: 12),
                _infoCard(
                  context,
                  icon: order.isCod
                      ? Icons.money
                      : Icons.credit_card,
                  title: 'Payment Method',
                  body: order.isCod
                      ? PaymentType.labels[PaymentType.cod]!
                      : '${Formatters.maskCard(order.paymentMethod.last4)} · Expires ${order.paymentMethod.expiry}',
                ),
                const SizedBox(height: 12),
                _totalsCard(context, order),
                const SizedBox(height: 12),
                _trackingCard(context, order),
                if (order.isCancellable) ...[
                  const SizedBox(height: 20),
                  _cancelButton(context, order),
                ],
                const SizedBox(height: 24),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _header(BuildContext context, Order order) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Order #${order.id.substring(0, 8).toUpperCase()}',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Placed on ${Formatters.dateTime(order.orderDate ?? DateTime.now())}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        StatusBadge(status: order.status),
      ],
    );
  }

  Widget _itemsCard(BuildContext context, Order order) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _box(theme),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Items (${order.itemCount})',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          for (final item in order.items)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 56,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: item.coverImageUrl.isEmpty
                        ? const Icon(Icons.menu_book, size: 20)
                        : ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: Image.network(
                              item.coverImageUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => const Icon(
                                Icons.menu_book,
                                size: 20,
                              ),
                            ),
                          ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          item.author.isEmpty ? '' : 'by ${item.author}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (item.originalPrice > 0 &&
                          item.originalPrice != item.price)
                        Text(
                          Formatters.price(item.originalPrice),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            decoration: TextDecoration.lineThrough,
                            decorationColor: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      Text(
                        '${Formatters.price(item.price)} × ${item.quantity}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        Formatters.price(item.lineTotal),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _totalsCard(BuildContext context, Order order) {
    final theme = Theme.of(context);
    final subtotal =
        order.items.fold<double>(0, (acc, item) => acc + item.lineTotal);
    final tax = subtotal * AppConfig.taxRate;
    final delivery =
        (order.totalAmount - subtotal - tax).clamp(0, double.infinity).toDouble();
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _box(theme),
      child: Column(
        children: [
          _row(AppStrings.subtotal, Formatters.price(subtotal)),
          const SizedBox(height: 4),
          _row(AppStrings.tax, Formatters.price(tax)),
          const SizedBox(height: 4),
          _row(
            AppStrings.deliveryFee,
            delivery == 0 ? AppStrings.free : Formatters.price(delivery),
          ),
          const Divider(height: 18),
          _row(AppStrings.total, Formatters.price(order.totalAmount),
              bold: true),
        ],
      ),
    );
  }

  Widget _row(String label, String value, {bool bold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(fontWeight: bold ? FontWeight.w700 : FontWeight.w400),
        ),
        Text(
          value,
          style: TextStyle(fontWeight: bold ? FontWeight.w700 : FontWeight.w600),
        ),
      ],
    );
  }

  Widget _trackingCard(BuildContext context, Order order) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _box(theme),
      child: Row(
        children: [
          const Icon(Icons.local_shipping_outlined, color: AppColors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.trackingId,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                Text(
                  order.trackingId,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          OutlinedButton(
            onPressed: () => _showTracking(context, order),
            child: const Text(AppStrings.track),
          ),
        ],
      ),
    );
  }

  void _showTracking(BuildContext context, Order order) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Tracking'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.local_shipping, color: AppColors.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Tracking ID: ${order.trackingId}',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              'Current status: ${OrderStatus.labels[order.status] ?? order.status}\n'
              'Track your parcel with the tracking ID at your local courier.',
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _infoCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String body,
  }) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _box(theme),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: AppColors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.hintColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  body,
                  style: theme.textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _cancelButton(BuildContext context, Order order) {
    final auth = context.read<AuthProvider>();
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.error,
          side: const BorderSide(color: AppColors.error),
        ),
        onPressed: () async {
          final confirmed = await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text(AppStrings.cancelOrder),
              content: const Text(AppStrings.cancelOrderConfirm),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Text(AppStrings.cancel),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.error,
                  ),
                  onPressed: () => Navigator.of(context).pop(true),
                  child: const Text('Yes, cancel'),
                ),
              ],
            ),
          );
          if (confirmed != true || !context.mounted) return;
          final provider = context.read<OrderProvider>();
          final fs = context.read<FirestoreService>();
          final messenger = ScaffoldMessenger.of(context);
          try {
            await provider.cancelOrder(order.id);
            await fs.addNotification(
                  userId: auth.firebaseUser!.uid,
                  title: 'Order cancelled',
                  body:
                      'Order #${order.id.substring(0, 8).toUpperCase()} was cancelled.',
                  type: 'order',
                );
            messenger.showSnackBar(
              const SnackBar(content: Text('Order cancelled.')),
            );
          } catch (e) {
            messenger.showSnackBar(
              SnackBar(content: Text(e.toString())),
            );
          }
        },
        icon: const Icon(Icons.cancel_outlined),
        label: const Text(AppStrings.cancelOrder),
      ),
    );
  }

  BoxDecoration _box(ThemeData theme) {
    return BoxDecoration(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: theme.dividerColor),
    );
  }
}

/// Order Placed → Confirmed → Shipped → Delivered stepper.
class _StatusTracker extends StatelessWidget {
  const _StatusTracker({required this.order});

  final Order order;

  int get _index {
    switch (order.status) {
      case OrderStatus.pending:
        return 0;
      case OrderStatus.confirmed:
        return 1;
      case OrderStatus.shipped:
        return 2;
      case OrderStatus.delivered:
        return 3;
      default:
        return -1; // cancelled
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const steps = [
      AppStrings.orderPlaced,
      AppStrings.confirmed,
      AppStrings.shipped,
      AppStrings.delivered,
    ];
    final index = _index;
    if (index < 0) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.statusCancelled.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.cancel, color: AppColors.statusCancelled),
            SizedBox(width: 8),
            Text(
              'This order was cancelled',
              style: TextStyle(
                color: AppColors.statusCancelled,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      );
    }
    return Column(
      children: [
        for (var i = 0; i < steps.length; i++)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                children: [
                  Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: i <= index
                          ? AppColors.primary
                          : theme.colorScheme.surfaceContainerHighest,
                    ),
                    child: i < index
                        ? const Icon(Icons.check,
                            size: 14, color: Colors.white)
                        : Icon(
                            i == index ? Icons.circle : Icons.circle_outlined,
                            size: 14,
                            color: i <= index
                                ? Colors.white
                                : theme.colorScheme.onSurfaceVariant,
                          ),
                  ),
                  if (i < steps.length - 1)
                    Container(
                      width: 2,
                      height: 34,
                      color: i < index
                          ? AppColors.primary
                          : theme.colorScheme.surfaceContainerHighest,
                    ),
                ],
              ),
              const SizedBox(width: 12),
              Padding(
                padding: EdgeInsets.only(top: i == index ? 3 : 5),
                child: Text(
                  steps[i],
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: i == index ? FontWeight.w700 : FontWeight.w500,
                    color: i == index
                        ? AppColors.primary
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }
}