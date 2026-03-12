// lib/services/order_service.dart
import 'dart:convert';
import 'package:http/http.dart' as http;

import '../models/order_model.dart';

class OrderService {
  static const String baseUrl = 'http://172.20.10.7:8090/api/orders';

  Future<Map<String, String>> _getHeaders(String token) async => {
    'Content-Type': 'application/json',
    'Authorization': 'Bearer $token',
  };

  Future<Map<String, dynamic>> createOrder({
    required String token,
    required String deliveryAddress,
    required String deliveryDate,
    required String paymentMethod,
    String? paymentIntentId,
  }) async {
    try {
      final response = await http.post(
        Uri.parse(baseUrl),
        headers: await _getHeaders(token),
        body: jsonEncode({
          'deliveryAddress': deliveryAddress,
          'deliveryDate': deliveryDate,
          'paymentMethod': paymentMethod,
          if (paymentIntentId != null) 'paymentIntentId': paymentIntentId,
        }),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to create order: ${response.body}');
      }
    } catch (e) {
      throw Exception('Network error: $e');
    }
  }

  /// GET /api/orders/my — Мои заказы
  Future<List<Map<String, dynamic>>> getMyOrders(String token) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/my'),
        headers: await _getHeaders(token),
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        return data.map((e) => e as Map<String, dynamic>).toList();
      } else if (response.statusCode == 401) {
        throw Exception('Не авторизован. Пожалуйста, войдите снова.');
      } else {
        throw Exception('Ошибка сервера: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Network error getMyOrders: $e');
    }
  }
  Future<Map<String, dynamic>> updateOrderStatus({
    required String token,
    required int orderId,
    required String newStatus,
  }) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/$orderId/status'),
        headers: await _getHeaders(token),
        body: jsonEncode({'status': newStatus}),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to update order status: ${response.body}');
      }
    } catch (e) {
      throw Exception('Network error updateOrderStatus: $e');
    }
  }
  Future<Order> getOrderDetails({
    required String token,
    required int orderId,
  }) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/$orderId/details'),
        headers: await _getHeaders(token),
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> json = jsonDecode(response.body);
        return Order.fromJson(json);  // 🔥 Конвертируем в Order с items
      } else if (response.statusCode == 404) {
        throw Exception('Заказ не найден');
      } else if (response.statusCode == 401) {
        throw Exception('Не авторизован');
      } else {
        throw Exception('Ошибка сервера: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ getOrderDetails error: $e');
      throw Exception('Network error: $e');
    }
  }

}