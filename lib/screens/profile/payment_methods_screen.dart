import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/constants.dart';
import '../../models/payment_method.dart';
import '../../providers/auth_provider.dart';
import '../../services/firestore_service.dart';
import '../../utils/formatters.dart';
import '../../utils/validators.dart';
import '../../widgets/empty_state.dart';

/// CRUD for saved payment cards with default selection.
class PaymentMethodsScreen extends StatefulWidget {
  const PaymentMethodsScreen({super.key});

  @override
  State<PaymentMethodsScreen> createState() => _PaymentMethodsScreenState();
}

class _PaymentMethodsScreenState extends State<PaymentMethodsScreen> {
  Future<void> _openForm({PaymentMethod? existing}) async {
    final result = await showModalBottomSheet<PaymentMethod>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _CardForm(method: existing),
    );
    if (result == null || !mounted) return;
    final auth = context.read<AuthProvider>();
    final fs = context.read<FirestoreService>();
    final uid = auth.firebaseUser?.uid;
    if (uid == null) return;
    try {
      if (existing == null) {
        await fs.addPaymentMethod(uid, result);
      } else {
        await fs.updatePaymentMethod(uid, result);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              existing == null ? 'Card added.' : 'Card updated.',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    }
  }

  Future<void> _delete(PaymentMethod method) async {
    final auth = context.read<AuthProvider>();
    final fs = context.read<FirestoreService>();
    final uid = auth.firebaseUser?.uid;
    if (uid == null) return;
    await fs.deletePaymentMethod(uid, method.id);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Card removed.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.paymentMethods)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: const Text(AppStrings.addNew),
      ),
      body: Consumer<AuthProvider>(
        builder: (context, auth, _) {
          final methods =
              auth.user?.paymentMethods ?? const <PaymentMethod>[];
          if (methods.isEmpty) {
            return const EmptyState(
              icon: Icons.credit_card,
              title: 'No cards saved',
              body: 'Add a card to pay faster at checkout.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: methods.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, i) {
              final method = methods[i];
              return Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: theme.dividerColor),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            method.type == 'visa'
                                ? Icons.credit_card
                                : method.type == 'amex'
                                    ? Icons.card_membership
                                    : Icons.credit_score,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                Formatters.maskCard(method.last4),
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.8,
                                ),
                              ),
                              Text(
                                '${method.type.toUpperCase()} · Expires ${method.expiry}',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (method.isDefault)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.success.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Text(
                              'Default',
                              style: TextStyle(
                                color: AppColors.success,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () async {
                            final auth = context.read<AuthProvider>();
                            final fs = context.read<FirestoreService>();
                            final uid = auth.firebaseUser?.uid;
                            if (uid == null) return;
                            await fs.setDefaultPaymentMethod(uid, method.id);
                          },
                          child: const Text('Set default'),
                        ),
                        IconButton(
                          onPressed: () => _delete(method),
                          icon: const Icon(Icons.delete_outline),
                          color: AppColors.error,
                          tooltip: AppStrings.delete,
                        ),
                        IconButton(
                          onPressed: () => _openForm(existing: method),
                          icon: const Icon(Icons.edit_outlined),
                          tooltip: 'Edit',
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _CardForm extends StatefulWidget {
  const _CardForm({this.method});

  final PaymentMethod? method;

  @override
  State<_CardForm> createState() => _CardFormState();
}

class _CardFormState extends State<_CardForm> {
  final _formKey = GlobalKey<FormState>();
  final _number = TextEditingController();
  late final _expiry = TextEditingController(
    text: widget.method?.expiry ?? '',
  );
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
    final last4 = widget.method?.last4 ??
        (digits.length >= 4 ? digits.substring(digits.length - 4) : digits);
    Navigator.of(context).pop(
      PaymentMethod(
        id: widget.method?.id ??
            DateTime.now().millisecondsSinceEpoch.toString(),
        type: widget.method?.type ?? _cardType(digits),
        last4: last4,
        expiry: _expiry.text.trim(),
        isDefault: widget.method?.isDefault ?? false,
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
    final isEdit = widget.method != null;
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                isEdit ? 'Edit Card' : 'Add New Card',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _number,
                enabled: !isEdit,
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
              const SizedBox(height: 18),
              ElevatedButton(
                onPressed: _submit,
                child: const Text(AppStrings.save),
              ),
            ],
          ),
        ),
      ),
    );
  }
}