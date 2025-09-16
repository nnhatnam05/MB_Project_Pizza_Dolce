import 'package:flutter/material.dart';
import 'dart:async';
import '../orders/order_api.dart';
import '../orders/order_models.dart';
import '../widgets/home_header.dart';
import '../widgets/home_footer.dart';
import 'edit_order_page.dart';
import 'payment_page.dart';
import '../auth/models.dart' show CustomerDetailDTO; // added
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

class OrderDetailPage extends StatefulWidget {
  final int orderId;

  const OrderDetailPage({super.key, required this.orderId});

  @override
  State<OrderDetailPage> createState() => _OrderDetailPageState();
}

class _OrderDetailPageState extends State<OrderDetailPage> {
  OrderResponseDTO? _order;
  bool _loading = true;
  int _timeLeftSeconds = 1200; // 20 minutes in seconds
  bool _timerActive = false;
  Timer? _countdownTimer;
  CustomerDetailDTO? _me; // added
  bool _timelineExpanded = false;
  bool _isRefreshing = false;

  final NumberFormat _usd = NumberFormat.currency(locale: 'en_US', symbol: '\$', decimalDigits: 2);

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // removed auto _load() to avoid duplicate fetches; refresh only when returning from navigations
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    if (_isRefreshing) return;
    _isRefreshing = true;
    try {
      final order = await OrderApi().getOrderById(widget.orderId);
      // fetch my detail in parallel for customer info fallback
      try {
        final me = await CustomerApi().getMyDetail();
        if (mounted) setState(() { _me = me; });
      } catch (_) {}
      if (!mounted) return;
      setState(() {
        _order = order;
        _loading = false;
      });
      // Setup payment countdown if order is waiting for payment
      if (order.status.toUpperCase() == 'WAITING_PAYMENT') {
        _setupPaymentCountdown();
      } else {
        _countdownTimer?.cancel();
        _timerActive = false;
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load order: $e')),
      );
    } finally {
      _isRefreshing = false;
    }
  }

  void _setupPaymentCountdown() {
    _countdownTimer?.cancel();
    if (_order?.createdAt != null) {
      final createdAt = _order!.createdAt!;
      final now = DateTime.now();
      final elapsed = now.difference(createdAt).inSeconds;
      int remaining = 1200 - elapsed; // 20 minutes = 1200 seconds
      if (remaining < 0) remaining = 0;
      if (remaining > 1200) remaining = 1200;
      if (remaining > 0) {
        setState(() {
          _timeLeftSeconds = remaining;
          _timerActive = true;
        });
        _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
          if (!mounted) return;
          if (_timeLeftSeconds > 0) {
            setState(() {
              _timeLeftSeconds--;
            });
          } else {
            setState(() {
              _timerActive = false;
            });
            timer.cancel();
            _load();
          }
        });
      }
    }
  }

  String _formatTime(int seconds) {
    final minutes = seconds ~/ 60;
    final remainingSeconds = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  String _formatDateTime(DateTime? dt) {
    if (dt == null) return 'N/A';
    return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  // Order status mapper
  String _orderStatusText(String status) {
    switch (status.toUpperCase()) {
      case 'WAITING_PAYMENT':
        return 'Waiting for payment';
      case 'PREPARING':
        return 'Preparing';
      case 'READY':
        return 'Ready';
      case 'WAITING_FOR_SHIPPER':
        return 'Waiting for driver';
      case 'DELIVERING':
        return 'Delivering';
      case 'DELIVERED':
        return 'Delivered';
      case 'COMPLETED':
        return 'Completed';
      case 'CANCELLED':
        return 'Cancelled';
      default:
        return status;
    }
  }

  Color _orderStatusColor(String status) {
    switch (status.toUpperCase()) {
      case 'WAITING_PAYMENT':
        return Colors.orange;
      case 'PREPARING':
        return Colors.blue;
      case 'READY':
        return Colors.teal;
      case 'WAITING_FOR_SHIPPER':
        return Colors.indigo;
      case 'DELIVERING':
        return Colors.purple;
      case 'DELIVERED':
        return Colors.green;
      case 'COMPLETED':
        return Colors.green;
      case 'CANCELLED':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  // Delivery status mapper
  String _deliveryStatusText(String status) {
    switch (status.toUpperCase()) {
      case 'PREPARING':
        return 'Preparing';
      case 'WAITING_FOR_SHIPPER':
        return 'Waiting for driver';
      case 'DELIVERING':
        return 'Delivering';
      case 'DELIVERED':
        return 'Delivered';
      default:
        return status;
    }
  }

  Color _deliveryStatusColor(String status) {
    switch (status.toUpperCase()) {
      case 'PREPARING':
        return Colors.blue;
      case 'WAITING_FOR_SHIPPER':
        return Colors.indigo;
      case 'DELIVERING':
        return Colors.purple;
      case 'DELIVERED':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  void _onTabTapped(int index) {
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
      case 4: // Profile
        Navigator.of(context).pushReplacementNamed('/profile');
        break;
    }
  }

  double _calcSubtotal() {
    if (_order?.foodList == null) return 0;
    return _order!.foodList!
        .map((f) => f.price * (f.quantity ?? 1))
        .fold(0.0, (a, b) => a + b);
  }

  Future<void> _copyOrderNumber() async {
    final code = _order?.orderNumber ?? '';
    if (code.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: code));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Order number copied')),
    );
  }

  Future<void> _callPhone(String? phone) async {
    if (phone == null || phone.isEmpty) return;
    final uri = Uri.parse('tel:$phone');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  Future<void> _sendSms(String? phone) async {
    if (phone == null || phone.isEmpty) return;
    final uri = Uri.parse('sms:$phone');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  Future<void> _openMap(double? lat, double? lng, String? address) async {
    if (lat != null && lng != null) {
      final uri = Uri.parse('https://www.google.com/maps/search/?api=1&query=$lat,$lng');
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
        return;
      }
    }
    if (address != null && address.isNotEmpty) {
      final q = Uri.encodeComponent(address);
      final uri = Uri.parse('https://www.google.com/maps/search/?api=1&query=$q');
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    }
  }

  void _openActionsSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.edit, color: Colors.blue),
                title: const Text('Edit order'),
                onTap: () async {
                  Navigator.of(context).pop();
                  await Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => EditOrderPage(orderId: _order!.id),
                    ),
                  );
                  if (mounted) await _load();
                },
              ),
              ListTile(
                leading: const Icon(Icons.cancel, color: Colors.red),
                title: const Text('Cancel order'),
                onTap: () {
                  Navigator.of(context).pop();
                  _showCancelDialog();
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        backgroundColor: Colors.grey[100],
        appBar: const HomeHeader(
          title: 'Order details',
          showBackButton: true,
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _skeleton(height: 44),
            const SizedBox(height: 12),
            _skeleton(height: 140),
            const SizedBox(height: 12),
            _skeleton(height: 100),
            const SizedBox(height: 12),
            _skeleton(height: 180),
          ],
        ),
      );
    }

    if (_order == null) {
      return Scaffold(
        backgroundColor: Colors.grey[100],
        appBar: const HomeHeader(
          title: 'Order details',
          showBackButton: true,
        ),
        body: const Center(
          child: Text('Order not found'),
        ),
      );
    }

    final waitingPayment = _order!.status.toUpperCase() == 'WAITING_PAYMENT';
    final contentBottomPadding = waitingPayment ? 180.0 : 120.0; // keep space for CTA + nav

    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: const HomeHeader(
        title: 'Order details',
        showBackButton: true,
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(16, 16, 16, contentBottomPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Payment countdown compact banner
              if (waitingPayment && _timerActive)
                Card(
                  color: Colors.orange[50],
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Semantics(
                              label: 'Payment countdown',
                              child: Icon(Icons.timer, color: Colors.orange[700]),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _formatTime(_timeLeftSeconds),
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: Colors.orange[800],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: LinearProgressIndicator(
                                value: _timeLeftSeconds.clamp(0, 1200) / 1200,
                                backgroundColor: Colors.orange[100],
                                color: Colors.orange[700],
                                minHeight: 6,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

              // Order status + meta
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Order #${_order!.orderNumber?? '-'}',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: _orderStatusColor(_order!.status),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              _orderStatusText(_order!.status),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _metaPill(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text('Order no.: #'),
                                Text(_order!.orderNumber ?? '-'),
                                const SizedBox(width: 4),
                                InkWell(
                                  onTap: _copyOrderNumber,
                                  child: const Icon(Icons.copy, size: 14),
                                ),
                              ],
                            ),
                          ),
                          _metaPill(text: 'Created: ${_formatDateTime(_order!.createdAt)}'),
                          if ((_order!.deliveryStatus ?? '').isNotEmpty)
                            _metaPill(
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Text('Giao hàng: '),
                                  Text(
                                    _deliveryStatusText(_order!.deliveryStatus!),
                                    style: TextStyle(color: _deliveryStatusColor(_order!.deliveryStatus!)),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Delivery info merged
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Thông tin giao hàng',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.person_pin_circle, color: Colors.blueGrey),
                        title: Text(_order!.recipientName ?? (_me?.fullName ?? 'N/A'), maxLines: 1, overflow: TextOverflow.ellipsis),
                        subtitle: Text('SĐT: ${_order!.recipientPhone ?? (_me?.phoneNumber ?? 'N/A')}', maxLines: 1, overflow: TextOverflow.ellipsis),
                        trailing: Wrap(
                          spacing: 8,
                          children: [
                            IconButton(
                              tooltip: 'Gọi',
                              icon: const Icon(Icons.phone),
                              onPressed: () => _callPhone(_order!.recipientPhone ?? _me?.phoneNumber),
                            ),
                            IconButton(
                              tooltip: 'SMS',
                              icon: const Icon(Icons.sms),
                              onPressed: () => _sendSms(_order!.recipientPhone ?? _me?.phoneNumber),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.location_on, color: Colors.redAccent),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(_order!.deliveryAddress ?? 'N/A'),
                          ),
                          IconButton(
                            tooltip: 'Mở bản đồ',
                            icon: const Icon(Icons.map),
                            onPressed: () => _openMap(_order!.deliveryLatitude, _order!.deliveryLongitude, _order!.deliveryAddress),
                          )
                        ],
                      ),
                      if ((_order!.note ?? '').isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.sticky_note_2_outlined, color: Colors.brown),
                            const SizedBox(width: 8),
                            Expanded(child: Text(_order!.note!)),
                          ],
                        ),
                      ],
                      if ((_order!.deliveryNote ?? '').isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.local_shipping, color: Colors.teal),
                            const SizedBox(width: 8),
                            Expanded(child: Text('Ghi chú giao hàng: ${_order!.deliveryNote!}')),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Order items with separators
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Chi tiết đơn hàng',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (_order!.foodList != null)
                        ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _order!.foodList!.length,
                          separatorBuilder: (_, __) => Divider(color: Colors.grey[200]),
                          itemBuilder: (context, index) {
                            final food = _order!.foodList![index];
                            final qty = food.quantity ?? 1;
                            final lineTotal = food.price * qty;
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Container(
                                    width: 56,
                                    height: 56,
                                    color: Colors.grey[200],
                                    child: const Icon(Icons.fastfood, size: 28, color: Colors.grey),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        food.name,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontWeight: FontWeight.w600),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${_usd.format(food.price)} • SL: $qty',
                                        style: TextStyle(color: Colors.grey[600], fontSize: 12),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  _usd.format(lineTotal),
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                ),
                              ],
                            );
                          },
                        ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Order summary
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Tổng kết đơn hàng',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _buildInfoRow('Tạm tính:', _usd.format(_calcSubtotal())),
                      if (_order!.voucherDiscount != null && _order!.voucherDiscount! > 0)
                        _buildInfoRow('Giảm giá voucher:', '-${_usd.format(_order!.voucherDiscount!)}'),
                      if (_order!.voucherCode != null)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(
                              width: 80,
                              child: Text('Voucher:', style: TextStyle(fontWeight: FontWeight.w500, color: Colors.grey)),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.indigo[50],
                                border: Border.all(color: Colors.indigo[200]!),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(_order!.voucherCode!, style: const TextStyle(color: Colors.indigo)),
                            ),
                          ],
                        ),
                      const Divider(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Tổng tiền:',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                          Text(
                            _usd.format(_order!.totalPrice),
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF232F54)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Status history timeline (collapsible)
              if (_order!.statusHistory != null && _order!.statusHistory!.isNotEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Lịch sử trạng thái',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 12),
                        ..._buildTimelineItems(),
                        if ((_order!.statusHistory!.length) > 4)
                          TextButton(
                            onPressed: () {
                              setState(() { _timelineExpanded = !_timelineExpanded; });
                            },
                            child: Text(_timelineExpanded ? 'Thu gọn' : 'Xem thêm'),
                          ),
                      ],
                    ),
                  ),
                ),

              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (waitingPayment)
            Container(
              decoration: const BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, -2))]),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: SafeArea(
                top: false,
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Tổng tiền', style: TextStyle(color: Colors.black54)),
                          Text(_usd.format(_order!.totalPrice), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF232F54))),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Thao tác',
                      icon: const Icon(Icons.more_vert),
                      onPressed: _openActionsSheet,
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 180,
                      child: FilledButton(
                        onPressed: () async {
                          try {
                            await Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => PaymentPage(
                                  orderId: _order!.id,
                                  orderNumber: _order!.orderNumber ?? '',
                                  amount: _order!.totalPrice,
                                ),
                              ),
                            );
                            if (mounted) {
                              await _load();
                            }
                          } catch (e) {
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Lỗi: $e')),
                              );
                            }
                          }
                        },
                        style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                        child: const Text('Thanh toán ngay', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          HomeFooter(
            currentIndex: 1, // Orders tab
            onTabTapped: _onTabTapped,
          ),
        ],
      ),
    );
  }

  Widget _metaPill({Widget? child, String? text}) {
    final content = child ?? Text(text ?? '');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: content,
    );
  }

  List<Widget> _buildTimelineItems() {
    final list = [...?_order?.statusHistory];
    list.sort((a, b) => ((b.changedAt ?? DateTime(0))).compareTo(a.changedAt ?? DateTime(0)));
    final visible = _timelineExpanded ? list : list.take(4).toList();
    return visible.map((h) {
      final isCurrent = h.status.toUpperCase() == _order!.status.toUpperCase();
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              children: [
                Icon(Icons.fiber_manual_record, size: 14, color: isCurrent ? Colors.green : Colors.grey),
                Container(width: 2, height: 20, color: Colors.grey[300]),
              ],
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_orderStatusText(h.status), style: TextStyle(fontWeight: FontWeight.w600, color: isCurrent ? Colors.black : Colors.black87)),
                  const SizedBox(height: 2),
                  Text(_formatDateTime(h.changedAt), style: const TextStyle(color: Colors.black54, fontSize: 12)),
                  if ((h.note ?? '').isNotEmpty)
                    Text('Ghi chú: ${h.note}', style: const TextStyle(fontSize: 12)),
                ],
              ),
            ),
          ],
        ),
      );
    }).toList();
  }

  Widget _skeleton({double height = 16}) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: Colors.grey[300],
        borderRadius: BorderRadius.circular(8),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                color: Colors.grey,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showCancelDialog() {
    showDialog(
      context: context,
      builder: (context) => _CancelOrderDialog(
        onCancel: (reason) async {
          try {
            await OrderApi().cancelOrder(_order!.id, reason: reason);
            if (mounted) {
              Navigator.of(context).pop(); // Close dialog
              _load(); // Refresh order
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Đã hủy đơn hàng thành công')),
              );
            }
          } catch (e) {
            if (mounted) {
              Navigator.of(context).pop(); // Close dialog
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Lỗi hủy đơn hàng: $e')),
              );
            }
          }
        },
      ),
    );
  }
}

class _CancelOrderDialog extends StatefulWidget {
  final Function(String) onCancel;

  const _CancelOrderDialog({required this.onCancel});

  @override
  State<_CancelOrderDialog> createState() => _CancelOrderDialogState();
}

class _CancelOrderDialogState extends State<_CancelOrderDialog> {
  String _selectedReason = '';
  final _customReasonController = TextEditingController();

  final List<String> _predefinedReasons = [
    'Thay đổi ý định',
    'Đặt nhầm địa chỉ',
    'Đặt nhầm món',
    'Giá quá cao',
    'Khác',
  ];

  @override
  void dispose() {
    _customReasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Lý do hủy đơn hàng'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ..._predefinedReasons.map((reason) => RadioListTile<String>(
              title: Text(reason),
              value: reason,
              groupValue: _selectedReason,
              onChanged: (value) {
                setState(() {
                  _selectedReason = value!;
                });
              },
            )),
            if (_selectedReason == 'Khác')
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: TextField(
                  controller: _customReasonController,
                  decoration: const InputDecoration(
                    labelText: 'Nhập lý do khác',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 3,
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Hủy'),
        ),
        FilledButton(
          onPressed: _selectedReason.isEmpty
              ? null
              : () {
                  final reason = _selectedReason == 'Khác' 
                      ? _customReasonController.text.trim()
                      : _selectedReason;
                  if (reason.isNotEmpty) {
                    widget.onCancel(reason);
                  }
                },
          child: const Text('Xác nhận hủy'),
        ),
      ],
    );
  }
} 