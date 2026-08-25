import 'package:bookstore_app/utils/formatters.dart';
import 'package:bookstore_app/utils/validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Validators', () {
    test('email accepts valid addresses and rejects invalid ones', () {
      expect(Validators.email('ada@love.dev'), isNull);
      expect(Validators.email('plain'), isNotNull);
      expect(Validators.email(''), isNotNull);
      expect(Validators.email('a@b'), isNotNull);
    });

    test('password requires 6+ characters', () {
      expect(Validators.password('123456'), isNull);
      expect(Validators.password('short'), isNotNull);
      expect(Validators.password(''), isNotNull);
    });

    test('confirmPassword matches the original', () {
      expect(Validators.confirmPassword('123456', '123456'), isNull);
      expect(Validators.confirmPassword('123456', '654321'), isNotNull);
    });

    test('phone is optional but validated when present', () {
      expect(Validators.phone(''), isNull);
      expect(Validators.phone('9876543210'), isNull);
      expect(Validators.phone('123'), isNotNull);
    });

    test('expiry validates MM/YY and rejects expired cards', () {
      expect(Validators.expiry('12/30'), isNull);
      expect(Validators.expiry('13/30'), isNotNull);
      expect(Validators.expiry('01/20'), isNotNull);
      expect(Validators.expiry(''), isNotNull);
    });

    test('cvv requires 3-4 digits', () {
      expect(Validators.cvv('123'), isNull);
      expect(Validators.cvv('12'), isNotNull);
      expect(Validators.cvv('12a'), isNotNull);
    });

    test('reviewText requires 10+ characters', () {
      expect(Validators.reviewText('This book is amazing!'), isNull);
      expect(Validators.reviewText('Too short'), isNotNull);
      expect(Validators.reviewText(''), isNotNull);
    });
  });

  group('Formatters', () {
    test('formats currency with ₹ symbol', () {
      expect(Formatters.price(499), '₹499.00');
      expect(Formatters.price(0), '₹0.00');
    });

    test('compact price drops decimals', () {
      expect(Formatters.priceCompact(499.5), '₹500');
      expect(Formatters.priceCompact(100), '₹100');
    });

    test('initialOf handles single and multi-word names', () {
      expect(Formatters.initialOf('ada'), 'A');
      expect(Formatters.initialOf('ada lovelace'), 'AL');
      expect(Formatters.initialOf(''), '?');
    });

    test('maskCard keeps only last4 visible', () {
      expect(Formatters.maskCard('4242'), endsWith('4242'));
      expect(Formatters.maskCard('4242'), startsWith('••••'));
    });

    test('relativeTime produces friendly strings', () {
      final now = DateTime.now();
      expect(Formatters.relativeTime(now.subtract(const Duration(seconds: 30))), 'Just now');
      expect(
        Formatters.relativeTime(now.subtract(const Duration(minutes: 5))),
        '5 min ago',
      );
      expect(
        Formatters.relativeTime(now.subtract(const Duration(hours: 3))),
        '3 hr ago',
      );
      expect(
        Formatters.relativeTime(now.subtract(const Duration(days: 2))),
        '2 days ago',
      );
    });

    test('date formats as dd MMM yyyy', () {
      expect(Formatters.date(DateTime(2026, 8, 18)), '18 Aug 2026');
    });
  });
}