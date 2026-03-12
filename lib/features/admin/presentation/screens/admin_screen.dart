import 'package:flutter/material.dart';
import '../../../../services/auth_service.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

class AdminPanelScreen extends StatefulWidget {
  const AdminPanelScreen({super.key});

  @override
  _AdminPanelScreenState createState() => _AdminPanelScreenState();
}

class _AdminMenuItem {
  final String title;
  final IconData icon;

  _AdminMenuItem({required this.title, required this.icon});
}

class _PickupPoint {
  final int id;
  final String street;
  final String city;
  final String? postalCode;
  final String? country;
  final bool active;

  _PickupPoint({
    required this.id,
    required this.street,
    required this.city,
    this.postalCode,
    this.country,
    required this.active,
  });

  factory _PickupPoint.fromJson(Map<String, dynamic> json) {
    return _PickupPoint(
      id: json['id'],
      street: json['street'],
      city: json['city'],
      postalCode: json['postalCode'],
      country: json['country'],
      active: json['active'] ?? true,
    );
  }
}

class _AdminPanelScreenState extends State<AdminPanelScreen> {
  // --- Меню ---
  int _selectedMenuIndex = 0;
  final List<_AdminMenuItem> _menuItems = [
    _AdminMenuItem(title: 'Users', icon: Icons.people),
    _AdminMenuItem(title: 'Pickup Points', icon: Icons.store),
  ];

  // --- Состояния для пользователей ---
  List<Map<String, dynamic>> _users = [];
  bool _isLoadingUsers = true;
  String? _userError;

  // --- Состояния для точек самовывоза ---
  List<_PickupPoint> _pickupPoints = [];
  bool _isLoadingPickupPoints = true;
  String? _pickupError;

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  Future<void> _loadUsers() async {
    try {
      final authService = AuthService();
      final token = await authService.getToken();

      if (token == null) {
        setState(() {
          _userError = 'Токен не найден. Пожалуйста, войдите снова.';
          _isLoadingUsers = false;
        });
        return;
      }

      final users = await authService.getAllUsers(token);
      if (users != null) {
        setState(() {
          _users = users;
          _isLoadingUsers = false;
        });
      } else {
        setState(() {
          _userError = 'Не удалось загрузить список пользователей.';
          _isLoadingUsers = false;
        });
      }
    } catch (e) {
      setState(() {
        _userError = 'Ошибка: $e';
        _isLoadingUsers = false;
      });
    }
  }

  Future<void> _deleteUser(int userId) async {
    final authService = AuthService();
    final token = await authService.getToken();
    if (token == null) return;

    final result = await authService.deleteUser(token, userId);
    if (result != null) {
      if (result['error'] == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Пользователь удалён'),
              backgroundColor: Colors.green,
            ),
          );
          _loadUsers();
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(result['error']),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Future<void> _changeRole(int userId, String currentRole) async {
    final newRole = currentRole == 'ADMIN' ? 'USER' : 'ADMIN';
    final authService = AuthService();
    final token = await authService.getToken();
    if (token == null) return;

    final result = await authService.changeUserRole(token, userId, newRole);
    if (result != null) {
      if (result['error'] == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Роль изменена на $newRole'),
              backgroundColor: Colors.green,
            ),
          );
          _loadUsers();
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(result['error']),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Future<void> _loadPickupPoints() async {
    try {
      final authService = AuthService();
      final token = await authService.getToken();

      if (token == null) {
        setState(() {
          _pickupError = 'Токен не найден. Пожалуйста, войдите снова.';
          _isLoadingPickupPoints = false;
        });
        return;
      }

      // ❗ Теперь используем endpoint, который возвращает ВСЕ точки (активные и неактивные)
      final response = await http.get(
        Uri.parse('http://localhost:8090/api/addresses/admin/pickup/all'), // ✅ Новый эндпоинт
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        final points = data.map((json) => _PickupPoint.fromJson(json)).toList();
        setState(() {
          _pickupPoints = points;
          _isLoadingPickupPoints = false;
        });
      } else {
        setState(() {
          _pickupError = 'Не удалось загрузить точки самовывоза.';
          _isLoadingPickupPoints = false;
        });
      }
    } catch (e) {
      setState(() {
        _pickupError = 'Ошибка: $e';
        _isLoadingPickupPoints = false;
      });
    }
  }


  // --- Деактивация точки самовывоза (вместо удаления) ---
  Future<void> _deactivatePickupPoint(int pointId) async {
    final authService = AuthService();
    final token = await authService.getToken();
    if (token == null) return;

    try {
      final response = await http.put(
        Uri.parse('http://localhost:8090/api/addresses/admin/pickup/$pointId'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'street': _pickupPoints.firstWhere((p) => p.id == pointId).street,
          'city': _pickupPoints.firstWhere((p) => p.id == pointId).city,
          'postalCode': _pickupPoints.firstWhere((p) => p.id == pointId).postalCode,
          'country': _pickupPoints.firstWhere((p) => p.id == pointId).country,
        }),
      );

      if (response.statusCode == 200) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Точка деактивирована'),
              backgroundColor: Colors.green,
            ),
          );
          _loadPickupPoints(); // Обновляем список
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Ошибка при деактивации точки'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ошибка: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _togglePickupPoint(int pointId, bool isActive) async {
    final authService = AuthService();
    final token = await authService.getToken();
    if (token == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Токен не найден. Пожалуйста, войдите снова.'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    try {
      // Находим текущую точку по ID, чтобы получить её текущие данные
      final currentPoint = _pickupPoints.firstWhere((p) => p.id == pointId);

      // Подготавливаем тело запроса с новым значением active
      final requestBody = {
        'street': currentPoint.street,
        'city': currentPoint.city,
        'postalCode': currentPoint.postalCode,
        'country': currentPoint.country,
        'active': !isActive, // Переключаем статус
      };

      final response = await http.put(
        Uri.parse('http://localhost:8090/api/addresses/admin/pickup/$pointId'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: json.encode(requestBody),
      );

      if (response.statusCode == 200) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(isActive ? 'Точка деактивирована' : 'Точка активирована'),
              backgroundColor: Colors.green,
            ),
          );
          _loadPickupPoints(); // Обновляем список
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Ошибка при обновлении статуса: ${response.statusCode}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ошибка сети: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Admin Panel', style: TextStyle(fontFamily: 'Poppins')),
        backgroundColor: Colors.pink,
        foregroundColor: Colors.white,
        centerTitle: true,
        elevation: 0,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 24.0),
          child: Column(
            children: [
              // --- Меню ---
              Container(
                height: 60,
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: Colors.pink[50],
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: Colors.grey[300]!),
                ),
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: _menuItems.length,
                  itemBuilder: (context, index) {
                    final item = _menuItems[index];
                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          _selectedMenuIndex = index;
                        });
                        if (index == 1) { // Pickup Points
                          _loadPickupPoints();
                        } else if (index == 0) { // Users
                          _loadUsers();
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: BoxDecoration(
                          color: _selectedMenuIndex == index ? Colors.pink : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Icon(item.icon, color: _selectedMenuIndex == index ? Colors.white : Colors.black),
                            const SizedBox(width: 8),
                            Text(
                              item.title,
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 14,
                                fontWeight: _selectedMenuIndex == index ? FontWeight.w600 : FontWeight.w400,
                                color: _selectedMenuIndex == index ? Colors.white : Colors.black,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),

              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  _menuItems[_selectedMenuIndex].title,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: Colors.black,
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // --- Контент ---
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  transitionBuilder: (Widget child, Animation<double> animation) {
                    return FadeTransition(opacity: animation, child: child);
                  },
                  child: Container(
                    key: ValueKey(_selectedMenuIndex),
                    child: _buildContentForIndex(_selectedMenuIndex),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContentForIndex(int index) {
    if (index == 0) { // Users
      return _buildUsersContent();
    } else if (index == 1) { // Pickup Points
      return _buildPickupPointsContent();
    } else {
      return Container();
    }
  }

  Widget _buildUsersContent() {
    return _isLoadingUsers
        ? const Center(child: CircularProgressIndicator(color: Colors.pink))
        : _userError != null
        ? Center(child: Text(_userError!, style: TextStyle(fontFamily: 'Poppins', color: Colors.red)))
        : _users.isEmpty
        ? Center(
      child: Text(
        'Нет пользователей.',
        style: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 16,
          color: Colors.grey[600],
        ),
      ),
    )
        : ListView.builder(
      itemCount: _users.length,
      itemBuilder: (context, index) {
        final user = _users[index];
        final id = user['id'] as int;
        final username = user['username'] as String;
        final email = user['email'] as String?;
        final phoneNumber = user['phoneNumber'] as String?;
        final role = user['role'] as String;

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: Colors.pink[50],
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: Colors.grey[300]!),
          ),
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'ID: $id',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                  ),
                  Chip(
                    label: Text(
                      role,
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 12,
                        color: Colors.white,
                      ),
                    ),
                    backgroundColor: role == 'ADMIN' ? Colors.purple : Colors.green,
                  ),
                ],
              ),
              Text(
                username,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.black,
                ),
              ),
              if (email != null)
                Text(
                  'Email: $email',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 14,
                    color: Colors.grey[600],
                  ),
                ),
              if (phoneNumber != null)
                Text(
                  'Phone: $phoneNumber',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 14,
                    color: Colors.grey[600],
                  ),
                ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => _changeRole(id, role),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Color(0xFFE91E63),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                      ),
                      child: Text(
                        'Change Role',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 12,
                          color: Colors.white,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => _deleteUser(id),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                      ),
                      child: Text(
                        'Delete',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 12,
                          color: Colors.white,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

// ... (всё остальное остаётся без изменений до метода _buildPickupPointsContent)

  Widget _buildPickupPointsContent() {
    return _isLoadingPickupPoints
        ? const Center(child: CircularProgressIndicator(color: Colors.pink))
        : _pickupError != null
        ? Center(child: Text(_pickupError!, style: TextStyle(fontFamily: 'Poppins', color: Colors.red)))
        : _pickupPoints.isEmpty
        ? Center(
      child: Text(
        'Нет точек самовывоза.',
        style: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 16,
          color: Colors.grey[600],
        ),
      ),
    )
        : ListView.builder(
      itemCount: _pickupPoints.length,
      itemBuilder: (context, index) {
        final point = _pickupPoints[index];

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: Colors.pink[50],
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: Colors.grey[300]!),
          ),
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'ID: ${point.id}',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                  ),
                  Chip(
                    label: Text(
                      point.active ? 'Active' : 'Inactive',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 12,
                        color: Colors.white,
                      ),
                    ),
                    backgroundColor: point.active ? Colors.green : Colors.grey,
                  ),
                ],
              ),
              Text(
                point.street,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.black,
                ),
              ),
              Text(
                '${point.city}${point.postalCode != null ? ', ${point.postalCode}' : ''}',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 14,
                  color: Colors.grey[600],
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => _togglePickupPoint(point.id, point.active),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: point.active ? Colors.grey : Colors.green,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                      ),
                      child: Text(
                        point.active ? 'Deactivate' : 'Activate', // ✅
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 12,
                          color: Colors.white,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                  // Убрали кнопку "Remove" ✅
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}