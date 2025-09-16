import 'package:flutter/material.dart';
import '../orders/order_api.dart';
import '../auth/models.dart';
import '../widgets/home_header.dart';
import '../utils/ui_error_handler.dart';
import 'add_address_page.dart';
import 'edit_address_page.dart';

class AddressesPage extends StatefulWidget {
  const AddressesPage({super.key});

  @override
  State<AddressesPage> createState() => _AddressesPageState();
}

class _AddressesPageState extends State<AddressesPage> {
  List<CustomerAddressDTO> _addresses = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadAddresses();
  }

  Future<void> _loadAddresses() async {
    try {
      final addresses = await CustomerApi().getAddresses();
      setState(() {
        _addresses = addresses;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _loading = false;
      });
      if (mounted) {
        UIErrorHandler.showUserFriendlyError(context, e);
      }
    }
  }

  Future<void> _setDefaultAddress(int id) async {
    try {
      await CustomerApi().setDefault(id);
      await _loadAddresses();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Set as default address')),
        );
      }
    } catch (e) {
      if (mounted) {
        UIErrorHandler.showUserFriendlyError(context, e);
      }
    }
  }

  Future<void> _editAddress(CustomerAddressDTO address) async {
    final result = await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => EditAddressPage(address: address),
      ),
                );
    if (result == true) {
      _loadAddresses();
    }
  }

  void _deleteAddress(int id) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm deletion'),
        content: const Text('Are you sure you want to delete this address?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                await CustomerApi().deleteAddress(id);
                if (mounted) {
                  Navigator.of(context).pop();
                  _loadAddresses();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Address deleted successfully')),
                  );
                }
              } catch (e) {
                if (mounted) {
                  Navigator.of(context).pop();
                  UIErrorHandler.showUserFriendlyError(context, e);
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text(
              'Delete',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: const HomeHeader(
        title: 'Address management',
        showBackButton: true,
      ),
      body: RefreshIndicator(
        onRefresh: _loadAddresses,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  // Add address button -> navigate to dedicated page
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          final result = await Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const AddAddressPage()),
                          );
                          if (result == true) {
                            _loadAddresses();
                          }
                        },
                        icon: const Icon(Icons.add),
                        label: const Text('Add new address'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF232F54),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                      ),
                    ),
                  ),
                  
                  // Addresses list
                  Expanded(
                    child: _addresses.isEmpty
                        ? const Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.location_off, size: 64, color: Colors.grey),
                                SizedBox(height: 16),
                                Text(
                                  'No addresses yet',
                                  style: TextStyle(fontSize: 18, color: Colors.grey),
                                ),
                              ],
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            itemCount: _addresses.length,
                            itemBuilder: (context, index) {
                              final address = _addresses[index];
                              return Card(
                                margin: const EdgeInsets.only(bottom: 12),
                                elevation: 2,
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  children: [
                                                    Expanded(
                                                      child: Text(
                                                        address.name ?? 'N/A',
                                                        style: const TextStyle(
                                                          fontSize: 16,
                                                          fontWeight: FontWeight.w600,
                                                        ),
                                                      ),
                                                    ),
                                                    if (address.isDefault == true)
                                                      Container(
                                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                                        decoration: BoxDecoration(
                                                          color: const Color(0xFF232F54),
                                                          borderRadius: BorderRadius.circular(12),
                                                        ),
                                                        child: const Text(
                                                          'Default',
                                                          style: TextStyle(color: Colors.white, fontSize: 11),
                                                        ),
                                                      ),
                                                  ],
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  address.phoneNumber ?? 'N/A',
                                                  style: TextStyle(
                                                    fontSize: 13,
                                                    color: Colors.grey[600],
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          PopupMenuButton<String>(
                                            onSelected: (value) {
                                              switch (value) {
                                                case 'edit':
                                                  _editAddress(address);
                                                  break;
                                                case 'delete':
                                                  if (address.id != null) {
                                                    _deleteAddress(address.id!);
                                                  }
                                                  break;
                                                case 'default':
                                                  if (address.id != null) {
                                                    _setDefaultAddress(address.id!);
                                                  }
                                                  break;
                                              }
                                            },
                                            itemBuilder: (context) => [
                                              const PopupMenuItem(
                                                value: 'edit',
                                                child: Row(
                                                  children: [
                                                    Icon(Icons.edit, color: Colors.blue),
                                                    SizedBox(width: 8),
                                                    Text('Edit'),
                                                  ],
                                                ),
                                              ),
                                              const PopupMenuItem(
                                                value: 'delete',
                                                child: Row(
                                                  children: [
                                                    Icon(Icons.delete, color: Colors.red),
                                                    SizedBox(width: 8),
                                                    Text('Delete'),
                                                  ],
                                                ),
                                              ),
                                              if (address.isDefault != true)
                                                const PopupMenuItem(
                                                  value: 'default',
                                                  child: Row(
                                                    children: [
                                                      Icon(Icons.check_circle, color: Colors.green),
                                                      SizedBox(width: 8),
                                                      Text('Set default'),
                                                    ],
                                                  ),
                                                ),
                                            ],
                                            child: const Icon(Icons.more_vert),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        address.address ?? 'N/A',
                                        style: const TextStyle(fontSize: 14),
                                      ),
                                      if (address.note != null && address.note!.isNotEmpty) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          'Ghi chú: ${address.note}',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey[600],
                                            fontStyle: FontStyle.italic,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
      ),
    );
  }
} 