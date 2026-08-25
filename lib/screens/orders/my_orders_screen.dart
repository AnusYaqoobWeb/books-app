import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/constants.dart';
import '../../models/order.dart';
import '../../providers/order_provider.dart';
import '../../utils/formatters.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/status_badge.dart';

/// "Active" / "Past" order tabs with order cards.
class MyOrdersScreen extends StatelessWidget {
  const MyOrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text(AppStrings.myOrders),
          bottom: const TabBar(
            tabs: [
              Tab(text: AppStrings.activeOrders),
              Tab(text: AppStrings.pastOrders),
            ],
          ),
        ),
        body: Consumer<OrderProvider>(
          builder: (context, provider, _) {
            debugPrint('[ORDER DEBUG] MY ORDERS UI'
                '\n[ORDER DEBUG] Provider loading: ${provider.loading}'
                '\n[ORDER DEBUG] Provider error: ${provider.error}'
                '\n[ORDER DEBUG] Total orders: ${provider.orders.length}'
                '\n[ORDER DEBUG] Active orders: ${provider.activeOrders.length}'
                '\n[ORDER DEBUG] Past orders: ${provider.pastOrders.length}');
            if (provider.loading) {
              return const Center(child: CircularProgressIndicator());
            }
            if (provider.error != null && provider.orders.isEmpty) {
              return _ErrorState(
                message: provider.error!,
                onRetry: provider.retry,
              );
            }
            final active = provider.activeOrders;
            final past = provider.pastOrders;
            debugPrint('[ORDER UI DEBUG] activeOrders length = ${active.length}'
                '\n[ORDER UI DEBUG] pastOrders length = ${past.length}');
            return TabBarView(
              children: [
                _OrdersList(
                  orders: active,
                  emptyIcon: Icons.local_shipping_outlined,
                  label: 'active',
                ),
                _OrdersList(
                  orders: past,
                  emptyIcon: Icons.history,
                  label: 'past',
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _OrdersList extends StatelessWidget {
  const _OrdersList({
    required this.orders,
    required this.emptyIcon,
    required this.label,
  });

  final List<Order> orders;
  final IconData emptyIcon;
  final String label;

  @override
  Widget build(BuildContext context) {
    debugPrint('[ORDER UI DEBUG] building $label order count = ${orders.length}');
    for (final o in orders) {
      debugPrint('[ORDER DEBUG] building ${label}order = ${o.id} (status=${o.status})');
    }
    if (orders.isEmpty) {
      return EmptyState(
        icon: emptyIcon,
        title: AppStrings.emptyOrdersTitle,
        body: AppStrings.emptyOrdersBody,
        actionLabel: AppStrings.browseBooks,
        onAction: () => Navigator.of(context).pushNamedAndRemoveUntil(
          AppRoutes.home,
          (route) => false,
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: orders.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, i) => _OrderCard(order: orders[i]),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: () => Navigator.of(context).pushNamed(
        AppRoutes.orderDetail,
        arguments: order.id,
      ),
      borderRadius: BorderRadius.circular(14),
      child: Container(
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
                    'Order #${order.id.substring(0, 8).toUpperCase()}',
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
              Formatters.dateTime(order.orderDate ?? DateTime.now()),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _thumbStrip(context, order),
                const Spacer(),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${order.itemCount} item${order.itemCount == 1 ? '' : 's'}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      Formatters.price(order.totalAmount),
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _thumbStrip(BuildContext context, Order order) {
    final theme = Theme.of(context);
    final covers = order.items.take(3).map((i) => i.coverImageUrl).toList();
    // Fixed width so the Stack's Positioned items don't overflow the Row
    // (caused "RenderFlex overflowed" and blank-looking cards).
    const stripWidth = 84.0;
    return SizedBox(
      width: stripWidth,
      height: 44,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (var i = 0; i < covers.length; i++)
            Positioned(
              left: i * 26.0,
              child: Container(
                width: 34,
                height: 44,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(6),
                  color: theme.secondaryHeaderColor,
                  border: Border.all(color: theme.colorScheme.surface, width: 2),
                ),
                child: covers[i].isEmpty
                    ? const Icon(Icons.menu_book, size: 16)
                    : ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: Image.network(
                          covers[i],
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) =>
                              const Icon(Icons.menu_book, size: 16),
                        ),
                      ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 40, color: AppColors.error),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
