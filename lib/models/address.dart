/// Shipping address model stored in the user document.
class Address {
  final String id;
  final String street;
  final String city;
  final String state;
  final String zip;
  final String country;
  final bool isDefault;

  // Extended fields (all nullable for backward compatibility with old docs
  // that do not contain them).
  final String? fullName;
  final String? phone;
  final String? apartment;
  final double? latitude;
  final double? longitude;
  final String? formattedAddress;

  const Address({
    required this.id,
    required this.street,
    required this.city,
    required this.state,
    required this.zip,
    required this.country,
    this.isDefault = false,
    this.fullName,
    this.phone,
    this.apartment,
    this.latitude,
    this.longitude,
    this.formattedAddress,
  });

  Address copyWith({
    String? id,
    String? street,
    String? city,
    String? state,
    String? zip,
    String? country,
    bool? isDefault,
    String? fullName,
    String? phone,
    String? apartment,
    double? latitude,
    double? longitude,
    String? formattedAddress,
  }) {
    return Address(
      id: id ?? this.id,
      street: street ?? this.street,
      city: city ?? this.city,
      state: state ?? this.state,
      zip: zip ?? this.zip,
      country: country ?? this.country,
      isDefault: isDefault ?? this.isDefault,
      fullName: fullName ?? this.fullName,
      phone: phone ?? this.phone,
      apartment: apartment ?? this.apartment,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      formattedAddress: formattedAddress ?? this.formattedAddress,
    );
  }

  factory Address.fromMap(Map<String, dynamic> map) {
    return Address(
      id: map['id'] as String? ?? '',
      street: map['street'] as String? ?? '',
      city: map['city'] as String? ?? '',
      state: map['state'] as String? ?? '',
      zip: map['zip'] as String? ?? '',
      country: map['country'] as String? ?? 'Pakistan',
      isDefault: map['isDefault'] as bool? ?? false,
      fullName: map['fullName'] as String?,
      phone: map['phone'] as String?,
      apartment: map['apartment'] as String?,
      latitude: _toDouble(map['latitude']),
      longitude: _toDouble(map['longitude']),
      formattedAddress: map['formattedAddress'] as String?,
    );
  }

  static double? _toDouble(dynamic v) {
    if (v == null) return null;
    if (v is double) return v;
    if (v is int) return v.toDouble();
    if (v is String) return double.tryParse(v);
    return null;
  }

  Map<String, dynamic> toMap() {
    final m = <String, dynamic>{
      'id': id,
      'street': street,
      'city': city,
      'state': state,
      'zip': zip,
      'country': country,
      'isDefault': isDefault,
    };
    if (fullName != null) m['fullName'] = fullName;
    if (phone != null) m['phone'] = phone;
    if (apartment != null) m['apartment'] = apartment;
    if (latitude != null) m['latitude'] = latitude;
    if (longitude != null) m['longitude'] = longitude;
    if (formattedAddress != null) m['formattedAddress'] = formattedAddress;
    return m;
  }

  String get oneLine => '$street, $city, $state - $zip, $country';
}