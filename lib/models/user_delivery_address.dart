import 'address.dart';

class UserDeliveryAddress {
  final int id;
  final int userId;
  final Address address;
  final bool isDefault;

  UserDeliveryAddress({
    required this.id,
    required this.userId,
    required this.address,
    required this.isDefault,
  });

  factory UserDeliveryAddress.fromJson(Map<String, dynamic> json) => UserDeliveryAddress(
    id: json['id'],
    userId: json['userId'],
    address: Address.fromJson(json['address']),
    isDefault: json['isDefault'] ?? false,
  );
}