import 'package:bookstore_app/models/address.dart';
import 'package:bookstore_app/models/book.dart';
import 'package:bookstore_app/models/cart.dart';
import 'package:bookstore_app/models/order.dart';
import 'package:bookstore_app/models/payment_method.dart';
import 'package:bookstore_app/models/review.dart';
import 'package:bookstore_app/models/user_model.dart';
import 'package:bookstore_app/config/constants.dart';
import 'package:flutter_test/flutter_test.dart';

Book _book({
  String id = 'b1',
  double price = 499.0,
  int stockQuantity = 5,
}) =>
    Book(
      id: id,
      title: 'Dart in Action',
      author: 'Jane Doe',
      genre: 'Programming',
      description: 'A book about Dart.',
      coverImageUrl: 'https://example.com/cover.jpg',
      price: price,
      rating: 4.5,
      reviewCount: 12,
      stockQuantity: stockQuantity,
      isBestseller: true,
      isNewArrival: false,
      publishedDate: DateTime(2024, 1, 1),
      createdAt: DateTime(2024, 2, 1),
    );

void main() {
  group('Book', () {
    test('fromMap parses Firestore document', () {
      final book = Book.fromMap('b1', {
        'title': 'Dart in Action',
        'author': 'Jane Doe',
        'genre': 'Programming',
        'description': 'A book about Dart.',
        'coverImageUrl': 'https://example.com/cover.jpg',
        'price': 499.0,
        'rating': 4.5,
        'reviewCount': 12,
        'stockQuantity': 5,
        'isBestseller': true,
        'isNewArrival': false,
      });
      expect(book.id, 'b1');
      expect(book.title, 'Dart in Action');
      expect(book.genre, 'Programming');
      expect(book.price, 499.0);
      expect(book.rating, 4.5);
      expect(book.reviewCount, 12);
      expect(book.isBestseller, isTrue);
      expect(book.isNewArrival, isFalse);
    });

    test('fromMap defaults for missing fields', () {
      final book = Book.fromMap('b2', const {});
      expect(book.price, 0);
      expect(book.rating, 0);
      expect(book.inStock, isFalse);
      expect(book.reviewCount, 0);
    });

    test('inStock reflects stockQuantity', () {
      expect(_book(stockQuantity: 0).inStock, isFalse);
      expect(_book(stockQuantity: 1).inStock, isTrue);
    });

    test('copyWith overrides only provided fields', () {
      final updated = _book().copyWith(price: 599.0, isBestseller: false);
      expect(updated.price, 599.0);
      expect(updated.isBestseller, isFalse);
      expect(updated.title, 'Dart in Action');
      expect(updated.id, 'b1');
    });

    test('toMap round-trips', () {
      final book = _book();
      final map = book.toMap()..remove('publishedDate')..remove('createdAt');
      final restored = Book.fromMap('b1', map);
      expect(restored.title, book.title);
      expect(restored.price, book.price);
      expect(restored.rating, book.rating);
      expect(restored.isBestseller, book.isBestseller);
    });
  });

  group('CartItem', () {
    test('lineTotal multiplies price by quantity', () {
      const item = CartItem(
        bookId: 'b1',
        title: 'T',
        coverImageUrl: '',
        quantity: 3,
        priceAtTime: 100.0,
      );
      expect(item.lineTotal, 300.0);
    });

    test('fromBook snapshots the current price', () {
      final item = CartItem.fromBook(_book(price: 250.0), quantity: 2);
      expect(item.bookId, 'b1');
      expect(item.priceAtTime, 250.0);
      expect(item.quantity, 2);
      expect(item.lineTotal, 500.0);
    });
  });

  group('Cart', () {
    test('itemCount sums quantities and subtotal sums line totals', () {
      final cart = Cart(
        userId: 'u1',
        items: const [
          CartItem(
            bookId: 'b1',
            title: 'T',
            coverImageUrl: '',
            quantity: 2,
            priceAtTime: 100.0,
          ),
          CartItem(
            bookId: 'b2',
            title: 'T2',
            coverImageUrl: '',
            quantity: 1,
            priceAtTime: 50.0,
          ),
        ],
      );
      expect(cart.itemCount, 3);
      expect(cart.subtotal, 250.0);
      expect(cart.isEmpty, isFalse);
    });

    test('fromMap parses items list', () {
      final cart = Cart.fromMap('u1', {
        'items': [
          {'bookId': 'b1', 'title': 'T', 'coverImageUrl': '', 'quantity': 2, 'priceAtTime': 10.0},
        ],
        'totalAmount': 20.0,
      });
      expect(cart.items.length, 1);
      expect(cart.items.first.quantity, 2);
      expect(cart.totalAmount, 20.0);
    });
  });

  group('Order', () {
    Order sampleOrder({String status = 'pending'}) => Order(
          id: 'o1',
          userId: 'u1',
          items: const [
            OrderItem(
              bookId: 'b1',
              title: 'T',
              author: 'A',
              coverImageUrl: '',
              quantity: 2,
              price: 100.0,
            ),
          ],
          totalAmount: 220.0,
          shippingAddress: const Address(
            id: 'a1',
            street: '1 Main St',
            city: 'Mumbai',
            state: 'MH',
            zip: '400001',
            country: 'India',
          ),
          paymentMethod: const PaymentMethod(
            id: 'pm1',
            type: 'visa',
            last4: '4242',
            expiry: '12/28',
          ),
          status: status,
          trackingId: 'TRK123',
          orderDate: DateTime(2024, 1, 1),
        );

    test('itemCount and totalAmount', () {
      final order = sampleOrder();
      expect(order.itemCount, 2);
      expect(order.totalAmount, 220.0);
    });

    test('status helpers', () {
      expect(sampleOrder(status: 'pending').isCancellable, isTrue);
      expect(sampleOrder(status: 'confirmed').isCancellable, isFalse);
      expect(sampleOrder(status: 'shipped').isActive, isTrue);
      expect(sampleOrder(status: 'delivered').isActive, isFalse);
      expect(sampleOrder(status: 'cancelled').isActive, isFalse);
    });

    test('every non-terminal status stays active', () {
      for (final status in ['pending', 'confirmed', 'shipped', 'processing', 'preparing']) {
        final order = sampleOrder(status: status);
        expect(order.isActive, isTrue, reason: 'status "$status" should be active');
        expect(order.isPast, isFalse, reason: 'status "$status" should not be past');
      }
    });

    test('delivered and cancelled are past', () {
      for (final status in ['delivered', 'cancelled']) {
        final order = sampleOrder(status: status);
        expect(order.isActive, isFalse, reason: 'status "$status" should be past');
        expect(order.isPast, isTrue, reason: 'status "$status" should be past');
      }
    });

    test('active and past are strict complements', () {
      for (final status in ['pending', 'confirmed', 'shipped', 'delivered', 'cancelled']) {
        final order = sampleOrder(status: status);
        expect(order.isActive, isNot(order.isPast));
      }
    });

    test('copyWith updates status', () {
      expect(sampleOrder().copyWith(status: 'shipped').status, 'shipped');
    });

    test('fromMap/toMap round-trip', () {
      final order = sampleOrder();
      final map = order.toMap()..remove('orderDate')..remove('updatedAt');
      final restored = Order.fromMap('o1', map);
      expect(restored.status, order.status);
      expect(restored.totalAmount, order.totalAmount);
      expect(restored.items.length, order.items.length);
      expect(restored.shippingAddress.city, 'Mumbai');
      expect(restored.paymentMethod.last4, '4242');
    });

    test('fromMap is defensive about timestamps (DateTime, String, null)', () {
      final withDateTime = Order.fromMap('o1', {
        'userId': 'u1',
        'items': [],
        'totalAmount': 10.0,
        'shippingAddress': {},
        'paymentMethod': {},
        'status': 'pending',
        'orderDate': DateTime(2024, 1, 2, 3, 4),
        'updatedAt': DateTime(2024, 1, 3),
      });
      expect(withDateTime.orderDate, DateTime(2024, 1, 2, 3, 4));
      expect(withDateTime.updatedAt, DateTime(2024, 1, 3));

      final withString = Order.fromMap('o2', {
        'userId': 'u1',
        'items': [],
        'totalAmount': 10.0,
        'shippingAddress': {},
        'paymentMethod': {},
        'status': 'pending',
        'orderDate': '2024-02-02T00:00:00.000',
      });
      expect(withString.orderDate, DateTime(2024, 2, 2));

      final withNull = Order.fromMap('o3', {
        'userId': 'u1',
        'items': [],
        'totalAmount': 10.0,
        'shippingAddress': {},
        'paymentMethod': {},
        'status': 'pending',
      });
      expect(withNull.orderDate, isNull);
    });

    test('fromMap skips malformed items without crashing', () {
      final order = Order.fromMap('o1', {
        'userId': 'u1',
        'items': [
          {'bookId': 'b1', 'title': 'Ok', 'quantity': 1, 'price': 5.0},
          null,
          'not a map',
          42,
        ],
        'totalAmount': 5.0,
        'shippingAddress': {},
        'paymentMethod': {},
        'status': 'pending',
      });
      expect(order.items.length, 1);
      expect(order.items.first.title, 'Ok');
    });

    test('fromMap uses legacy total field when totalAmount missing', () {
      final order = Order.fromMap('o1', {
        'userId': 'u1',
        'items': [
          {'bookId': 'b1', 'title': 'Ok', 'quantity': 2, 'price': 50.0},
        ],
        'total': 100.0,
        'shippingAddress': {},
        'paymentMethod': {},
        'status': 'delivered',
      });
      expect(order.totalAmount, 100.0);
      expect(order.isPast, isTrue);
    });

    test('fromMap defaults status to pending when missing', () {
      final order = Order.fromMap('o1', {
        'userId': 'u1',
        'items': [],
        'shippingAddress': {},
        'paymentMethod': {},
      });
      expect(order.status, OrderStatus.pending);
      expect(order.isActive, isTrue);
    });

    test('fromMap defaults paymentType to card for old orders', () {
      final order = Order.fromMap('o1', {
        'userId': 'u1',
        'items': [],
        'shippingAddress': {},
        'paymentMethod': {},
        'status': 'pending',
      });
      expect(order.paymentType, PaymentType.card);
      expect(order.isCod, isFalse);
    });

    test('fromMap reads paymentType cod', () {
      final order = Order.fromMap('o1', {
        'userId': 'u1',
        'items': [],
        'shippingAddress': {},
        'paymentMethod': {},
        'status': 'pending',
        'paymentType': PaymentType.cod,
      });
      expect(order.paymentType, PaymentType.cod);
      expect(order.isCod, isTrue);
    });

    test('toMap writes paymentType', () {
      const order = Order(
        id: 'o1',
        userId: 'u1',
        items: [],
        totalAmount: 1.0,
        shippingAddress: Address(
            id: 'a', street: 's', city: 'c', state: 'st', zip: '000',
            country: 'X'),
        paymentMethod: PaymentMethod(
            id: '', type: 'card', last4: '4242', expiry: '08/28'),
        status: 'pending',
        trackingId: 'BK1',
        paymentType: PaymentType.cod,
      );
      expect(order.toMap()['paymentType'], PaymentType.cod);
    });
  });

  group('Address (extended fields)', () {
    test('fromMap defaults new fields to null for old docs', () {
      final a = Address.fromMap({
        'id': 'a1',
        'street': '1 Main St',
        'city': 'Mumbai',
        'state': 'MH',
        'zip': '400001',
        'country': 'India',
      });
      expect(a.fullName, isNull);
      expect(a.phone, isNull);
      expect(a.apartment, isNull);
      expect(a.latitude, isNull);
      expect(a.longitude, isNull);
      expect(a.formattedAddress, isNull);
      expect(a.oneLine, contains('1 Main St'));
    });

    test('toMap omits null extended fields; includes set ones', () {
      final a = Address(
        id: 'a1',
        street: '1 Main St',
        city: 'Mumbai',
        state: 'MH',
        zip: '400001',
        country: 'India',
        fullName: 'Jane',
        latitude: 19.07,
        longitude: 72.83,
      );
      final m = a.toMap();
      expect(m['fullName'], 'Jane');
      expect(m['latitude'], 19.07);
      expect(m['longitude'], 72.83);
      expect(m.containsKey('apartment'), isFalse);
    });

    test('fromMap parses numeric lat/long from int or double or string', () {
      final fromInt = Address.fromMap({'latitude': 19, 'longitude': 72});
      final fromDouble =
          Address.fromMap({'latitude': 19.07, 'longitude': 72.83});
      final fromStr =
          Address.fromMap({'latitude': '19.07', 'longitude': '72.83'});
      final fromNull = Address.fromMap({});
      expect(fromInt.latitude, 19.0);
      expect(fromDouble.longitude, 72.83);
      expect(fromStr.latitude, 19.07);
      expect(fromNull.latitude, isNull);
    });
  });

  group('Address', () {
    test('oneLine composes full address', () {
      const a = Address(
        id: 'a1',
        street: '1 Main St',
        city: 'Mumbai',
        state: 'MH',
        zip: '400001',
        country: 'India',
      );
      expect(a.oneLine, contains('1 Main St'));
      expect(a.oneLine, contains('Mumbai'));
      expect(a.oneLine, contains('400001'));
    });
  });

  group('Review', () {
    test('docId is bookId_userId', () {
      expect(Review.docId('b1', 'u1'), 'b1_u1');
    });

    test('isLikedBy checks likedBy list', () {
      final review = Review(
        id: 'b1_u1',
        bookId: 'b1',
        userId: 'u1',
        userName: 'A',
        rating: 5,
        reviewText: 'Great book!',
        likedBy: ['u2'],
      );
      expect(review.isLikedBy('u2'), isTrue);
      expect(review.isLikedBy('u3'), isFalse);
    });

    test('ratingDistribution groups by star value', () {
      final r = Review(
        id: 'b1_u1',
        bookId: 'b1',
        userId: 'u1',
        userName: 'A',
        rating: 5,
        reviewText: 'Great book!',
      );
      expect(ratingDistribution([r]), {1: 0, 2: 0, 3: 0, 4: 0, 5: 1});
    });

    test('bookRatingFrom computes average and count', () {
      final reviews = [
        Review(id: 'a', bookId: 'b1', userId: 'u1', userName: 'A', rating: 4, reviewText: 'x'),
        Review(id: 'b', bookId: 'b1', userId: 'u2', userName: 'B', rating: 5, reviewText: 'y'),
      ];
      final (avg: avg, count: count) = bookRatingFrom(reviews);
      expect(avg, 4.5);
      expect(count, 2);
    });
  });

  group('AppUser', () {
    test('fromMap defaults for missing fields', () {
      final user = AppUser.fromMap('u1', {'name': 'Test'});
      expect(user.uid, 'u1');
      expect(user.name, 'Test');
      expect(user.isAdmin, isFalse);
    });

    test('isAdmin honors role', () {
      final admin = AppUser.fromMap('u1', {'name': 'A', 'isAdmin': true});
      final customer = AppUser.fromMap('u2', {'name': 'B'});
      expect(admin.isAdmin, isTrue);
      expect(customer.isAdmin, isFalse);
    });

    test('isInWishlist checks wishlist', () {
      final user = AppUser.fromMap('u1', {'wishlist': ['b1', 'b2']});
      expect(user.isInWishlist('b1'), isTrue);
      expect(user.isInWishlist('b9'), isFalse);
    });
  });
}