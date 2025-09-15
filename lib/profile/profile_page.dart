import 'package:flutter/material.dart';
import '../orders/order_api.dart';
import '../auth/models.dart';
import '../widgets/home_header.dart';
import '../widgets/home_footer.dart';
import 'edit_profile_page.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  CustomerDetailDTO? _customer;
  bool _loading = true;
  int _currentIndex = 4; // Profile tab

  @override
  void initState() {
    super.initState();
    _loadCustomerDetail();
  }

  Future<void> _loadCustomerDetail() async {
    try {
      final customer = await CustomerApi().getMyDetail();
      setState(() {
        _customer = customer;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _loading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi tải thông tin: $e')),
        );
      }
    }
  }

  void _onTabTapped(int index) {
    setState(() {
      _currentIndex = index;
    });
    
    switch (index) {
      case 0: // Home
        Navigator.of(context).pushReplacementNamed('/home');
        break;
      case 1: // Orders
        Navigator.of(context).pushReplacementNamed('/orders');
        break;
      case 2: // Chat
        Navigator.of(context).pushNamed('/chat');
        break;
      case 3: // Voucher
        Navigator.of(context).pushReplacementNamed('/vouchers');
        break;
      case 4: // Profile - already here
        break;
    }
  }

  void _showChangePasswordDialog() {
    final oldPasswordController = TextEditingController();
    final newPasswordController = TextEditingController();
    final confirmPasswordController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Đổi mật khẩu'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: oldPasswordController,
              decoration: const InputDecoration(
                labelText: 'Mật khẩu cũ',
                border: OutlineInputBorder(),
              ),
              obscureText: true,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: newPasswordController,
              decoration: const InputDecoration(
                labelText: 'Mật khẩu mới',
                border: OutlineInputBorder(),
              ),
              obscureText: true,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: confirmPasswordController,
              decoration: const InputDecoration(
                labelText: 'Xác nhận mật khẩu mới',
                border: OutlineInputBorder(),
              ),
              obscureText: true,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (newPasswordController.text != confirmPasswordController.text) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Mật khẩu xác nhận không khớp')),
                );
                return;
              }

              try {
                await CustomerApi().changePassword(
                  oldPassword: oldPasswordController.text,
                  newPassword: newPasswordController.text,
                );
                if (mounted) {
                  Navigator.of(context).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Đổi mật khẩu thành công')),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Lỗi: $e')),
                  );
                }
              }
            },
            child: const Text('Đổi mật khẩu'),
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
        title: 'Hồ sơ',
        showBackButton: false,
      ),
      body: RefreshIndicator(
        onRefresh: _loadCustomerDetail,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _customer == null
                ? const Center(
                    child: Text('Không tìm thấy thông tin khách hàng'),
                  )
                : SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        // Profile header with avatar
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              children: [
                                // Profile avatar
                                Container(
                                  width: 120,
                                  height: 120,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF232F54),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.person,
                                    size: 60,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  _customer!.fullName ?? 'Chưa cập nhật',
                                  style: const TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                if (_customer!.email != null)
                                  Text(
                                    _customer!.email!,
                                    style: TextStyle(
                                      fontSize: 16,
                                      color: Colors.grey[600],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Customer details
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Thông tin cá nhân',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 20),

                                // Full Name
                                _buildInfoRow('Họ và tên', _customer!.fullName ?? 'Chưa cập nhật'),
                                
                                // Email
                                _buildInfoRow('Email', _customer!.email ?? 'N/A', isReadOnly: true),
                                
                                // Phone Number
                                _buildInfoRow('Số điện thoại', _customer!.phoneNumber ?? 'Chưa cập nhật'),
                                
                                // Addresses
                                _buildAddressesSection(),
                                
                                // Loyalty Points
                                _buildInfoRow('Điểm tích lũy', '${_customer!.point ?? 0} điểm', isReadOnly: true),
                                
                                // Vouchers
                                _buildInfoRow('Vouchers', '${_customer!.voucher ?? 0} vouchers', isReadOnly: true),
                                
                                // Login Method
                                if (_customer!.customer != null && _customer!.customer!['provider'] != null)
                                  _buildInfoRow(
                                    'Phương thức đăng nhập',
                                    _customer!.customer!['provider'] == 'GOOGLE' || _customer!.customer!['provider'] == 'google'
                                        ? 'Google Account (Không thể đổi mật khẩu)'
                                        : 'Email/Mật khẩu',
                                    isReadOnly: true,
                                  ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Action buttons
                        Card(
                          child: Column(
                            children: [
                              ListTile(
                                leading: const Icon(Icons.edit, color: Colors.blue),
                                title: const Text('Chỉnh sửa hồ sơ'),
                                trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                                onTap: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => EditProfilePage(customer: _customer!),
                                    ),
                                  ).then((_) => _loadCustomerDetail()); // Refresh after edit
                                },
                              ),
                              if (_customer!.email != null && 
                                  _customer!.customer != null && 
                                  _customer!.customer!['provider'] != 'GOOGLE' && 
                                  _customer!.customer!['provider'] != 'google')
                                ListTile(
                                  leading: const Icon(Icons.lock, color: Colors.orange),
                                  title: const Text('Đổi mật khẩu'),
                                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                                  onTap: _showChangePasswordDialog,
                                ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 32),
                      ],
                    ),
                  ),
      ),
      bottomNavigationBar: HomeFooter(
        currentIndex: _currentIndex,
        onTabTapped: _onTabTapped,
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, {bool isReadOnly = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w500,
                color: Colors.grey[700],
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontWeight: isReadOnly ? FontWeight.w400 : FontWeight.w500,
                color: isReadOnly ? Colors.grey[600] : Colors.black,
                fontStyle: isReadOnly ? FontStyle.italic : FontStyle.normal,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAddressesSection() {
    final addresses = _customer!.addresses ?? [];
    
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Địa chỉ giao hàng',
            style: TextStyle(
              fontWeight: FontWeight.w500,
              color: Colors.grey[700],
            ),
          ),
          const SizedBox(height: 8),
          if (addresses.isEmpty)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'Chưa có địa chỉ nào',
                style: TextStyle(
                  color: Colors.grey,
                  fontStyle: FontStyle.italic,
                ),
              ),
            )
          else
            ...addresses.map((address) => Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey[50],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: address.isDefault == true ? Colors.blue : Colors.grey[300]!,
                  width: address.isDefault == true ? 2 : 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        address.name ?? 'N/A',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (address.isDefault == true) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.blue,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'Mặc định',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(address.address ?? 'N/A'),
                  if (address.phoneNumber != null)
                    Text('📞 ${address.phoneNumber}'),
                  if (address.note != null && address.note!.isNotEmpty)
                    Text('📝 ${address.note}'),
                ],
              ),
            )),
        ],
      ),
    );
  }
}