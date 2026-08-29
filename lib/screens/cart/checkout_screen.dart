import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/constants.dart';
import '../../models/address.dart';
import '../../models/payment_method.dart';
import '../../providers/auth_provider.dart';
import '../../providers/cart_provider.dart';
import '../../providers/order_provider.dart';
import '../../services/firestore_service.dart';
import '../../utils/formatters.dart';
import '../../utils/validators.dart';
import '../../widgets/address_form.dart';

/// 3-step checkout: shipping address → payment method → summary.
class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  int _step = 0;
  Address? _selectedAddress;
  PaymentMethod? _selectedPayment;
  String _paymentType = PaymentType.card;
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.checkout)),
      body: Consumer<CartProvider>(
        builder: (context, cart, _) {
          if (cart.loading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (cart.isEmpty) {
            return Center(
              child: Text(
                'Your cart is empty.',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            );
          }
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: _StepperHeader(step: _step),
              ),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: switch (_step) {
                    0 => _StepAddress(
                        key: const ValueKey('addr'),
                        selected: _selectedAddress,
                        onSelect: (a) => setState(() => _selectedAddress = a),
                        onAdd: _addAddress,
                      ),
                    1 => _StepPayment(
                        key: const ValueKey('pay'),
                        selected: _selectedPayment,
                        paymentType: _paymentType,
                        onSelectPayment: (p) =>
                            setState(() => _selectedPayment = p),
                        onSelectType: (t) => setState(() {
                          _paymentType = t;
                          // Reset card selection when switching to COD.
                          if (t == PaymentType.cod) {
                            _selectedPayment = null;
                          }
                        }),
                        onAdd: _addPayment,
                      ),
                    _ => _StepSummary(
                        key: const ValueKey('summary'),
                        address: _selectedAddress,
                        payment: _selectedPayment,
                        paymentType: _paymentType,
                      ),
                  },
                ),
              ),
              _bottomBar(cart),
            ],
          );
        },
      ),
    );
  }

  Widget _bottomBar(CartProvider cart) {
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(20),
          ),
        ),
        child: Row(
          children: [
            if (_step > 0)
              OutlinedButton(
                onPressed: _busy ? null : () => setState(() => _step--),
                child: const Text('Back'),
              )
            else
              const SizedBox(width: 110),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: _busy ? null : () => _next(cart),
                child: _busy
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: Colors.white,
                        ),
                      )
                    : Text(_step == 2 ? AppStrings.placeOrder : 'Continue'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _next(CartProvider cart) async {
    if (_step == 0) {
      if (_selectedAddress == null) {
        _toast('Please select a shipping address.');
        return;
      }
      setState(() => _step = 1);
    } else if (_step == 1) {
      if (_paymentType == PaymentType.cod) {
        // COD needs no saved card.
        setState(() => _step = 2);
        return;
      }
      if (_selectedPayment == null) {
        _toast('Please select a card or Cash on Delivery.');
        return;
      }
      setState(() => _step = 2);
    } else {
      await _placeOrder(cart);
    }
  }

  Future<void> _placeOrder(CartProvider cart) async {
    final orderProvider = context.read<OrderProvider>();
    final auth = context.read<AuthProvider>();

    // Defense-in-depth: verify account status before attempting order creation.
    // The Firestore Security Rule is the real authority; this is UX protection.
    if (auth.isAccountBanned) {
      if (!mounted) return;
      _showAccountRestrictedDialog(
        'Account Banned',
        auth.accountStatusReason?.isNotEmpty == true
            ? 'Your account has been banned.\n\nReason: ${auth.accountStatusReason}'
            : 'Your account has been banned. You cannot place orders.',
      );
      return;
    }
    if (auth.isAccountSuspended) {
      if (!mounted) return;
      _showAccountRestrictedDialog(
        'Account Suspended',
        auth.accountStatusReason?.isNotEmpty == true
            ? 'Your account is temporarily suspended.\n\nReason: ${auth.accountStatusReason}'
            : 'Your account is temporarily suspended. You cannot place orders.',
      );
      return;
    }

    setState(() => _busy = true);
    try {
      // Re-fetch latest user doc to catch status changes during checkout.
      final latestUser = await context.read<FirestoreService>().getUser(
            auth.firebaseUser?.uid ?? '',
          );
      if (latestUser != null && !latestUser.isActive) {
        if (!mounted) return;
        final isBanned = latestUser.isBanned;
        _showAccountRestrictedDialog(
          isBanned ? 'Account Banned' : 'Account Suspended',
          isBanned
              ? (latestUser.statusReason?.isNotEmpty == true
                  ? 'Your account has been banned.\n\nReason: ${latestUser.statusReason}'
                  : 'Your account has been banned. You cannot place orders.')
              : (latestUser.statusReason?.isNotEmpty == true
                  ? 'Your account is temporarily suspended.\n\nReason: ${latestUser.statusReason}'
                  : 'Your account is temporarily suspended. You cannot place orders.'),
        );
        return;
      }

      final order = await orderProvider.createOrder(
        items: cart.cart!.items,
        totalAmount: cart.total,
        address: _selectedAddress!,
        paymentType: _paymentType,
      );
      if (!mounted) return;
      Navigator.of(context).pushReplacementNamed(
        AppRoutes.orderSuccess,
        arguments: order.id,
      );
    } catch (e) {
      if (!mounted) return;
      _toast(e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showAccountRestrictedDialog(String title, String message) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        icon: const Icon(Icons.block, color: AppColors.error, size: 48),
        title: Text(title),
        content: Text(message, textAlign: TextAlign.center),
        actions: [
          FilledButton(
            onPressed: () {
              Navigator.of(context).pop(); // close dialog
              Navigator.of(context).pop(); // go back from checkout
            },
            child: const Text('Go Back'),
          ),
        ],
      ),
    );
  }

  Future<void> _addAddress() async {
    Address? selectedAddress;
    final result = await showModalBottomSheet<Address>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
          child: AddressForm(
            onChanged: (a) => selectedAddress = a,
            onSave: (a) {
              selectedAddress = a;
              Navigator.of(context).pop(a);
            },
            submitLabel: 'Save Address',
          ),
        ),
      ),
    );
    final saved = result ?? selectedAddress;
    if (saved == null) return;
    final auth = context.read<AuthProvider>();
    final uid = auth.firebaseUser?.uid;
    if (uid != null) {
      await context.read<FirestoreService>().addAddress(uid, saved);
    }
    setState(() => _selectedAddress = saved);
  }

  Future<void> _addPayment() async {
    final created = await showDialog<PaymentMethod>(
      context: context,
      builder: (_) => const _PaymentFormDialog(),
    );
    if (created == null) return;
    final auth = context.read<AuthProvider>();
    final fs = context.read<FirestoreService>();
    final uid = auth.firebaseUser?.uid;
    if (uid == null) return;
    await fs.addPaymentMethod(uid, created);
    _toast('Card added.');
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }
}

class _StepperHeader extends StatelessWidget {
  const _StepperHeader({required this.step});

  final int step;

  @override
  Widget build(BuildContext context) {
    const labels = [
      AppStrings.shippingAddress,
      AppStrings.paymentMethod,
      AppStrings.orderSummary,
    ];
    return Row(
      children: [
        for (var i = 0; i < 3; i++) ...[
          Expanded(
            child: Column(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i <= step
                        ? AppColors.primary
                        : Theme.of(context).colorScheme.surfaceContainerHighest,
                  ),
                  child: Center(
                    child: i < step
                        ? const Icon(Icons.check,
                            size: 16, color: Colors.white)
                        : Text(
                            '${i + 1}',
                            style: TextStyle(
                              color: i <= step
                                  ? Colors.white
                                  : Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  labels[i],
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight:
                        i == step ? FontWeight.w700 : FontWeight.w400,
                    color: i == step
                        ? AppColors.primary
                        : Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          if (i < 2)
            Expanded(
              child: Container(
                height: 2,
                margin: const EdgeInsets.only(bottom: 18),
                color: i < step
                    ? AppColors.primary
                    : Theme.of(context).colorScheme.surfaceContainerHighest,
              ),
            ),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Step 1 — Address selection
// ---------------------------------------------------------------------------

class _StepAddress extends StatelessWidget {
  const _StepAddress({
    super.key,
    required this.selected,
    required this.onSelect,
    required this.onAdd,
  });

  final Address? selected;
  final ValueChanged<Address> onSelect;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final addresses = auth.user?.shippingAddresses ?? const <Address>[];
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (addresses.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              AppStrings.noAddresses,
              textAlign: TextAlign.center,
            ),
          ),
        for (final address in addresses)
          _SelectableCard(
            title: address.oneLine,
            subtitle:
                '${address.isDefault ? 'Default · ' : ''}Delivery to this address',
            selected: selected?.id == address.id,
            onTap: () => onSelect(address),
          ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: onAdd,
          icon: const Icon(Icons.add),
          label: const Text('${AppStrings.addNew} Address'),
        ),
      ],
    );
  }
}

class _SelectableCard extends StatelessWidget {
  const _SelectableCard({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? AppColors.primary : theme.dividerColor,
              width: selected ? 1.8 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                selected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                color: selected
                    ? AppColors.primary
                    : theme.colorScheme.outline,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Step 2 — Payment method selection
// ---------------------------------------------------------------------------

class _StepPayment extends StatelessWidget {
  const _StepPayment({
    super.key,
    required this.selected,
    required this.paymentType,
    required this.onSelectPayment,
    required this.onSelectType,
    required this.onAdd,
  });

  final PaymentMethod? selected;
  final String paymentType;
  final ValueChanged<PaymentMethod> onSelectPayment;
  final ValueChanged<String> onSelectType;
  final VoidCallback onAdd;

  bool get isCod => paymentType == PaymentType.cod;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final methods = auth.user?.paymentMethods ?? const <PaymentMethod>[];
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Choose how to pay',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 12),
        _PaymentOption(
          value: PaymentType.card,
          groupValue: paymentType,
          title: 'Card',
          icon: Icons.credit_card,
          onSelect: onSelectType,
        ),
        const SizedBox(height: 8),
        _PaymentOption(
          value: PaymentType.cod,
          groupValue: paymentType,
          title: PaymentType.labels[PaymentType.cod]!,
          icon: Icons.money,
          onSelect: onSelectType,
        ),
        const SizedBox(height: 20),
        if (!isCod) ...[
          if (methods.isEmpty)
            const Padding(
              padding: EdgeInsets.all(8),
              child: Text(
                AppStrings.noPaymentMethods,
                textAlign: TextAlign.center,
              ),
            ),
          for (final m in methods)
            _SelectableCard(
              title: Formatters.maskCard(m.last4),
              subtitle: 'Expires ${m.expiry}${m.isDefault ? ' · Default' : ''}',
              selected: selected?.id == m.id,
              onTap: () => onSelectPayment(m),
            ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add),
            label: const Text('${AppStrings.addNew} Card'),
          ),
        ],
        if (isCod)
          const Padding(
            padding: EdgeInsets.all(8),
            child: Text(
              'Pay with cash on delivery. You will pay the courier when your '
              'order arrives.',
              style: TextStyle(fontSize: 13),
            ),
          ),
      ],
    );
  }
}

class _PaymentOption extends StatelessWidget {
  const _PaymentOption({
    required this.value,
    required this.groupValue,
    required this.title,
    required this.icon,
    required this.onSelect,
  });

  final String value;
  final String groupValue;
  final String title;
  final IconData icon;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final selected = value == groupValue;
    return InkWell(
      onTap: () => onSelect(value),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected
                ? AppColors.primary
                : Theme.of(context).dividerColor,
            width: selected ? 1.8 : 1,
          ),
        ),
        child: Row(
          children: [
             Icon(
              selected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              color: selected
                  ? AppColors.primary
                  : Theme.of(context).colorScheme.outline,
            ),
            const SizedBox(width: 12),
            Icon(icon, color: AppColors.primary),
            const SizedBox(width: 12),
            Text(
              title,
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Step 3 — Summary
// ---------------------------------------------------------------------------

class _StepSummary extends StatelessWidget {
  const _StepSummary({
    super.key,
    required this.address,
    required this.payment,
    required this.paymentType,
  });

  final Address? address;
  final PaymentMethod? payment;
  final String paymentType;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cart = context.watch<CartProvider>();
    final isCod = paymentType == PaymentType.cod;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _infoCard(
          context,
          icon: Icons.location_on_outlined,
          title: 'Ship to',
          body: address?.oneLine ?? '—',
        ),
        const SizedBox(height: 10),
        _infoCard(
          context,
          icon: isCod ? Icons.money : Icons.credit_card,
          title: 'Pay with',
          body: isCod
              ? PaymentType.labels[PaymentType.cod]!
              : (payment == null ? '—' : Formatters.maskCard(payment!.last4)),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: theme.dividerColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Items (${cart.itemCount})',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              for (final item in cart.cart!.items)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${item.title} × ${item.quantity}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                      Text(
                        Formatters.price(item.lineTotal),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              const Divider(height: 20),
              _summaryRow('Subtotal', Formatters.price(cart.subtotal)),
              _summaryRow('Tax (10%)', Formatters.price(cart.tax)),
              _summaryRow(
                'Delivery',
                cart.deliveryFee == 0
                    ? AppStrings.free
                    : Formatters.price(cart.deliveryFee),
              ),
              const Divider(height: 20),
              _summaryRow(
                AppStrings.total,
                Formatters.price(cart.total),
                bold: true,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _infoCard(BuildContext context,
      {required IconData icon, required String title, required String body}) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.bodySmall),
                const SizedBox(height: 2),
                Text(
                  body,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryRow(String label, String value, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
          Text(
            value,
            style: TextStyle(
                fontWeight: bold ? FontWeight.w700 : FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Add-card dialog (kept for Card payment method)
// ---------------------------------------------------------------------------

class _PaymentFormDialog extends StatefulWidget {
  const _PaymentFormDialog();

  @override
  State<_PaymentFormDialog> createState() => _PaymentFormDialogState();
}

class _PaymentFormDialogState extends State<_PaymentFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _number = TextEditingController();
  final _expiry = TextEditingController();
  final _cvv = TextEditingController();

  @override
  void dispose() {
    _number.dispose();
    _expiry.dispose();
    _cvv.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final digits = _number.text.replaceAll(' ', '');
    Navigator.of(context).pop(
      PaymentMethod(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        type: _cardType(digits),
        last4: digits.substring(digits.length - 4),
        expiry: _expiry.text.trim(),
      ),
    );
  }

  String _cardType(String digits) {
    if (digits.startsWith('4')) return 'visa';
    if (digits.startsWith('5')) return 'mastercard';
    if (digits.startsWith('34') || digits.startsWith('37')) return 'amex';
    return 'card';
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add New Card'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _number,
                keyboardType: TextInputType.number,
                maxLength: 19,
                validator: Validators.cardNumber,
                decoration: const InputDecoration(
                  labelText: 'Card number',
                  hintText: '1234 5678 9012 3456',
                  prefixIcon: Icon(Icons.credit_card),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _expiry,
                      keyboardType: TextInputType.datetime,
                      validator: Validators.expiry,
                      decoration: const InputDecoration(
                        labelText: 'Expiry (MM/YY)',
                        hintText: '08/28',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _cvv,
                      keyboardType: TextInputType.number,
                      obscureText: true,
                      maxLength: 4,
                      validator: Validators.cvv,
                      decoration: const InputDecoration(
                        labelText: 'CVV',
                        counterText: '',
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(AppStrings.cancel),
        ),
        FilledButton(
          onPressed: _submit,
          child: const Text(AppStrings.save),
        ),
      ],
    );
  }
}
