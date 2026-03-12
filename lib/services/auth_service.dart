import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/address.dart';
import '../models/user_delivery_address.dart';
import '../models/address_response.dart';
import '../models/payment_card.dart';
import 'package:crypto/crypto.dart';

class AuthService {
  static const String baseUrl = 'http://localhost:8090';
  static const String authUrl = '$baseUrl/api/auth';
  static const String userUrl = '$baseUrl/api/user';

  String _decodeBase64(String str) {
    String output = str.replaceAll('-', '+').replaceAll('_', '/');
    switch (output.length % 4) {
      case 0:
        break;
      case 2:
        output += '==';
        break;
      case 3:
        output += '=';
        break;
      default:
        throw Exception('Illegal base64url string!');
    }
    return utf8.decode(base64Url.decode(output));
  }

  Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('jwt_token', token);
    await prefs.setString('token', token); // Сохраняем также под старым ключом для совместимости
    print('Токен сохранён: $token');
  }

  Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token') ?? prefs.getString('jwt_token');
    print('Токен из SharedPreferences: $token');
    return token;
  }

  Future<void> clearStoredUserData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    await prefs.remove('role');
    await prefs.remove('jwt_token');
    print('Хранилище очищено');
  }

  // Удалить токен (при выходе из аккаунта)
  Future<void> removeToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('jwt_token');
    await prefs.remove('token');
    print('Токен удалён');
  }

  // РЕГИСТРАЦИЯ
  Future<Map<String, dynamic>> register(String username, String password, {String? email, String? phoneNumber}) async {
    final body = {
      'username': username,
      'password': password,
    };

    if (email != null) body['email'] = email;
    if (phoneNumber != null) body['phoneNumber'] = phoneNumber;

    final response = await http.post(
      Uri.parse('$authUrl/register'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(body),
    );

    print('Статус код: ${response.statusCode}');
    print('Тело ответа: ${response.body}');

    if (response.statusCode == 200) {
      if (response.body.isEmpty) {
        print('Ошибка: ответ сервера пустой');
        return {'success': false, 'error': 'Ответ сервера пустой'};
      }

      try {
        final data = jsonDecode(response.body);
        final token = data['token'];
        final role = data['role'] ?? 'USER';

        await saveToken(token);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('role', role);

        return {'success': true, 'token': token, 'role': role};
      } catch (e) {
        print('Ошибка парсинга JSON: $e');
        return {'success': false, 'error': 'Ошибка парсинга данных сервера'};
      }
    } else {
      final errorData = jsonDecode(response.body);
      print('Ошибка регистрации: ${errorData['error']}');
      return {'success': false, 'error': errorData['error']};
    }
  }

  // ВОЙТИ
  Future<Map<String, dynamic>> login(String username, String password) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/auth/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'username': username, 'password': password}),
    );

    print('Статус код: ${response.statusCode}');
    print('Тело ответа: ${response.body}');

    if (response.statusCode == 200) {
      if (response.body.isEmpty) {
        print('Ошибка: ответ сервера пустой');
        return {'success': false, 'error': 'Ответ сервера пустой'};
      }

      try {
        final data = jsonDecode(response.body);
        final token = data['token'];
        final role = data['role'] ?? 'USER';

        await saveToken(token);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('role', role);

        return {'success': true, 'token': token, 'role': role};
      } catch (e) {
        print('Ошибка парсинга JSON: $e');
        return {'success': false, 'error': 'Ошибка парсинга данных сервера'};
      }
    } else {
      final error = jsonDecode(response.body)['error'] ?? 'Ошибка входа';
      return {'success': false, 'error': error};
    }
  }

  // Получить профиль
  Future<Map<String, dynamic>?> getProfile(String token) async {
    try {
      final response = await http.get(
        Uri.parse('$userUrl/profile'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      print('Ответ от /profile: ${response.statusCode}, ${response.body}');

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        print('Ошибка получения профиля: ${response.statusCode}');
        return null;
      }
    } catch (e) {
      print('Ошибка получения профиля: $e');
      return null;
    }
  }

  // Обновить профиль
  Future<Map<String, dynamic>?> updateProfile(String token, {String? username, String? email, String? phoneNumber}) async {
    final body = <String, dynamic>{};

    if (username != null) body['username'] = username;
    if (email != null) body['email'] = email;
    if (phoneNumber != null) body['phoneNumber'] = phoneNumber;

    try {
      final response = await http.put(
        Uri.parse('$userUrl/profile'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(body),
      );

      print('Ответ от /profile (update): ${response.statusCode}, ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data;
      } else {
        final errorData = jsonDecode(response.body);
        print('Ошибка обновления профиля: ${errorData['error']}');
        return {'error': errorData['error']};
      }
    } catch (e) {
      print('Ошибка обновления профиля: $e');
      return {'error': e.toString()};
    }
  }

  // Сменить пароль
  Future<Map<String, dynamic>?> changePassword(String token, String oldPassword, String newPassword) async {
    try {
      final response = await http.put(
        Uri.parse('$userUrl/change-password'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'oldPassword': oldPassword,
          'newPassword': newPassword,
        }),
      );

      print('Ответ от /change-password: ${response.statusCode}, ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data;
      } else {
        final errorData = jsonDecode(response.body);
        print('Ошибка смены пароля: ${errorData['error']}');
        return {'error': errorData['error']};
      }
    } catch (e) {
      print('Ошибка смены пароля: $e');
      return {'error': e.toString()};
    }
  }

  // QR CODE
  Future<Uint8List?> getQRCodeImage(String token) async {
    try {
      final response = await http.get(
        Uri.parse('$userUrl/qrcode'),
        headers: {
          'Authorization': 'Bearer $token',
        },
      );

      print('Ответ от /qrcode: ${response.statusCode}');

      if (response.statusCode == 200) {
        return response.bodyBytes;
      } else {
        print('Ошибка получения QR-кода: ${response.statusCode}');
        return null;
      }
    } catch (e) {
      print('Ошибка получения QR-кода: $e');
      return null;
    }
  }

  // АДМИН: Получить всех пользователей
  Future<List<Map<String, dynamic>>?> getAllUsers(String token) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/admin/users'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      print('Ответ от /admin/users: ${response.statusCode}, ${response.body}');

      if (response.statusCode == 200) {
        final List<dynamic> body = jsonDecode(response.body);
        return body.cast<Map<String, dynamic>>();
      } else {
        print('Ошибка получения списка пользователей: ${response.statusCode}');
        return null;
      }
    } catch (e) {
      print('Ошибка получения списка пользователей: $e');
      return null;
    }
  }

  // АДМИН: Удалить пользователя
  Future<Map<String, dynamic>?> deleteUser(String token, int userId) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/api/admin/users/$userId'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      print('Ответ от /admin/users/$userId (delete): ${response.statusCode}, ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data;
      } else {
        final errorData = jsonDecode(response.body);
        print('Ошибка удаления пользователя: ${errorData['error']}');
        return {'error': errorData['error']};
      }
    } catch (e) {
      print('Ошибка удаления пользователя: $e');
      return {'error': e.toString()};
    }
  }

  // АДМИН: Изменить роль пользователя
  Future<Map<String, dynamic>?> changeUserRole(String token, int userId, String newRole) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/api/admin/users/$userId/role'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'role': newRole}),
      );

      print('Ответ от /admin/users/$userId/role (put): ${response.statusCode}, ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data;
      } else {
        final errorData = jsonDecode(response.body);
        print('Ошибка изменения роли пользователя: ${errorData['error']}');
        return {'error': errorData['error']};
      }
    } catch (e) {
      print('Ошибка изменения роли пользователя: $e');
      return {'error': e.toString()};
    }
  }

  // ========== НОВЫЕ МЕТОДЫ: РАБОТА С АДРЕСАМИ ==========

  // Получить доступные точки самовывоза (публично)
  Future<List<Address>?> getAvailablePickupPoints() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/addresses/public/pickup'),
        headers: {
          'Content-Type': 'application/json',
        },
      );

      print('Ответ от /addresses/public/pickup: ${response.statusCode}, ${response.body}');

      if (response.statusCode == 200) {
        final List<dynamic> body = jsonDecode(response.body);
        return body.map((json) => Address.fromJson(json)).toList();
      } else {
        print('Ошибка получения точек самовывоза: ${response.statusCode}');
        return null;
      }
    } catch (e) {
      print('Ошибка получения точек самовывоза: $e');
      return null;
    }
  }

  // Получить адреса доставки пользователя
  Future<List<UserDeliveryAddress>?> getUserDeliveryAddresses(String token) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/addresses/user/delivery'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      print('Ответ от /addresses/user/delivery: ${response.statusCode}, ${response.body}');

      if (response.statusCode == 200) {
        final List<dynamic> body = jsonDecode(response.body);
        return body.map((json) => UserDeliveryAddress.fromJson(json)).toList();
      } else {
        print('Ошибка получения адресов доставки: ${response.statusCode}');
        return null;
      }
    } catch (e) {
      print('Ошибка получения адресов доставки: $e');
      return null;
    }
  }

  // Добавить адрес доставки пользователю
  Future<UserDeliveryAddress?> addUserDeliveryAddress(String token, int addressId) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/addresses/user/delivery?addressId=$addressId'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      print('Ответ от /addresses/user/delivery: ${response.statusCode}, ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return UserDeliveryAddress.fromJson(data);
      } else {
        print('Ошибка добавления адреса доставки: ${response.statusCode}');
        return null;
      }
    } catch (e) {
      print('Ошибка добавления адреса доставки: $e');
      return null;
    }
  }

  Future<bool> setDefaultAddress(String token, int addressLinkId) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/api/addresses/user/delivery/$addressLinkId/set-default'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      print('Ответ от /addresses/user/delivery/$addressLinkId/set-default: ${response.statusCode}, ${response.body}');

      return response.statusCode == 200;
    } catch (e) {
      print('Ошибка установки адреса по умолчанию: $e');
      return false;
    }
  }

  // Получить все адреса (доставки + самовывоз)
  Future<List<AddressResponse>?> getAllAddressesWithPickup(String token) async {
    try {
      print('DEBUG: Вызов /addresses/user/addresses-with-pickup с токеном: $token');

      final response = await http.get(
        Uri.parse('$baseUrl/api/addresses/user/addresses-with-pickup'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      print('Ответ от /addresses/user/addresses-with-pickup: ${response.statusCode}, ${response.body}');

      if (response.statusCode == 200) {
        final List<dynamic> body = jsonDecode(response.body);
        print('DEBUG: Получено ${body.length} адресов');
        return body.map((json) => AddressResponse.fromJson(json)).toList();
      } else {
        print('Ошибка получения всех адресов: ${response.statusCode}');
        return null;
      }
    } catch (e) {
      print('Ошибка получения всех адресов: $e');
      return null;
    }
  }

  // Выбрать точку самовывоза
  Future<bool> selectPickupAddress(String token, int addressId) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/api/addresses/user/select-pickup/$addressId'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      print('Ответ от /addresses/user/select-pickup/$addressId: ${response.statusCode}, ${response.body}');

      return response.statusCode == 200;
    } catch (e) {
      print('Ошибка выбора точки самовывоза: $e');
      return false;
    }
  }

  // Удалить адрес доставки пользователя
  Future<bool> removeUserDeliveryAddress(String token, int addressLinkId) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/api/addresses/user/delivery/$addressLinkId'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      print('Ответ от /addresses/user/delivery/$addressLinkId (delete): ${response.statusCode}, ${response.body}');

      return response.statusCode == 200;
    } catch (e) {
      print('Ошибка удаления адреса доставки: $e');
      return false;
    }
  }

  // АДМИН: Удалить точку самовывоза
  Future<bool> deletePickupPoint(String token, int addressId) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/api/addresses/admin/pickup/$addressId'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      print('Ответ от /addresses/admin/pickup/$addressId (delete): ${response.statusCode}, ${response.body}');

      return response.statusCode == 200;
    } catch (e) {
      print('Ошибка удаления точки самовывоза: $e');
      return false;
    }
  }

  // Удалить аккаунт
  Future<Map<String, dynamic>?> deleteOwnAccount(String token) async {
    try {
      final response = await http.delete(
        Uri.parse('$userUrl/delete'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200 || response.statusCode == 204) {
        return {'success': true};
      } else {
        final errorData = jsonDecode(response.body);
        return {'error': errorData['error'] ?? 'Unknown error'};
      }
    } catch (e) {
      return {'error': e.toString()};
    }
  }

  // ---------- МЕТОДЫ ДЛЯ КАРТ ----------

  // Добавить карту
  Future<Map<String, dynamic>?> addCard(String token, Map<String, dynamic> cardData) async {
    try {
      final dataToSend = Map<String, dynamic>.from(cardData);
      dataToSend.remove('securityCode');

      final response = await http.post(
        Uri.parse('$baseUrl/api/cards/add'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(dataToSend),
      );

      print('Ответ от /cards/add: ${response.statusCode}, ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data;
      } else {
        final errorData = jsonDecode(response.body);
        print('Ошибка добавления карты: ${errorData['error']}');
        return {'error': errorData['error']};
      }
    } catch (e) {
      print('Ошибка добавления карты: $e');
      return {'error': e.toString()};
    }
  }

  // Получить карты
  Future<List<PaymentCard>?> getCards(String token) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/cards/list'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      print('Ответ от /cards/list: ${response.statusCode}, ${response.body}');

      if (response.statusCode == 200) {
        final List<dynamic> body = jsonDecode(response.body);
        return body.map((json) => PaymentCard.fromJson(json)).toList();
      } else {
        print('Ошибка получения карт: ${response.statusCode}');
        return null;
      }
    } catch (e) {
      print('Ошибка получения карт: $e');
      return null;
    }
  }

  // Удалить карту
  Future<Map<String, dynamic>?> deleteCard(String token, int cardId) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/api/cards/$cardId'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      print('Ответ от /cards/$cardId (delete): ${response.statusCode}, ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data;
      } else {
        final errorData = jsonDecode(response.body);
        print('Ошибка удаления карты: ${errorData['error']}');
        return {'error': errorData['error']};
      }
    } catch (e) {
      print('Ошибка удаления карты: $e');
      return {'error': e.toString()};
    }
  }

  // Установить карту по умолчанию
  Future<Map<String, dynamic>?> setDefaultCard(String token, int cardId) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/api/cards/$cardId/default'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      print('Ответ от /cards/$cardId/default: ${response.statusCode}, ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data;
      } else {
        final errorData = jsonDecode(response.body);
        print('Ошибка установки карты по умолчанию: ${errorData['error']}');
        return {'error': errorData['error']};
      }
    } catch (e) {
      print('Ошибка установки карты по умолчанию: $e');
      return {'error': e.toString()};
    }
  }

  Future<int?> getUserIdFromToken() async {
    final token = await getToken();
    if (token == null || token.isEmpty) {
      print('❌ No token found to extract user ID');
      return null;
    }

    try {
      // Разделяем токен на части
      final parts = token.split('.');
      if (parts.length != 3) {
        print('❌ Invalid token format');
        throw Exception('Invalid token format');
      }

      // Декодируем payload (вторая часть)
      final payload = _decodeBase64(parts[1]);
      final payloadJson = json.decode(payload);

      // Предполагаем, что ID пользователя хранится в поле 'id' в токене.
      // Проверьте, как именно вы записываете ID в токен в вашем бэкенде (JwtTokenUtil).
      // Если там используется другое имя поля, например, 'userId', используйте его.
      final userId = payloadJson['id']; // <--- ИЗМЕНИТЕ НА 'userId' если так в токене

      if (userId == null) {
        print('❌ User ID not found in token payload');
        return null;
      }

      // Возвращаем как int, предполагая, что ID - это число
      return int.tryParse(userId.toString()); // Преобразуем к String на всякий случай, затем к int

    } catch (e) {
      print('❌ Error decoding token to get user ID: $e');
      return null;
    }
  }
}