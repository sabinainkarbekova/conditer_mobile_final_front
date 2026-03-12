import 'package:flutter/foundation.dart';
import '../services/address_service.dart';
import '../models/address.dart';
import '../models/user_delivery_address.dart';
import '../models/address_response.dart';

class AddressProvider extends ChangeNotifier {
  final AddressService _addressService;

  AddressProvider(this._addressService);

  bool _isLoadingUserAddresses = false;
  bool _isLoadingPickupPoints = false;

  List<UserDeliveryAddress> _userDeliveryAddresses = [];
  List<Address> _pickupPoints = [];

  // 🔥 Новые поля
  List<AddressResponse> _allAddresses = [];
  int? _selectedAddressId;

  // Геттеры
  List<UserDeliveryAddress> get userDeliveryAddresses => _userDeliveryAddresses;
  List<Address> get pickupPoints => _pickupPoints;
  List<AddressResponse> get allAddresses => _allAddresses;
  int? get selectedAddressId => _selectedAddressId;

  // 🔥 Проверяем, есть ли токен в AuthService
  Future<bool> _hasToken() async {
    final token = await _addressService.getToken();
    return token != null && token.isNotEmpty;
  }

  // 🔥 Новый метод: загрузить все адреса (доставка + самовывоз)
  Future<void> loadAllAddresses() async {
    if (_isLoadingUserAddresses || _isLoadingPickupPoints) return;

    _isLoadingUserAddresses = true;
    _isLoadingPickupPoints = true;

    try {
      if (!await _hasToken()) {
        return;
      }

      _allAddresses = await _addressService.getAllAddressesWithPickup();
      notifyListeners();
    } catch (e) {
      print('Ошибка загрузки всех адресов: $e');
    } finally {
      _isLoadingUserAddresses = false;
      _isLoadingPickupPoints = false;
    }
  }

  // 🔥 Новый метод: выбрать точку самовывоза
  Future<void> selectPickupAddress(int addressId) async {
    try {
      await _addressService.selectPickupAddress(addressId);
      _selectedAddressId = addressId;
      notifyListeners();
    } catch (e) {
      print('Ошибка выбора точки самовывоза: $e');
    }
  }

  // 🔥 Новый метод: установить выбранный адрес (доставка или самовывоз)
  void setSelectedAddress(int? id) {
    _selectedAddressId = id;
    notifyListeners();
  }

  // Старые методы остаются без изменений
  Future<void> loadUserDeliveryAddresses() async {
    if (_isLoadingUserAddresses) return;
    _isLoadingUserAddresses = true;

    try {
      if (!await _hasToken()) {
        return;
      }

      _userDeliveryAddresses = await _addressService.getUserDeliveryAddresses();
      notifyListeners();
    } catch (e) {
      print('Ошибка загрузки адресов доставки: $e');
    } finally {
      _isLoadingUserAddresses = false;
    }
  }

  Future<void> loadPickupPoints() async {
    if (_isLoadingPickupPoints) return;
    _isLoadingPickupPoints = true;
    try {
      _pickupPoints = await _addressService.getAvailablePickupPoints();
      notifyListeners();
    } catch (e) {
      print('Ошибка загрузки точек самовывоза: $e');
    } finally {
      _isLoadingPickupPoints = false;
    }
  }

  Future<void> createUserDeliveryAddress(
      String street,
      String city,
      String house,
      String? apartment,
      String? postalCode,
      String? country,) async {
    try {
      await _addressService.createUserDeliveryAddress(
        street: street,
        city: city,
        house: house,
        apartment: apartment,
        postalCode: postalCode,
        country: country,
      );
      await loadAllAddresses();
    } catch (e) {
      print('Ошибка создания адреса в провайдере: $e');
    }
  }

  Future<void> setDefaultAddress(int addressLinkId) async {
    try {
      await _addressService.setDefaultAddress(addressLinkId);
      await loadAllAddresses();
    } catch (e) {
      print('Ошибка установки адреса по умолчанию: $e');
    }
  }

  Future<void> removeUserDeliveryAddress(int addressLinkId) async {
    try {
      await _addressService.removeUserDeliveryAddress(addressLinkId);
      await loadAllAddresses();
    } catch (e) {
      print('Ошибка удаления адреса: $e');
    }
  }

  Future<void> deletePickupPoint(int addressId) async {
    try {
      await _addressService.deletePickupPoint(addressId);
      await loadPickupPoints();
    } catch (e) {
      print('Ошибка удаления точки самовывоза: $e');
    }
  }
}