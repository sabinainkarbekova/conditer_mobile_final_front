class Address {
  final int id;
  final String addressType; // 'DELIVERY' или 'PICKUP'
  final String street;
  final String city;
  final String? postalCode;
  final String? country;
  final bool isActive;

  Address({
    required this.id,
    required this.addressType,
    required this.street,
    required this.city,
    this.postalCode,
    this.country,
    required this.isActive,
  });

  factory Address.fromJson(Map<String, dynamic> json) => Address(
    id: json['id'],
    addressType: json['addressType'],
    street: json['street'],
    city: json['city'],
    postalCode: json['postalCode'],
    country: json['country'],
    isActive: json['isActive'] ?? true,
  );
}