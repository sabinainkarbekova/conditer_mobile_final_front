class AddressResponse {
  final int id;
  final String? street;
  final String? city;
  final String? country;
  final String? postalCode;
  final String? type; // "DELIVERY" или "PICKUP"
  final bool? isDefault; // Только для DELIVERY

  AddressResponse({
    required this.id,
    this.street,
    this.city,
    this.country,
    this.postalCode,
    this.type,
    this.isDefault,
  });

  factory AddressResponse.fromJson(Map<String, dynamic> json) => AddressResponse(
    id: json['id'],
    street: json['street'] as String?,
    city: json['city'] as String?,
    country: json['country'] as String?,
    postalCode: json['postalCode'] as String?,
    type: json['type'] as String?,
    isDefault: json['isDefault'] as bool?,
  );
}