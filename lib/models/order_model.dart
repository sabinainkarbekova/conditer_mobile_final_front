import 'dart:convert';

import 'package:conditer_mobile/models/product.dart';

class Order {
  final int id;
  final String status;
  final double totalPrice;
  final String deliveryAddress;
  final String? paymentMethod;
  final DateTime? createdAt;
  final List<OrderItem> items;  // 🔥 Новое поле

  Order({
    required this.id,
    required this.status,
    required this.totalPrice,
    required this.deliveryAddress,
    this.paymentMethod,
    this.createdAt,
    this.items = const [],  // 🔥 По умолчанию пустой список
  });

  factory Order.fromJson(Map<String, dynamic> json) {
    return Order(
      id: json['id'] as int,
      status: json['status'] as String,
      totalPrice: (json['totalPrice'] as num).toDouble(),
      deliveryAddress: json['deliveryAddress'] as String,
      paymentMethod: json['paymentMethod'],
      createdAt: json['createdAt'] != null ? DateTime.parse(json['createdAt']) : null,
      // 🔥 Парсим orderItems (бэкенд возвращает именно так)
      items: json['orderItems'] != null
          ? (json['orderItems'] as List)
          .map((itemJson) => OrderItem.fromJson(itemJson as Map<String, dynamic>))
          .toList()
          : [],
    );
  }

  @override
  String toString() {
    return 'Order{id: $id, status: $status, total: $totalPrice, items: ${items.length}}';
  }
}

// 🔥 НОВЫЙ класс для элемента заказа
class OrderItem {
  final int? id;
  final int quantity;
  final double price;
  final Product? product;  // 🔥 Если бэкенд возвращает продукт

  OrderItem({
    this.id,
    required this.quantity,
    required this.price,
    this.product,
  });

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    return OrderItem(
      id: json['id'] as int?,
      quantity: json['quantity'] as int,
      price: (json['price'] as num).toDouble(),
      // 🔥 Парсим продукт, если он есть в JSON
      product: json['product'] != null
          ? Product.fromJson(json['product'] as Map<String, dynamic>)
          : null,
    );
  }

// 🔥 Упрощённая версия, если product не возвращается:
/*
  factory OrderItem.fromJson(Map<String, dynamic> json) {
    return OrderItem(
      quantity: json['quantity'] as int,
      price: (json['price'] as num).toDouble(),
    );
  }
  */
}

// 🔥 OrderRequest (без изменений, оставляем как было)
class OrderRequest {
  final String deliveryAddress;
  final String deliveryDate;
  final String paymentMethod;

  OrderRequest({
    required this.deliveryAddress,
    required this.deliveryDate,
    required this.paymentMethod,
  });

  Map<String, dynamic> toJson() {
    return {
      'deliveryAddress': deliveryAddress,
      'deliveryDate': deliveryDate,
      'paymentMethod': paymentMethod,
    };
  }
}