import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/address_provider.dart';
import '../../models/address_response.dart';

class LocationScreen extends StatefulWidget {
  const LocationScreen({super.key});

  @override
  State<LocationScreen> createState() => _LocationScreenState();
}

class _LocationScreenState extends State<LocationScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<AddressProvider>(context, listen: false)
          .loadAllAddresses(); // ✅
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 24.0),
          child: Column(
            children: [
              Image.asset(
                'assets/images/logo2.png',
                height: 100,
                fit: BoxFit.contain,
              ),
              const SizedBox(height: 32),

              Row(
                children: [
                  Text(
                    'My Addresses',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                width: 70,
                height: 3,
                decoration: BoxDecoration(
                  color: Colors.pink[500],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 32),

              Expanded(
                child: Consumer<AddressProvider>(
                  builder: (context, addressProvider, child) {
                    print('DEBUG: Consumer rebuild вызван');
                    final addresses = addressProvider.allAddresses;
                    print('DEBUG: Всего адресов: ${addresses.length}');

                    final selectedId = addressProvider.selectedAddressId;
                    print('DEBUG: Выбран ID: $selectedId');

                    if (addresses.isEmpty) {
                      return Center(child: Text('No addresses added yet'));
                    }

                    return ListView.separated(
                      itemCount: addresses.length,
                      separatorBuilder: (context, index) => Container(
                        height: 1,
                        color: Colors.pink[100],
                      ),
                      itemBuilder: (context, index) {
                        final item = addresses[index];
                        final isSelected = selectedId == item.id;

                        return Column(
                          children: [
                            _buildAddressCard(
                              title: item.city ?? 'No City',
                              subtitle: item.street != null ? '${item.street}' : 'No Street',
                              deliveryType: item.type == 'PICKUP' ? 'Pickup Point' : 'Delivery',
                              deliveryIcon: item.type == 'PICKUP' ? Icons.store : Icons.delivery_dining_outlined,
                              isSelected: isSelected,
                              addressId: item.id,
                              isPickup: item.type == 'PICKUP', // ✅
                              onToggleSelection: () {
                                addressProvider.setSelectedAddress(isSelected ? null : item.id);
                              },
                              onRemove: item.type == 'DELIVERY' // ✅
                                  ? () async {
                                await addressProvider.removeUserDeliveryAddress(item.id);
                              }
                                  : null, // Для PICKUP кнопка удаления не нужна
                            ),
                            if (index < addresses.length - 1)
                              Container(
                                height: 1,
                                color: Colors.pink[100],
                              ),
                            const SizedBox(height: 20),
                          ],
                        );
                      },
                    );
                  },
                ),
              ),

              const Spacer(),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                    },
                    icon: const Icon(Icons.arrow_back, color: Colors.black),
                    label: Text(
                      'Back',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: Colors.black,
                      ),
                    ),
                  ),

                  FloatingActionButton(
                    onPressed: () {
                      showModalBottomSheet(
                        context: context,
                        builder: (context) => _buildBottomMenu(context),
                      );
                    },
                    backgroundColor: Colors.pink,
                    child: const Icon(Icons.add, color: Colors.white),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAddressCard({
    required String? title,
    required String? subtitle,
    required String deliveryType,
    required IconData deliveryIcon,
    required bool isSelected,
    required int addressId,
    required bool isPickup, // ✅ Новое поле
    required VoidCallback onToggleSelection,
    VoidCallback? onRemove, // ✅ Новое поле
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: isSelected
            ? Border.all(color: Colors.pink, width: 2)
            : Border.all(color: Colors.grey.withOpacity(0.2)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      title ?? 'No Title',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(Icons.location_on_outlined, color: Colors.grey[600], size: 18),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle ?? 'No Subtitle',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 14,
                    color: Colors.grey[600],
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.pink[100],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(deliveryIcon, color: Colors.pink[800], size: 16),
                      Text(
                        deliveryType,
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: Colors.pink[800],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Radio<int>(
                value: addressId,
                groupValue: isSelected ? addressId : null,
                onChanged: (_) => onToggleSelection(),
              ),
              if (onRemove != null) // ✅ Показываем кнопку удаления только для доставки
                IconButton(
                  icon: Icon(Icons.delete, color: Colors.red),
                  onPressed: onRemove,
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBottomMenu(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: Icon(Icons.local_shipping),
            title: Text('Add Delivery Address'),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, '/add-delivery-address');
            },
          ),
          ListTile(
            leading: Icon(Icons.store),
            title: Text('Select Pickup Point'),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, '/select-pickup-point');
            },
          ),
        ],
      ),
    );
  }
}