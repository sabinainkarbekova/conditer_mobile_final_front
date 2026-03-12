import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '.././../../../providers/address_provider.dart';
import '.././../../../models/address.dart';

class SelectPickupPointScreen extends StatefulWidget {
  const SelectPickupPointScreen({super.key});

  @override
  State<SelectPickupPointScreen> createState() => _SelectPickupPointScreenState();
}

class _SelectPickupPointScreenState extends State<SelectPickupPointScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<AddressProvider>(context, listen: false).loadPickupPoints();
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
                    'Choose Pickup Location',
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
                width: 110,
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
                    print('DEBUG: Consumer rebuild вызван'); // 🔥
                    final points = addressProvider.pickupPoints;
                    print('DEBUG: Всего точек самовывоза: ${points.length}'); // 🔥

                    if (points.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.store_mall_directory, size: 60, color: Colors.grey[300]),
                            const SizedBox(height: 16),
                            Text(
                              'No pickup locations available',
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 16,
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    return ListView.separated(
                      itemCount: points.length,
                      separatorBuilder: (context, index) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final point = points[index];

                        return _buildPickupCard(
                          title: point.city ?? 'No City', // ✅ Обработка null
                          subtitle: point.street != null ? '${point.street}' : 'No Street', // ✅
                          addressId: point.id,
                          onSelected: () async {
                            // 🔥 Выбрать точку самовывоза
                            await addressProvider.selectPickupAddress(point.id);
                            // 🔥 После выбора обновить список на LocationScreen
                            await addressProvider.loadAllAddresses();

                            // 🔥 Вернуться назад
                            Navigator.pop(context);
                          },
                        );
                      },
                    );
                  },
                ),
              ),

              const SizedBox(height: 32),

              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.grey[100],
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(25),
                    side: BorderSide(color: Colors.grey[300]!),
                  ),
                ),
                child: Text(
                  'Cancel',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPickupCard({
    required String? title, // ✅ Сделали nullable
    required String? subtitle,
    required int addressId,
    required VoidCallback onSelected,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.pink[100]!),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.pink[50]!.withOpacity(0.3),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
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
                      title ?? 'No Title', // ✅ Обработка null
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: Colors.black,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.pink[50],
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Icon(Icons.location_on, color: Colors.pink[400], size: 16),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  subtitle ?? 'No Subtitle', // ✅ Обработка null
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 14,
                    color: Colors.grey[600],
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.pink[100],
                    borderRadius: BorderRadius.circular(10),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.store, color: Colors.pink[700], size: 18),
                      const SizedBox(width: 6),
                      Text(
                        'Pickup Available',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 12,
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
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.pink[500],
              borderRadius: BorderRadius.circular(24),
            ),
            child: IconButton(
              icon: Icon(Icons.check, color: Colors.white, size: 20),
              onPressed: onSelected,
            ),
          ),
        ],
      ),
    );
  }
}