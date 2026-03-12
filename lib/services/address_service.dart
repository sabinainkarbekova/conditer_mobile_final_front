import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/address.dart';
import '../models/user_delivery_address.dart';
import '../models/address_response.dart'; // 🔥 Добавляем новую модель
import '../services/auth_service.dart';

class AddressService {
  final AuthService _authService;
  final String baseUrl;

  AddressService(this._authService, {required this.baseUrl});

  // Получить доступные точки самовывоза
  Future<List<Address>> getAvailablePickupPoints() async {
    final result = await _authService.getAvailablePickupPoints();
    if (result == null) throw Exception('Не удалось загрузить точки самовывоза');
    return result;
  }

  Future<String?> getToken() async {
    return await _authService.getToken();
  }

  // Получить адреса доставки пользователя
  Future<List<UserDeliveryAddress>> getUserDeliveryAddresses() async {
    final token = await _authService.getToken();
    if (token == null) throw Exception('Токен не найден');

    final result = await _authService.getUserDeliveryAddresses(token);
    if (result == null) throw Exception('Не удалось загрузить адреса доставки');
    return result;
  }

  // 🔥 Новый метод: получить все адреса (доставка + самовывоз)
  Future<List<AddressResponse>> getAllAddressesWithPickup() async {
    final token = await _authService.getToken();
    if (token == null) throw Exception('Токен не найден');

    final result = await _authService.getAllAddressesWithPickup(token);
    if (result == null) throw Exception('Не удалось загрузить все адреса');
    return result;
  }

  // 🔥 Новый метод: выбрать точку самовывоза
  Future<void> selectPickupAddress(int addressId) async {
    final token = await _authService.getToken();
    if (token == null) throw Exception('Токен не найден');

    final success = await _authService.selectPickupAddress(token, addressId);
    if (!success) throw Exception('Не удалось выбрать точку самовывоза');
  }

  Future<void> createUserDeliveryAddress({
    required String street,
    required String city,
    required String house,
    String? apartment,
    String? postalCode,
    String? country,
  }) async {
    final token = await _authService.getToken();
    if (token == null) throw Exception('Токен не найден');

    print('DEBUG: Token = $token');
    print('DEBUG: Sending address data: street=$street, city=$city, house=$house');

    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/addresses/user/delivery/create'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'street': street,
          'city': city,
          'house': house,
          'apartment': apartment,
          'postalCode': postalCode,
          'country': country,
        }),
      );

      print('Ответ от /addresses/user/delivery/create: ${response.statusCode}, ${response.body}');

      if (response.statusCode == 200) {
        return;
      } else {
        throw Exception('Ошибка при создании адреса: ${response.body}');
      }
    } catch (e) {
      print('Ошибка при создании адреса: $e');
      rethrow;
    }
  }

  // Удалить адрес доставки
  Future<void> removeUserDeliveryAddress(int addressLinkId) async {
    final token = await _authService.getToken();
    if (token == null) throw Exception('Токен не найден');

    final success = await _authService.removeUserDeliveryAddress(token, addressLinkId);
    if (!success) throw Exception('Не удалось удалить адрес доставки');
  }

  Future<void> setDefaultAddress(int addressLinkId) async {
    final token = await _authService.getToken();
    if (token == null) throw Exception('Токен не найден');

    final success = await _authService.setDefaultAddress(token, addressLinkId);
    if (!success) throw Exception('Не удалось установить адрес по умолчанию');
  }

  // Удалить точку самовывоза (админ)
  Future<void> deletePickupPoint(int addressId) async {
    final token = await _authService.getToken();
    if (token == null) throw Exception('Токен не найден');

    final success = await _authService.deletePickupPoint(token, addressId);
    if (!success) throw Exception('Не удалось удалить точку самовывоза');
  }
}