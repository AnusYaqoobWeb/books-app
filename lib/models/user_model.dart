import 'address.dart';
import 'payment_method.dart';

/// Application user model, mirrors the `users/{uid}` Firestore document.
class AppUser {
  final String uid;
  final String name;
  final String email;
  final String phone;
  final String photoURL;
  final bool isAdmin;
  final DateTime? createdAt;
  final List<Address> shippingAddresses;
  final List<PaymentMethod> paymentMethods;
  final List<String> wishlist;

  // Account status fields
  final String accountStatus; // 'active', 'suspended', 'banned'
  final DateTime? statusChangedAt;
  final String? statusChangedBy;
  final String? statusReason;

  static const String statusActive = 'active';
  static const String statusSuspended = 'suspended';
  static const String statusBanned = 'banned';

  const AppUser({
    required this.uid,
    required this.name,
    required this.email,
    this.phone = '',
    this.photoURL = '',
    this.isAdmin = false,
    this.createdAt,
    this.shippingAddresses = const [],
    this.paymentMethods = const [],
    this.wishlist = const [],
    this.accountStatus = statusActive,
    this.statusChangedAt,
    this.statusChangedBy,
    this.statusReason,
  });

  bool get isSuspended => accountStatus == statusSuspended;
  bool get isBanned => accountStatus == statusBanned;
  bool get isActive => accountStatus == statusActive || accountStatus.isEmpty;

  AppUser copyWith({
    String? name,
    String? email,
    String? phone,
    String? photoURL,
    bool? isAdmin,
    List<Address>? shippingAddresses,
    List<PaymentMethod>? paymentMethods,
    List<String>? wishlist,
    String? accountStatus,
    DateTime? statusChangedAt,
    String? statusChangedBy,
    String? statusReason,
  }) {
    return AppUser(
      uid: uid,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      photoURL: photoURL ?? this.photoURL,
      isAdmin: isAdmin ?? this.isAdmin,
      createdAt: createdAt,
      shippingAddresses: shippingAddresses ?? this.shippingAddresses,
      paymentMethods: paymentMethods ?? this.paymentMethods,
      wishlist: wishlist ?? this.wishlist,
      accountStatus: accountStatus ?? this.accountStatus,
      statusChangedAt: statusChangedAt ?? this.statusChangedAt,
      statusChangedBy: statusChangedBy ?? this.statusChangedBy,
      statusReason: statusReason ?? this.statusReason,
    );
  }

  factory AppUser.fromMap(String uid, Map<String, dynamic> map) {
    return AppUser(
      uid: uid,
      name: map['name'] as String? ?? '',
      email: map['email'] as String? ?? '',
      phone: map['phone'] as String? ?? '',
      photoURL: map['photoURL'] as String? ?? '',
      isAdmin: map['isAdmin'] as bool? ?? false,
      createdAt: (map['createdAt'] as dynamic)?.toDate(),
      shippingAddresses: ((map['shippingAddresses'] as List?) ?? const [])
          .map((e) => Address.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList(),
      paymentMethods: ((map['paymentMethods'] as List?) ?? const [])
          .map((e) => PaymentMethod.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList(),
      wishlist: ((map['wishlist'] as List?) ?? const [])
          .map((e) => e.toString())
          .toList(),
      accountStatus: map['accountStatus'] as String? ?? statusActive,
      statusChangedAt: (map['statusChangedAt'] as dynamic)?.toDate(),
      statusChangedBy: map['statusChangedBy'] as String?,
      statusReason: map['statusReason'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name,
      'email': email,
      'phone': phone,
      'photoURL': photoURL,
      'isAdmin': isAdmin,
      'createdAt': createdAt ?? DateTime.now(),
      'shippingAddresses': shippingAddresses.map((a) => a.toMap()).toList(),
      'paymentMethods': paymentMethods.map((p) => p.toMap()).toList(),
      'wishlist': wishlist,
      'accountStatus': accountStatus,
      'statusChangedAt': statusChangedAt,
      'statusChangedBy': statusChangedBy,
      'statusReason': statusReason,
    };
  }

  bool isInWishlist(String bookId) => wishlist.contains(bookId);
}
