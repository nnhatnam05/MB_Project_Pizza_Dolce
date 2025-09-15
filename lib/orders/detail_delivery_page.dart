import 'dart:async';
import 'package:flutter/material.dart';
import '../widgets/home_header.dart';
import '../widgets/home_footer.dart';
import 'order_api.dart';
import 'order_models.dart';
import '../auth/models.dart' show CustomerDetailDTO; // for optional merge
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/services.dart';

class DetailDeliveryPage extends StatefulWidget {
  final int orderId;
  const DetailDeliveryPage({super.key, required this.orderId});

  @override
  State<DetailDeliveryPage> createState() => _DetailDeliveryPageState();
}

class _DetailDeliveryPageState extends State<DetailDeliveryPage> with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  OrderResponseDTO? _order;
  CustomerDetailDTO? _me; // optional for email/phone
  bool _loading = true;
  String? _error;
  Timer? _refreshTimer;
  DateTime? _lastUpdatedAt;
  bool _maskSensitive = true;

  // Currency: align with OrderDetailPage (USD)
  final NumberFormat _usd = NumberFormat.currency(locale: 'en_US', symbol: '\$', decimalDigits: 2);

  // Status steps (Material icons + Vietnamese labels)
  static const List<Map<String, dynamic>> _statusSteps = [
    {'status': 'PREPARING', 'label': 'Chuẩn bị', 'icon': Icons.hourglass_empty},
    {'status': 'WAITING_FOR_SHIPPER', 'label': 'Chờ tài xế', 'icon': Icons.person_pin_circle},
    {'status': 'DELIVERING', 'label': 'Đang giao', 'icon': Icons.local_shipping},
    {'status': 'DELIVERED', 'label': 'Đã giao', 'icon': Icons.check_circle},
  ];

  late AnimationController _pulseCtrl;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadAll();
    _startPolling();
    _pulseCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat(reverse: true);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _refreshTimer?.cancel();
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      _stopPolling();
    } else if (state == AppLifecycleState.resumed) {
      _startPolling();
    }
  }

  void _startPolling() {
    _refreshTimer?.cancel();
    _refreshTimer = Timer.periodic(const Duration(seconds: 10), (_) => _loadOrder(showUpdatingHint: true));
  }

  void _stopPolling() {
    _refreshTimer?.cancel();
    _refreshTimer = null;
  }

  Future<void> _loadAll() async {
    setState(() { _loading = true; _error = null; });
    await Future.wait([_loadOrder(), _loadMe()]);
    if (mounted) setState(() { _loading = false; });
  }

  Future<void> _loadOrder({bool showUpdatingHint = false}) async {
    try {
      final order = await OrderApi().getOrderById(widget.orderId);
      if (!mounted) return;
      if (_order != order) {
        setState(() { _order = order; _lastUpdatedAt = DateTime.now(); });
      } else if (showUpdatingHint) {
        // brief subtle feedback without jank
        setState(() { _lastUpdatedAt = DateTime.now(); });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() { _error = 'Không tải được đơn hàng: $e'; });
    }
  }

  Future<void> _loadMe() async {
    try {
      final me = await CustomerApi().getMyDetail();
      if (!mounted) return;
      setState(() { _me = me; });
    } catch (_) {
      // ignore, optional
    }
  }

  String _orderStatusText(String status) {
    switch ((status).toUpperCase()) {
      case 'WAITING_PAYMENT': return 'Chờ thanh toán';
      case 'PREPARING': return 'Đang chuẩn bị';
      case 'WAITING_FOR_SHIPPER': return 'Chờ tài xế';
      case 'DELIVERING': return 'Đang giao';
      case 'DELIVERED': return 'Đã giao';
      case 'COMPLETED': return 'Hoàn thành';
      case 'CANCELLED': return 'Đã hủy';
      default: return status;
    }
  }

  int _currentStepIndex(String? status) {
    final s = (status ?? '').toUpperCase();
    if (s == 'PAID') return 0; // treat as initial
    final idx = _statusSteps.indexWhere((e) => e['status'] == s);
    return idx < 0 ? 0 : idx;
  }

  String _formatDate(DateTime? d) {
    if (d == null) return 'N/A';
    return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year} ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }

  String _timeAgoShort(DateTime? t) {
    if (t == null) return '—';
    final s = DateTime.now().difference(t).inSeconds;
    if (s < 60) return '$s giây trước';
    final m = (s / 60).floor();
    if (m < 60) return '$m phút trước';
    final h = (m / 60).floor();
    return '$h giờ trước';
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

  void _copyText(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đã sao chép'), duration: Duration(seconds: 2)));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: const HomeHeader(title: 'Theo dõi giao hàng', showBackButton: true),
      body: _loading
          ? ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _skeleton(height: 18), const SizedBox(height: 12),
                _skeleton(height: 160), const SizedBox(height: 12),
                _skeleton(height: 120), const SizedBox(height: 12),
                _skeleton(height: 200),
              ],
            )
          : _error != null
              ? Padding(
                  padding: const EdgeInsets.all(16),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Lỗi tải dữ liệu', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          Text(_error!, style: const TextStyle(color: Colors.black54)),
                          const SizedBox(height: 12),
                          FilledButton(onPressed: _loadAll, child: const Text('Thử lại')),
                        ],
                      ),
                    ),
                  ),
                )
              : _order == null
                  ? const Center(child: Text('Không tìm thấy đơn hàng'))
                  : RefreshIndicator(
                      onRefresh: _loadAll,
                      child: ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          // Subtitle under header
                          Text('Đơn hàng #${_order!.orderNumber ?? _order!.id}', style: const TextStyle(fontWeight: FontWeight.w700)),
                          const SizedBox(height: 12),

                          // Delivery Status hero
                          _buildDeliveryStatusCard(scheme),
                          const SizedBox(height: 16),

                          // Food Items (mobile optimized row list)
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Món đã đặt', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                                  const SizedBox(height: 12),
                                  if (_order!.foodList == null || _order!.foodList!.isEmpty)
                                    const Padding(
                                      padding: EdgeInsets.all(12),
                                      child: Text('Không có món trong đơn hàng', style: TextStyle(color: Colors.black54)),
                                    )
                                  else
                                    ListView.separated(
                                      shrinkWrap: true,
                                      physics: const NeverScrollableScrollPhysics(),
                                      itemCount: _order!.foodList!.length,
                                      separatorBuilder: (_, __) => Divider(color: Colors.grey[200]),
                                      itemBuilder: (context, index) {
                                        final f = _order!.foodList![index];
                                        final qty = f.quantity ?? 1;
                                        final line = f.price * qty;
                                        return Row(
                                          crossAxisAlignment: CrossAxisAlignment.center,
                                          children: [
                                            Container(
                                              width: 56, height: 56,
                                              decoration: BoxDecoration(color: Colors.grey[200], borderRadius: BorderRadius.circular(8)),
                                              child: const Icon(Icons.fastfood, color: Colors.grey),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(f.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
                                                  const SizedBox(height: 2),
                                                  Text('${_usd.format(f.price)} • SL: $qty', style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Text(_usd.format(line), style: const TextStyle(fontWeight: FontWeight.bold)),
                                          ],
                                        );
                                      },
                                    ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Recipient + Address merged card
                          _buildRecipientAddressCard(scheme),
                          const SizedBox(height: 16),

                          // Order Summary simplified
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Tổng kết đơn hàng', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                                  const SizedBox(height: 12),
                                  _rowKV('Mã đơn:', '#${_order!.orderNumber ?? _order!.id}'),
                                  _rowKV('Ngày tạo:', _formatDate(_order!.createdAt)),
                                  const SizedBox(height: 4),
                                  _rowKV('Tạm tính:', _usd.format(_calcSubtotal())),
                                  if (_order!.voucherDiscount != null && _order!.voucherDiscount! > 0)
                                    _rowKV('Giảm giá voucher:', '-${_usd.format(_order!.voucherDiscount!)}'),
                                  if (_order!.voucherCode != null)
                                    Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 2),
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          const Text('Voucher:', style: TextStyle(color: Colors.black54)),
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
                                    ),
                                  const Divider(height: 24),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      const Text('Tổng tiền:', style: TextStyle(fontWeight: FontWeight.bold)),
                                      Text(_usd.format(_order!.totalPrice), style: TextStyle(fontWeight: FontWeight.w800, color: scheme.primary)),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 32),
                        ],
                      ),
                    ),
      bottomNavigationBar: HomeFooter(currentIndex: 1, onTabTapped: (i) {
        if (i == 0) Navigator.of(context).pushReplacementNamed('/home');
        if (i == 1) Navigator.of(context).pushReplacementNamed('/orders');
        if (i == 2) Navigator.of(context).pushNamed('/chat');
        if (i == 3) Navigator.of(context).pushReplacementNamed('/vouchers');
        if (i == 4) Navigator.of(context).pushReplacementNamed('/profile');
      }),
    );
  }

  double _calcSubtotal() {
    if (_order?.foodList == null) return 0;
    return _order!.foodList!
        .map((f) => f.price * (f.quantity ?? 1))
        .fold(0.0, (a, b) => a + b);
  }

  Widget _rowKV(String k, String v) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(k, style: const TextStyle(color: Colors.black54)),
          Flexible(child: Align(alignment: Alignment.centerRight, child: Text(v))),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 120, child: Text(label, style: const TextStyle(color: Colors.black54))),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  Widget _buildDeliveryStatusCard(ColorScheme scheme) {
    final status = _order!.deliveryStatus ?? _order!.status;
    final idx = _currentStepIndex(status);
    final label = _orderStatusText(status ?? '');
    // Simulated ETA text (if BE provides later)
    final String? etaText = null; // replace with real field when available
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text('Trạng thái giao hàng', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const Spacer(),
                TextButton.icon(
                  onPressed: _showStatusHistory,
                  icon: const Icon(Icons.history),
                  label: const Text('Lịch sử'),
                  style: TextButton.styleFrom(minimumSize: const Size(44, 44), padding: const EdgeInsets.symmetric(horizontal: 10)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Animated prominent icon
                ScaleTransition(
                  scale: Tween<double>(begin: 1.0, end: 1.15).animate(CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut)),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer.withOpacity(0.4),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: scheme.primary),
                    ),
                    child: Icon(_statusSteps[idx]['icon'] as IconData, size: 28, color: scheme.primary),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Trạng thái hiện tại', style: TextStyle(color: Colors.black54)),
                      Text(label, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: scheme.primary)),
                      const SizedBox(height: 4),
                      if (etaText != null) Text('Ước tính: $etaText', style: const TextStyle(color: Colors.black54)),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          const Icon(Icons.wifi_tethering, size: 14, color: Colors.black45),
                          const SizedBox(width: 6),
                          Text('Cập nhật ${_timeAgoShort(_lastUpdatedAt)}', style: const TextStyle(color: Colors.black54, fontSize: 12)),
                        ],
                      ),
                    ],
                  ),
                ),
                // Driver quick actions (placeholder if BE provides later)
              ],
            ),
            const SizedBox(height: 12),
            // Segmented progress (4 segments)
            Row(
              children: List.generate(_statusSteps.length, (i) {
                final isCompleted = i < idx;
                final isCurrent = i == idx;
                final color = isCompleted || isCurrent ? scheme.primary : Colors.grey[300]!;
                return Expanded(
                  child: Container(
                    margin: EdgeInsets.only(right: i == _statusSteps.length - 1 ? 0 : 4),
                    height: 8,
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: List.generate(_statusSteps.length, (i) {
                final step = _statusSteps[i];
                final isCompleted = i < idx;
                final isCurrent = i == idx;
                final iconColor = isCompleted || isCurrent ? scheme.primary : Colors.black45;
                return Column(
                  children: [
                    Icon(step['icon'] as IconData, size: isCurrent ? 22 : 18, color: iconColor),
                    Text(step['label'] as String, style: TextStyle(fontSize: 12, color: isCompleted || isCurrent ? Colors.black87 : Colors.black45)),
                  ],
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecipientAddressCard(ColorScheme scheme) {
    final name = _order!.recipientName ?? _me?.fullName ?? 'N/A';
    final phone = _order!.recipientPhone ?? _me?.phoneNumber ?? '';
    final email = _me?.email ?? '';
    final addr = _order!.deliveryAddress ?? '';
    final maskedPhone = phone.isEmpty ? '' : phone.replaceRange((phone.length/2).floor()-1, (phone.length/2).floor()+1, '••');
    final maskedEmail = email.isEmpty ? '' : email.replaceRange(1, email.contains('@') ? email.indexOf('@') : (email.length-1), '•••');
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text('Thông tin giao hàng', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const Spacer(),
                IconButton(
                  tooltip: _maskSensitive ? 'Hiện thông tin' : 'Ẩn thông tin',
                  icon: Icon(_maskSensitive ? Icons.visibility : Icons.visibility_off),
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    setState(() { _maskSensitive = !_maskSensitive; });
                  },
                ),
              ],
            ),
            const SizedBox(height: 8),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.person_pin_circle, color: Colors.blueGrey),
              title: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Text('SĐT: ${_maskSensitive ? maskedPhone : phone}', maxLines: 1, overflow: TextOverflow.ellipsis),
              trailing: Wrap(
                spacing: 8,
                children: [
                  IconButton(tooltip: 'Gọi', icon: const Icon(Icons.phone), onPressed: () => _callPhone(phone)),
                  IconButton(tooltip: 'SMS', icon: const Icon(Icons.sms), onPressed: () => _sendSms(phone)),
                ],
              ),
            ),
            if (email.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(left: 40, bottom: 6),
                child: Row(
                  children: [
                    const Icon(Icons.email, size: 16, color: Colors.brown),
                    const SizedBox(width: 8),
                    Expanded(child: Text(_maskSensitive ? maskedEmail : email, maxLines: 1, overflow: TextOverflow.ellipsis)),
                  ],
                ),
              ),
            if (addr.isNotEmpty)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.location_on, color: Colors.redAccent),
                  const SizedBox(width: 8),
                  Expanded(child: Text(addr)),
                  IconButton(tooltip: 'Sao chép', icon: const Icon(Icons.copy), onPressed: () => _copyText(addr)),
                  IconButton(tooltip: 'Bản đồ', icon: const Icon(Icons.map), onPressed: () => _openMap(_order!.deliveryLatitude, _order!.deliveryLongitude, addr)),
                ],
              ),
          ],
        ),
      ),
    );
  }

  void _showStatusHistory() {
    if (_order?.statusHistory == null || _order!.statusHistory!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Không có lịch sử trạng thái')));
      return;
    }
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (context) {
        final all = [..._order!.statusHistory!];
        // newest first
        all.sort((a, b) => (b.changedAt ?? DateTime(0)).compareTo(a.changedAt ?? DateTime(0)));
        // group by day
        final Map<String, List<OrderStatusHistory>> grouped = {};
        for (final h in all) {
          final key = _formatGroupDate(h.changedAt);
          grouped.putIfAbsent(key, () => []).add(h);
        }
        final keys = grouped.keys.toList();
        bool expanded = false;
        final maxShow = 6;
        return StatefulBuilder(builder: (context, setModalState) {
          final visibleKeys = expanded ? keys : keys.takeWhile((k) {
            int count = 0;
            for (final kk in keys) {
              if (kk == k) break;
              count += grouped[kk]!.length;
            }
            return count < maxShow;
          }).toList();
          return Padding(
            padding: const EdgeInsets.all(16),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Lịch sử trạng thái', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  ...visibleKeys.map((day) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(day, style: const TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 6),
                      ...grouped[day]!.map((h) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(Icons.check_circle, color: _isCurrent(h.status) ? Colors.green : Colors.grey, size: 18),
                            const SizedBox(width: 8),
                            Expanded(child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(_orderStatusText(h.status), style: const TextStyle(fontWeight: FontWeight.w600)),
                                Text(_formatDate(h.changedAt), style: const TextStyle(color: Colors.black54, fontSize: 12)),
                                if ((h.note ?? '').isNotEmpty) Text('Ghi chú: ${h.note}', style: const TextStyle(fontSize: 12)),
                              ],
                            )),
                          ],
                        ),
                      )),
                      const SizedBox(height: 10),
                    ],
                  )),
                  if (all.length > maxShow)
                    Center(
                      child: TextButton(
                        onPressed: () { setModalState(() { expanded = !expanded; }); },
                        child: Text(expanded ? 'Thu gọn' : 'Xem thêm'),
                      ),
                    ),
                ],
              ),
            ),
          );
        });
      }
    );
  }

  bool _isCurrent(String status) => (status).toUpperCase() == (_order?.status ?? '').toUpperCase();

  String _formatGroupDate(DateTime? d) {
    if (d == null) return 'Không rõ ngày';
    return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
  }

  Widget _skeleton({double height = 16}) {
    return Container(
      height: height,
      decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(8)),
    );
  }
}
 