/// Input validation helpers used across all forms.
class Validators {
  Validators._();

  static final RegExp _emailRegex =
      RegExp(r'^[\w\.\-]+@([\w\-]+\.)+[\w\-]{2,4}$');

  static final RegExp _phoneRegex = RegExp(r'^\+?[0-9]{10,15}$');

  static String? email(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Please enter your email address.';
    if (!_emailRegex.hasMatch(v)) return 'Enter a valid email address.';
    return null;
  }

  static String? password(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return 'Please enter your password.';
    if (v.length < 6) return 'Password must be at least 6 characters.';
    return null;
  }

  static String? confirmPassword(String? value, String? password) {
    final v = value ?? '';
    if (v.isEmpty) return 'Please confirm your password.';
    if (v != password) return 'Passwords do not match.';
    return null;
  }

  static String? name(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Please enter your name.';
    if (v.length < 2) return 'Name must be at least 2 characters.';
    return null;
  }

  static String? phone(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return null; // optional
    if (!_phoneRegex.hasMatch(v)) return 'Enter a valid phone number.';
    return null;
  }

  static String? reviewText(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Please write a review.';
    if (v.length < 10) return 'Review must be at least 10 characters.';
    return null;
  }

  static String? required(String? value, [String label = 'This field']) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return '$label is required.';
    return null;
  }

  static String? cardNumber(String? value) {
    final v = (value ?? '').replaceAll(' ', '');
    if (v.isEmpty) return 'Please enter your card number.';
    if (v.length < 12) return 'Enter a valid card number.';
    return null;
  }

  static String? expiry(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return 'Required.';
    final parts = v.split('/');
    if (parts.length != 2) return 'Use MM/YY format.';
    final month = int.tryParse(parts[0]);
    final year = int.tryParse(parts[1]);
    if (month == null || year == null || month < 1 || month > 12) {
      return 'Use MM/YY format.';
    }
    final now = DateTime.now();
    final expYear = 2000 + year;
    if (expYear < now.year || (expYear == now.year && month < now.month)) {
      return 'Card has expired.';
    }
    return null;
  }

  static String? cvv(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return 'Required.';
    if (v.length < 3 || v.length > 4 || int.tryParse(v) == null) {
      return 'Invalid CVV.';
    }
    return null;
  }

  static String? zip(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Please enter your PIN code.';
    if (v.length < 4 || int.tryParse(v) == null) return 'Enter a valid PIN.';
    return null;
  }
}