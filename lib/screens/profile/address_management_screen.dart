import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/constants.dart';
import '../../models/address.dart';
import '../../providers/auth_provider.dart';
import '../../services/firestore_service.dart';
import '../../widgets/address_form.dart';
import '../../widgets/empty_state.dart';

/// CRUD for shipping addresses with default selection.
class AddressManagementScreen extends StatefulWidget {
  const AddressManagementScreen({super.key});

  @override
  State<AddressManagementScreen> createState() => _AddressManagementScreenState();
}

class _AddressManagementScreenState extends State<AddressManagementScreen> {
  Future<void> _openForm({Address? existing}) async {
    final result = await showModalBottomSheet<Address>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _AddressForm(address: existing),
    );
    if (result == null || !mounted) return;
    final auth = context.read<AuthProvider>();
    final fs = context.read<FirestoreService>();
    final uid = auth.firebaseUser?.uid;
    if (uid == null) return;
    try {
      if (existing == null) {
        await fs.addAddress(uid, result);
      } else {
        await fs.updateAddress(uid, result);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              existing == null ? 'Address added.' : 'Address updated.',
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

  Future<void> _delete(Address address) async {
    final auth = context.read<AuthProvider>();
    final fs = context.read<FirestoreService>();
    final uid = auth.firebaseUser?.uid;
    if (uid == null) return;
    await fs.deleteAddress(uid, address.id);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Address deleted.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.myAddresses)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: const Text(AppStrings.addNew),
      ),
      body: Consumer<AuthProvider>(
        builder: (context, auth, _) {
          final addresses = auth.user?.shippingAddresses ?? const <Address>[];
          if (addresses.isEmpty) {
            return const EmptyState(
              icon: Icons.location_on_outlined,
              title: 'No addresses saved',
              body: 'Add your first shipping address to start ordering.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: addresses.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, i) => _AddressCard(
              address: addresses[i],
              onEdit: () => _openForm(existing: addresses[i]),
              onDelete: () => _delete(addresses[i]),
              onSetDefault: () async {
                final auth = context.read<AuthProvider>();
                final fs = context.read<FirestoreService>();
                final uid = auth.firebaseUser?.uid;
                if (uid == null) return;
                await fs.setDefaultAddress(uid, addresses[i].id);
              },
            ),
          );
        },
      ),
    );
  }
}

class _AddressCard extends StatelessWidget {
  const _AddressCard({
    required this.address,
    required this.onEdit,
    required this.onDelete,
    required this.onSetDefault,
  });

  final Address address;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onSetDefault;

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
              Icon(Icons.location_on_outlined, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  address.oneLine,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    height: 1.35,
                  ),
                ),
              ),
              if (address.isDefault)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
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
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: onSetDefault,
                child: const Text('Set default'),
              ),
              IconButton(
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline),
                color: AppColors.error,
                tooltip: AppStrings.delete,
              ),
              IconButton(
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined),
                tooltip: 'Edit',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Address add/edit form that delegates to the shared [AddressForm] widget.
class _AddressForm extends StatelessWidget {
  const _AddressForm({this.address});

  final Address? address;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
        child: AddressForm(
          initial: address,
          onChanged: (a) {},
          onSave: (a) => Navigator.of(context).pop(a),
          submitLabel: AppStrings.save,
        ),
      ),
    );
  }
}