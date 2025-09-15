import 'package:flutter/material.dart';
import '../orders/order_api.dart';
import '../auth/models.dart';
import '../widgets/home_header.dart';
import '../utils/validation_utils.dart';

class EditAddressPage extends StatefulWidget {
  final CustomerAddressDTO address;
  
  const EditAddressPage({super.key, required this.address});

  @override
  State<EditAddressPage> createState() => _EditAddressPageState();
}

class _EditAddressPageState extends State<EditAddressPage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _streetAddressController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();
  final TextEditingController _latController = TextEditingController();
  final TextEditingController _lngController = TextEditingController();
  
  bool _isDefault = false;
  bool _submitting = false;
  bool _showAdvanced = true; // Show advanced options by default to display coordinates
  
  // Address components
  String? _selectedDistrict;
  String? _selectedWard;
  final String _city = 'TP. Hồ Chí Minh'; // Fixed city
  
  // Available wards based on selected district
  List<String> _availableWards = [];

  @override
  void initState() {
    super.initState();
    _initializeForm();
  }

  void _initializeForm() {
    // Parse existing address to extract components
    final address = widget.address.address ?? '';
    final parts = address.split(', ');
    
    // Initialize form fields
    _nameController.text = widget.address.name ?? '';
    _phoneController.text = widget.address.phoneNumber ?? '';
    _noteController.text = widget.address.note ?? '';
    _isDefault = widget.address.isDefault ?? false;
    
    if (widget.address.latitude != null) {
      _latController.text = widget.address.latitude.toString();
    } else {
      _latController.text = '10.7769'; // Default latitude for Ho Chi Minh City
    }
    if (widget.address.longitude != null) {
      _lngController.text = widget.address.longitude.toString();
    } else {
      _lngController.text = '106.7009'; // Default longitude for Ho Chi Minh City
    }
    
    // Parse address components
    if (parts.length >= 3) {
      // Assume format: "street, ward, district, city"
      _streetAddressController.text = parts[0].trim();
      
      // Find district in the list
      for (final district in ValidationUtils.districts) {
        if (parts.contains(district)) {
          _selectedDistrict = district;
          _availableWards = ValidationUtils.getWardsForDistrict(district);
          break;
        }
      }
      
      // Find ward in the list
      if (_selectedDistrict != null) {
        for (final ward in _availableWards) {
          if (parts.contains(ward)) {
            _selectedWard = ward;
            break;
          }
        }
      }
    } else {
      // Fallback: put everything in street address
      _streetAddressController.text = address;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _streetAddressController.dispose();
    _noteController.dispose();
    _latController.dispose();
    _lngController.dispose();
    super.dispose();
  }

  void _onDistrictChanged(String? district) {
    setState(() {
      _selectedDistrict = district;
      _selectedWard = null; // Reset ward when district changes
      _availableWards = district != null 
        ? ValidationUtils.getWardsForDistrict(district)
        : [];
    });
  }

  String _buildFullAddress() {
    final parts = <String>[];
    
    if (_streetAddressController.text.trim().isNotEmpty) {
      parts.add(_streetAddressController.text.trim());
    }
    
    if (_selectedWard != null) {
      parts.add(_selectedWard!);
    }
    
    if (_selectedDistrict != null) {
      parts.add(_selectedDistrict!);
    }
    
    parts.add(_city);
    
    return parts.join(', ');
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    
    if (_selectedDistrict == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng chọn quận/huyện')),
      );
      return;
    }
    
    if (_selectedWard == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng chọn phường/xã')),
      );
      return;
    }
    
    setState(() => _submitting = true);
    try {
      final double? lat = _latController.text.trim().isEmpty ? null : double.tryParse(_latController.text.trim());
      final double? lng = _lngController.text.trim().isEmpty ? null : double.tryParse(_lngController.text.trim());
      
      final fullAddress = _buildFullAddress();
      
      final dto = CustomerAddressDTO(
        id: widget.address.id,
        name: _nameController.text.trim(),
        phoneNumber: _phoneController.text.trim(),
        address: fullAddress,
        note: _noteController.text.trim().isEmpty ? null : _noteController.text.trim(),
        latitude: lat,
        longitude: lng,
        isDefault: _isDefault,
      );
      
      await CustomerApi().updateAddress(widget.address.id!, dto);
      if (mounted) {
        Navigator.of(context).pop(true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Cập nhật địa chỉ thành công')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final contentPadding = width < 360 ? const EdgeInsets.all(12) : const EdgeInsets.all(16);
    
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: const HomeHeader(
        title: 'Chỉnh sửa địa chỉ',
        showBackButton: true,
      ),
      body: SingleChildScrollView(
        padding: contentPadding,
        child: Card(
          child: Padding(
            padding: contentPadding,
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Recipient Information
                  const Text(
                    'Thông tin người nhận',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  
                  TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'Tên người nhận *',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.person),
                    ),
                    validator: ValidationUtils.validateName,
                  ),
                  const SizedBox(height: 12),
                  
                  TextFormField(
                    controller: _phoneController,
                    decoration: const InputDecoration(
                      labelText: 'Số điện thoại *',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.phone),
                      hintText: '0123456789 hoặc +84123456789',
                    ),
                    keyboardType: TextInputType.phone,
                    validator: ValidationUtils.validatePhone,
                  ),
                  const SizedBox(height: 20),
                  
                  // Address Information
                  const Text(
                    'Địa chỉ giao hàng',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  
                  // Street Address
                  TextFormField(
                    controller: _streetAddressController,
                    decoration: const InputDecoration(
                      labelText: 'Số nhà và tên đường *',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.home),
                      hintText: 'VD: 123 Nguyễn Huệ',
                    ),
                    validator: ValidationUtils.validateStreetAddress,
                  ),
                  const SizedBox(height: 12),
                  
                  // District Dropdown
                  DropdownButtonFormField<String>(
                    value: _selectedDistrict,
                    decoration: const InputDecoration(
                      labelText: 'Quận/Huyện *',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.location_city),
                    ),
                    items: ValidationUtils.districts.map((district) {
                      return DropdownMenuItem<String>(
                        value: district,
                        child: Text(district),
                      );
                    }).toList(),
                    onChanged: _onDistrictChanged,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Vui lòng chọn quận/huyện';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  
                  // Ward Dropdown
                  DropdownButtonFormField<String>(
                    value: _selectedWard,
                    decoration: const InputDecoration(
                      labelText: 'Phường/Xã *',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.location_on),
                    ),
                    items: _availableWards.map((ward) {
                      return DropdownMenuItem<String>(
                        value: ward,
                        child: Text(ward),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedWard = value;
                      });
                    },
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Vui lòng chọn phường/xã';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  
                  // City (Read-only)
                  TextFormField(
                    initialValue: _city,
                    enabled: false,
                    decoration: InputDecoration(
                      labelText: 'Thành phố',
                      border: const OutlineInputBorder(),
                      prefixIcon: const Icon(Icons.location_city),
                      filled: true,
                      fillColor: Colors.grey[100],
                    ),
                  ),
                  const SizedBox(height: 12),
                  
                  // Full Address Preview
                  if (_selectedDistrict != null && _selectedWard != null)
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.blue[50],
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.blue[200]!),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Địa chỉ đầy đủ:',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.blue,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _buildFullAddress(),
                            style: const TextStyle(fontSize: 14),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 12),
                  
                  // Note
                  TextFormField(
                    controller: _noteController,
                    decoration: const InputDecoration(
                      labelText: 'Ghi chú (tùy chọn)',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.note),
                    ),
                    maxLines: 2,
                    validator: ValidationUtils.validateNote,
                  ),
                  const SizedBox(height: 8),
                  
                  // Default Address Switch
                  SwitchListTile(
                    value: _isDefault,
                    onChanged: (v) => setState(() => _isDefault = v),
                    title: const Text('Đặt làm địa chỉ mặc định'),
                    dense: true,
                  ),
                  const Divider(height: 24),
                  
                  // Advanced Options
                  Row(
                    children: [
                      const Icon(Icons.tune, size: 18, color: Colors.grey),
                      const SizedBox(width: 6),
                      TextButton(
                        onPressed: () => setState(() => _showAdvanced = !_showAdvanced),
                        child: Text(_showAdvanced ? 'Ẩn nâng cao' : 'Tùy chọn nâng cao (tọa độ)'),
                      ),
                    ],
                  ),
                  
                  if (_showAdvanced) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _latController,
                            decoration: const InputDecoration(
                              labelText: 'Vĩ độ (Latitude)',
                              border: OutlineInputBorder(),
                            ),
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            validator: ValidationUtils.validateLatitude,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: _lngController,
                            decoration: const InputDecoration(
                              labelText: 'Kinh độ (Longitude)',
                              border: OutlineInputBorder(),
                            ),
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            validator: ValidationUtils.validateLongitude,
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 16),
                  
                  // Submit Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _submitting ? null : _submit,
                      icon: _submitting
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : const Icon(Icons.save),
                      label: const Text('Cập nhật địa chỉ'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF232F54),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
} 