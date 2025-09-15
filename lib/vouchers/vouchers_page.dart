import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../orders/order_api.dart';
import '../widgets/home_header.dart';
import '../widgets/home_footer.dart';

class VouchersPage extends StatefulWidget {
  const VouchersPage({super.key});

  @override
  State<VouchersPage> createState() => _VouchersPageState();
}

class _VouchersPageState extends State<VouchersPage> {
  List<Map<String, dynamic>> _myVouchers = [];
  List<Map<String, dynamic>> _publicVouchers = [];
  bool _loading = true;
  int _currentIndex = 3; // Voucher tab
  String _activeTab = 'my-vouchers';
  String? _error;
  String? _success;

  @override
  void initState() {
    super.initState();
    _loadVouchers();
  }

  Future<void> _loadVouchers() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    
    try {
      // Load my vouchers
      final myVouchers = await VoucherApi().myVouchers();
      
      // Load public vouchers
      final publicVouchers = await VoucherApi().publicVouchers();
      
      setState(() {
        _myVouchers = myVouchers;
        _publicVouchers = publicVouchers;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _loading = false;
        _error = 'Lỗi tải vouchers: $e';
      });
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
      case 3: // Voucher - already here
        break;
      case 4: // Profile
        Navigator.of(context).pushReplacementNamed('/profile');
        break;
    }
  }

  void _copyVoucherCode(String code) {
    Clipboard.setData(ClipboardData(text: code));
    setState(() {
      _success = 'Đã sao chép mã voucher: $code';
    });
    
    // Clear success message after 3 seconds
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) {
        setState(() {
          _success = null;
        });
      }
    });
  }

  Future<void> _claimVoucher(String voucherCode) async {
    try {
      await VoucherApi().claimByCode(voucherCode);
      setState(() {
        _success = 'Đã nhận voucher thành công!';
      });
      _loadVouchers(); // Refresh vouchers
    } catch (e) {
      setState(() {
        _error = 'Lỗi nhận voucher: $e';
      });
    }
    
    // Clear messages after 3 seconds
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) {
        setState(() {
          _success = null;
          _error = null;
        });
      }
    });
  }

  String _formatDateTime(String? dateTime) {
    if (dateTime == null) return 'Không hết hạn';
    
    try {
      final date = DateTime.parse(dateTime);
      final now = DateTime.now();
      final diff = date.difference(now).inDays;
      
      if (diff < 0) return 'Đã hết hạn';
      if (diff == 0) return 'Hết hạn hôm nay';
      if (diff == 1) return 'Hết hạn ngày mai';
      if (diff <= 7) return 'Hết hạn sau $diff ngày';
      
      return '${date.day}/${date.month}/${date.year}';
    } catch (e) {
      return 'Ngày không hợp lệ';
    }
  }

  String _getTypeLabel(String type) {
    switch (type) {
      case 'PERCENTAGE':
        return 'Giảm theo %';
      case 'FIXED_AMOUNT':
        return 'Giảm số tiền cố định';
      case 'FREE_ITEM':
        return 'Tặng nước bất kì';
      default:
        return type;
    }
  }

  String _getDiscountText(Map<String, dynamic> voucher) {
    switch (voucher['type']) {
      case 'PERCENTAGE':
        return '${voucher['value']}% OFF';
      case 'FIXED_AMOUNT':
        return '${voucher['value']}đ OFF';
      case 'FREE_ITEM':
        return 'TẶNG NƯỚC';
      default:
        return voucher['type'] ?? '';
    }
  }

  String _getVoucherIcon(String type) {
    switch (type) {
      case 'PERCENTAGE':
        return '🎯';
      case 'FIXED_AMOUNT':
        return '💰';
      case 'FREE_ITEM':
        return '🥤';
      default:
        return '🎫';
    }
  }

  Color _getVoucherColor(String type) {
    switch (type) {
      case 'PERCENTAGE':
        return const Color(0xFF667eea);
      case 'FIXED_AMOUNT':
        return const Color(0xFFf093fb);
      case 'FREE_ITEM':
        return const Color(0xFF4facfe);
      default:
        return const Color(0xFFa8edea);
    }
  }

  bool _isVoucherExpired(String? expiresAt) {
    if (expiresAt == null) return false;
    try {
      return DateTime.now().isAfter(DateTime.parse(expiresAt));
    } catch (e) {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final double width = MediaQuery.of(context).size.width;
    final bool isSmall = width < 360;
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: const HomeHeader(
        title: 'Vouchers của tôi',
        showBackButton: false,
      ),
      body: Column(
        children: [
          // Hero section
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(isSmall ? 14 : 20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFF232F54),
                  const Color(0xFF232F54).withValues(alpha: 0.8),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Column(
              children: [
                Text(
                  '🎫 Vouchers của tôi',
                  style: TextStyle(
                    fontSize: isSmall ? 20 : 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Khám phá và quản lý vouchers giảm giá độc quyền',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: isSmall ? 12 : 14,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildStatItem(_myVouchers.length, 'Vouchers của tôi', isSmall: isSmall),
                    _buildStatItem(_publicVouchers.length, 'Có sẵn', isSmall: isSmall),
                  ],
                ),
              ],
            ),
          ),

          // Error/Success messages
          if (_error != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              margin: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.red[50],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.red[200]!),
              ),
              child: Row(
                children: [
                  const Icon(Icons.warning, color: Colors.red),
                  const SizedBox(width: 8),
                  Expanded(child: Text(_error!, style: const TextStyle(color: Colors.red))),
                ],
              ),
            ),

          if (_success != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              margin: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.green[50],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.green[200]!),
              ),
              child: Row(
                children: [
                  const Icon(Icons.check_circle, color: Colors.green),
                  const SizedBox(width: 8),
                  Expanded(child: Text(_success!, style: const TextStyle(color: Colors.green))),
                ],
              ),
            ),

          // Tabs
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: _buildTabButton(
                    '🎁 Bộ sưu tập',
                    'my-vouchers',
                    _myVouchers.length,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildTabButton(
                    '🌟 Có sẵn',
                    'public-vouchers',
                    _publicVouchers.length,
                  ),
                ),
              ],
            ),
          ),

          // Content
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _activeTab == 'my-vouchers'
                    ? _buildMyVouchersContent(isSmall: isSmall)
                    : _buildPublicVouchersContent(isSmall: isSmall),
          ),
        ],
      ),
      bottomNavigationBar: HomeFooter(
        currentIndex: _currentIndex,
        onTabTapped: _onTabTapped,
      ),
    );
  }

  Widget _buildStatItem(int count, String label, {bool isSmall = false}) {
    return Column(
      children: [
        Text(
          count.toString(),
          style: TextStyle(
            fontSize: isSmall ? 20 : 24,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            color: Colors.white70,
            fontSize: isSmall ? 11 : 12,
          ),
        ),
      ],
    );
  }

  Widget _buildTabButton(String label, String tab, int count) {
    final isActive = _activeTab == tab;
    return GestureDetector(
      onTap: () {
        setState(() {
          _activeTab = tab;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isActive ? const Color(0xFF232F54) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: TextStyle(
                color: isActive ? Colors.white : Colors.grey[700],
                fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '($count)',
              style: TextStyle(
                color: isActive ? Colors.white70 : Colors.grey[500],
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMyVouchersContent({bool isSmall = false}) {
    if (_myVouchers.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('🎫', style: TextStyle(fontSize: 64)),
            const SizedBox(height: 16),
            const Text(
              'Chưa có vouchers nào',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Bạn chưa có vouchers nào trong bộ sưu tập. Hãy bắt đầu tiết kiệm!',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () {
                setState(() {
                  _activeTab = 'public-vouchers';
                });
              },
              icon: const Icon(Icons.star),
              label: const Text('Xem vouchers có sẵn'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF232F54),
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadVouchers,
      child: ListView.builder(
        padding: EdgeInsets.all(isSmall ? 12 : 16),
        itemCount: _myVouchers.length,
        itemBuilder: (context, index) {
          final voucher = _myVouchers[index];
          return _buildVoucherCard(voucher, isMyVoucher: true, isSmall: isSmall);
        },
      ),
    );
  }

  Widget _buildPublicVouchersContent({bool isSmall = false}) {
    return RefreshIndicator(
      onRefresh: _loadVouchers,
      child: ListView.builder(
        padding: EdgeInsets.all(isSmall ? 12 : 16),
        itemCount: _publicVouchers.length,
        itemBuilder: (context, index) {
          final voucher = _publicVouchers[index];
          return _buildVoucherCard(voucher, isMyVoucher: false, isSmall: isSmall);
        },
      ),
    );
  }

  Widget _buildVoucherCard(Map<String, dynamic> voucher, {required bool isMyVoucher, bool isSmall = false}) {
    final isExpired = _isVoucherExpired(voucher['expiresAt']);
    final type = voucher['type'] ?? '';
    
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        children: [
          // Voucher header
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(isSmall ? 12 : 16),
            decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    _getVoucherColor(type),
                    _getVoucherColor(type).withValues(alpha: 0.8),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
            ),
            child: Row(
              children: [
                Text(
                  _getVoucherIcon(type),
                  style: TextStyle(fontSize: isSmall ? 28 : 32),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _getDiscountText(voucher),
                        style: TextStyle(
                          fontSize: isSmall ? 16 : 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        voucher['name'] ?? '',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: isSmall ? 12 : 14,
                        ),
                      ),
                    ],
                  ),
                ),
                if (isExpired && isMyVoucher)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'HẾT HẠN',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Voucher body
          Padding(
            padding: EdgeInsets.all(isSmall ? 12 : 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  voucher['description'] ?? '',
                  style: const TextStyle(
                    fontSize: 14,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 12),
                
                // Voucher details
                _buildDetailRow('🏷️', 'Loại', _getTypeLabel(type)),
                if (voucher['minOrderAmount'] != null)
                  _buildDetailRow('💰', 'Đơn hàng tối thiểu', '${voucher['minOrderAmount']}đ'),
                if (voucher['maxDiscountAmount'] != null)
                  _buildDetailRow('🎯', 'Giảm tối đa', '${voucher['maxDiscountAmount']}đ'),
                _buildDetailRow('⏰', 'Hết hạn', _formatDateTime(voucher['expiresAt'])),
                
                const SizedBox(height: 14),
                
                // Voucher code section
                if (isMyVoucher) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.grey[50],
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey[300]!),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Mã voucher',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(color: Colors.grey[300]!),
                                ),
                                child: Text(
                                  voucher['code'] ?? '',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                    letterSpacing: 1.2,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton(
                              onPressed: isExpired ? null : () => _copyVoucherCode(voucher['code']),
                              icon: const Icon(Icons.copy),
                              style: IconButton.styleFrom(
                                backgroundColor: isExpired ? Colors.grey[300] : const Color(0xFF232F54),
                                foregroundColor: isExpired ? Colors.grey[600] : Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ] else ...[
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => _claimVoucher(voucher['code']),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF232F54),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      child: const Text('Nhận voucher'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Text(icon, style: const TextStyle(fontSize: 16)),
          const SizedBox(width: 8),
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                fontSize: 12,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
} 