import 'package:flutter/services.dart';
import 'package:flutter/material.dart';

import '../config/constants.dart';
import '../models/address.dart';
import '../utils/validators.dart';

/// Reusable, professional delivery-address form.
///
/// This widget is a pure form — it does NOT scroll internally.
/// The parent must wrap it in a scrollable container that also
/// handles `MediaQuery.viewInsets.bottom` for keyboard safety.
class AddressForm extends StatefulWidget {
  const AddressForm({
    super.key,
    this.initial,
    required this.onChanged,
    required this.onSave,
    required this.submitLabel,
  });

  final Address? initial;
  final ValueChanged<Address> onChanged;
  final ValueChanged<Address> onSave;
  final String submitLabel;

  @override
  State<AddressForm> createState() => _AddressFormState();
}

class _AddressFormState extends State<AddressForm> {
  late final _formKey = GlobalKey<FormState>();
  late final _fullName =
      TextEditingController(text: widget.initial?.fullName ?? '');
  late final _phone = TextEditingController(text: widget.initial?.phone ?? '');
  late final _street =
      TextEditingController(text: widget.initial?.street ?? '');
  late final _apartment =
      TextEditingController(text: widget.initial?.apartment ?? '');
  late final _city = TextEditingController(text: widget.initial?.city ?? '');
  late final _state = TextEditingController(text: widget.initial?.state ?? '');
  late final _zip = TextEditingController(text: widget.initial?.zip ?? '');
  late final _country =
      TextEditingController(text: widget.initial?.country ?? 'Pakistan');

  Address _current() => Address(
        id: widget.initial?.id ??
            DateTime.now().millisecondsSinceEpoch.toString(),
        street: _street.text.trim(),
        city: _city.text.trim(),
        state: _state.text.trim(),
        zip: _zip.text.trim(),
        country: _country.text.trim(),
        isDefault: widget.initial?.isDefault ?? false,
        fullName: _fullName.text.trim().isEmpty ? null : _fullName.text.trim(),
        phone: _phone.text.trim().isEmpty ? null : _phone.text.trim(),
        apartment:
            _apartment.text.trim().isEmpty ? null : _apartment.text.trim(),
      );

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final address = _current();
    widget.onChanged(address);
    widget.onSave(address);
  }

  @override
  void dispose() {
    _fullName.dispose();
    _phone.dispose();
    _street.dispose();
    _apartment.dispose();
    _city.dispose();
    _state.dispose();
    _zip.dispose();
    _country.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Header ──────────────────────────────────────────────
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.local_shipping_outlined,
                  color: AppColors.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Delivery Address',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Enter your delivery details',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // ── Contact Information ─────────────────────────────────
          _sectionLabel('Contact Information'),
          const SizedBox(height: 8),
          _field(
            controller: _fullName,
            label: 'Full Name',
            hint: 'Name as it appears on the address',
            icon: Icons.person_outline,
            validator: (v) => Validators.name(v),
            keyboardType: TextInputType.name,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z\s\-\.]')),
            ],
          ),
          const SizedBox(height: 10),
          _field(
            controller: _phone,
            label: 'Phone Number',
            hint: '+92 3XX XXXXXXX',
            icon: Icons.phone_outlined,
            validator: (v) => Validators.phone(v),
            keyboardType: TextInputType.phone,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9\+\-\s]')),
            ],
          ),
          const SizedBox(height: 16),

          // ── Address Details ─────────────────────────────────────
          _sectionLabel('Address Details'),
          const SizedBox(height: 8),
          _field(
            controller: _street,
            label: 'Address',
            hint: 'House no, street, area',
            icon: Icons.home_outlined,
            validator: (v) => Validators.required(v, 'Address'),
            keyboardType: TextInputType.streetAddress,
          ),
          const SizedBox(height: 10),
          _field(
            controller: _apartment,
            label: 'Apartment / Suite',
            hint: 'Optional — e.g. Apartment 3B, Floor 3',
            icon: Icons.apartment_outlined,
            keyboardType: TextInputType.text,
          ),
          const SizedBox(height: 16),

          // ── Location Details ────────────────────────────────────
          _sectionLabel('Location Details'),
          const SizedBox(height: 8),
          _twoColumnRow(
            first: _field(
              controller: _city,
              label: 'City',
              icon: Icons.location_city_outlined,
              validator: (v) => Validators.required(v, 'City'),
              keyboardType: TextInputType.text,
            ),
            second: _field(
              controller: _state,
              label: 'State / Province',
              hint: 'e.g. Punjab',
              icon: Icons.map_outlined,
              validator: (v) => Validators.required(v, 'State'),
              keyboardType: TextInputType.text,
            ),
          ),
          const SizedBox(height: 10),
          _twoColumnRow(
            first: _field(
              controller: _zip,
              label: 'ZIP / Postal Code',
              hint: 'e.g. 44000',
              icon: Icons.pin_outlined,
              validator: Validators.zip,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(10),
              ],
            ),
            second: _field(
              controller: _country,
              label: 'Country',
              hint: 'e.g. Pakistan',
              icon: Icons.flag_outlined,
              validator: (v) => Validators.required(v, 'Country'),
              keyboardType: TextInputType.text,
              textInputAction: TextInputAction.done,
            ),
          ),
          const SizedBox(height: 20),

          // ── Submit ──────────────────────────────────────────────
          SizedBox(
            height: 48,
            child: FilledButton(
              onPressed: _submit,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                widget.submitLabel,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  // ── Helpers ──────────────────────────────────────────────────────

  Widget _sectionLabel(String label) {
    return Text(
      label,
      style: Theme.of(context).textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
    );
  }

  /// Two columns on wider screens, stacked vertically on narrow ones.
  Widget _twoColumnRow({required Widget first, required Widget second}) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth > 360) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: first),
              const SizedBox(width: 12),
              Expanded(child: second),
            ],
          );
        }
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            first,
            const SizedBox(height: 10),
            second,
          ],
        );
      },
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    String? hint,
    required IconData icon,
    String? Function(String?)? validator,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    TextInputAction? textInputAction,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      textInputAction: textInputAction ?? TextInputAction.next,
      validator: validator,
      style: const TextStyle(fontSize: 14, height: 1.4),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon, size: 20),
        filled: true,
        fillColor: Theme.of(context)
            .colorScheme
            .surfaceContainerHighest
            .withValues(alpha: 0.3),
        isDense: true,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:
              const BorderSide(color: AppColors.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:
              const BorderSide(color: AppColors.error, width: 1.5),
        ),
      ),
    );
  }
}

/// Small helper to build a consistent label/value pair, matching the rest of
/// the app's info cards.
class InfoField extends StatelessWidget {
  const InfoField({super.key, required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: theme.textTheme.bodyMedium,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}
