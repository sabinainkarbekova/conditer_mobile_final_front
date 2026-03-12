import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '.././../../../providers/address_provider.dart';

class AddDeliveryAddressScreen extends StatefulWidget {
  const AddDeliveryAddressScreen({super.key});

  @override
  State<AddDeliveryAddressScreen> createState() => _AddDeliveryAddressScreenState();
}

class _AddDeliveryAddressScreenState extends State<AddDeliveryAddressScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _streetController = TextEditingController();
  final TextEditingController _cityController = TextEditingController();
  final TextEditingController _houseController = TextEditingController();
  final TextEditingController _apartmentController = TextEditingController();
  final TextEditingController _postalCodeController = TextEditingController();
  final TextEditingController _countryController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 24.0),
          child: Form(
            key: _formKey,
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
                      'Add Delivery Address',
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
                  width: 120,
                  height: 3,
                  decoration: BoxDecoration(
                    color: Colors.pink[500],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 32),

                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        _buildTextField(
                          controller: _streetController,
                          labelText: 'Street *',
                          hintText: 'Enter street name',
                          validator: (value) => value?.isEmpty ?? true ? 'Enter street' : null,
                        ),
                        const SizedBox(height: 16),

                        _buildTextField(
                          controller: _cityController,
                          labelText: 'City *',
                          hintText: 'Enter city name',
                          validator: (value) => value?.isEmpty ?? true ? 'Enter city' : null,
                        ),
                        const SizedBox(height: 16),

                        _buildTextField(
                          controller: _houseController,
                          labelText: 'House Number *',
                          hintText: 'Enter house number',
                          validator: (value) => value?.isEmpty ?? true ? 'Enter house number' : null,
                        ),
                        const SizedBox(height: 16),

                        _buildTextField(
                          controller: _apartmentController,
                          labelText: 'Apartment (Optional)',
                          hintText: 'Enter apartment number',
                          isOptional: true,
                        ),
                        const SizedBox(height: 16),

                        _buildTextField(
                          controller: _postalCodeController,
                          labelText: 'Postal Code (Optional)',
                          hintText: 'Enter postal code',
                          isOptional: true,
                        ),
                        const SizedBox(height: 16),

                        _buildTextField(
                          controller: _countryController,
                          labelText: 'Country (Optional)',
                          hintText: 'Enter country name',
                          isOptional: true,
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 32),

                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          Navigator.pop(context);
                        },
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: Colors.grey[300]!),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          'Cancel',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 16,
                            color: Colors.grey[600],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () async {
                          if (_formKey.currentState!.validate()) {
                            // 🔥 Вызываем метод в AddressProvider для создания адреса
                            await Provider.of<AddressProvider>(context, listen: false)
                                .createUserDeliveryAddress(
                              _streetController.text,
                              _cityController.text,
                              _houseController.text,
                              _apartmentController.text,
                              _postalCodeController.text,
                              _countryController.text,
                            );
                            // Возвращаемся назад
                            Navigator.pop(context);
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.pink[500],
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          'Save Address',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String labelText,
    required String hintText,
    String? Function(String?)? validator,
    bool isOptional = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: TextFormField(
        controller: controller,
        decoration: InputDecoration(
          labelText: isOptional
              ? '$labelText'
              : '$labelText',
          hintText: hintText,
          labelStyle: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 14,
            color: Colors.grey[600],
          ),
          hintStyle: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 14,
            color: Colors.grey[400],
          ),
          filled: true,
          fillColor: Colors.transparent,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          suffixIcon: isOptional
              ? Icon(Icons.info_outline, color: Colors.grey[400], size: 18)
              : null,
        ),
        validator: validator,
      ),
    );
  }
}